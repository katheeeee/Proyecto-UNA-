import base64
import io
import json
import logging
import os

logger = logging.getLogger(__name__)

PROMPT_SISTEMA_HORARIO = """Eres un extractor de horarios universitarios. Recibes la imagen de un horario semanal de clases (captura de la intranet de la UNA Puno o foto de un horario impreso). Devuelve únicamente un JSON con este formato:
{"bloques":[{"curso":"nombre del curso sin el código","codigo":"código si aparece, por ejemplo SIS214","grupo":"grupo si aparece","dia":"lunes|martes|miercoles|jueves|viernes|sabado|domingo","hora_inicio":"HH:MM en 24 horas","hora_fin":"HH:MM en 24 horas","aula":"aula o null si dice Sin Asignar o no aparece","confianza":"alta|media|baja"}],"advertencias":["textos breves si algo no se pudo leer"]}
Reglas:
- Usa las horas escritas dentro de cada recuadro (por ejemplo "7AM - 9AM"), no las del eje lateral de horas.
- El día lo determina la columna donde está el recuadro.
- Convierte AM y PM a formato de 24 horas.
- Un curso que aparece en varios días genera un bloque por cada día.
- No inventes datos. Si algo no es legible, usa null y marca confianza baja o agrega una advertencia.
- Ignora el nombre del estudiante y cualquier dato personal; no los incluyas en la respuesta.
- No agregues texto fuera del JSON."""


class ErrorProveedorIA(Exception):
    def __init__(self, mensaje, status_code=502):
        super().__init__(mensaje)
        self.mensaje = mensaje
        self.status_code = status_code


def extraer_json(texto):
    texto = (texto or "").strip()
    if not texto:
        raise ValueError("respuesta vacía")
    try:
        return json.loads(texto)
    except json.JSONDecodeError:
        inicio = texto.find("{")
        fin = texto.rfind("}")
        if inicio != -1 and fin != -1 and fin > inicio:
            return json.loads(texto[inicio : fin + 1])
        raise


def recortar_imagen_superior(imagen_bytes, proporcion=0.12):
    from PIL import Image

    with Image.open(io.BytesIO(imagen_bytes)) as imagen:
        ancho, alto = imagen.size
        margen = int(alto * proporcion)
        if margen <= 0 or margen >= alto:
            return imagen_bytes
        recortada = imagen.crop((0, margen, ancho, alto))
        salida = io.BytesIO()
        formato = (imagen.format or "JPEG").upper()
        if formato not in {"JPEG", "PNG", "WEBP"}:
            formato = "JPEG"
        guardar = recortada
        if formato == "JPEG" and recortada.mode not in ("RGB", "L"):
            guardar = recortada.convert("RGB")
        guardar.save(salida, format=formato)
        return salida.getvalue()


class ProveedorIA:
    def analizar(self, imagen_bytes, tipo_mime):
        imagen_bytes = recortar_imagen_superior(imagen_bytes)
        ultimo_texto = ""
        for intento in range(2):
            if intento == 0:
                texto = self._generar(imagen_bytes, tipo_mime, None)
            else:
                texto = self._generar(imagen_bytes, tipo_mime, ultimo_texto)
            ultimo_texto = texto or ""
            try:
                datos = extraer_json(ultimo_texto)
            except Exception:
                continue
            if isinstance(datos, dict):
                return datos
        raise ErrorProveedorIA(
            "No se pudo leer el horario de la foto. Intenta con una imagen más clara o regístralo manualmente.",
            422,
        )

    def _generar(self, imagen_bytes, tipo_mime, respuesta_invalida):
        raise NotImplementedError


class AnthropicProveedor(ProveedorIA):
    def __init__(self):
        self.api_key = os.environ.get("ANTHROPIC_API_KEY", "").strip()
        self.modelo = os.environ.get("ANTHROPIC_MODELO", "").strip() or "claude-sonnet-5-5"

    def _generar(self, imagen_bytes, tipo_mime, respuesta_invalida):
        if not self.api_key:
            raise ErrorProveedorIA(
                "El servicio de análisis no está configurado. Contacta al administrador.",
                503,
            )
        try:
            import anthropic
        except Exception as exc:
            raise ErrorProveedorIA(
                "El servicio de análisis no está disponible.",
                503,
            ) from exc

        contenido = [
            {
                "type": "image",
                "source": {
                    "type": "base64",
                    "media_type": tipo_mime,
                    "data": base64.b64encode(imagen_bytes).decode("ascii"),
                },
            },
            {
                "type": "text",
                "text": "Extrae el horario de esta imagen y responde solo con el JSON solicitado.",
            },
        ]
        mensajes = [{"role": "user", "content": contenido}]
        if respuesta_invalida is not None:
            mensajes.append({"role": "assistant", "content": respuesta_invalida or "{}"})
            mensajes.append(
                {
                    "role": "user",
                    "content": "La respuesta anterior no fue JSON válido. Responde únicamente con el JSON válido solicitado, sin texto adicional.",
                }
            )
        try:
            cliente = anthropic.Anthropic(api_key=self.api_key)
            respuesta = cliente.messages.create(
                model=self.modelo,
                max_tokens=4096,
                system=PROMPT_SISTEMA_HORARIO,
                messages=mensajes,
            )
        except Exception as exc:
            logger.exception("Fallo del proveedor Anthropic al analizar el horario")
            raise ErrorProveedorIA(
                "No se pudo analizar la imagen en este momento. Inténtalo de nuevo.",
                502,
            ) from exc

        texto = ""
        for bloque in getattr(respuesta, "content", []) or []:
            if getattr(bloque, "type", None) == "text":
                texto += getattr(bloque, "text", "")
        return texto


class GeminiProveedor(ProveedorIA):
    def __init__(self):
        self.api_key = os.environ.get("GEMINI_API_KEY", "").strip()
        self.modelo = os.environ.get("GEMINI_MODELO", "").strip()
        respaldo = os.environ.get(
            "GEMINI_MODELOS_RESPALDO",
            "gemini-3.1-flash-lite,gemini-3.6-flash",
        )
        self.modelos = [self.modelo]
        for nombre in respaldo.split(","):
            nombre = nombre.strip()
            if nombre and nombre not in self.modelos:
                self.modelos.append(nombre)

    @staticmethod
    def _es_fallo_temporal(exc):
        texto = str(exc).upper()
        return (
            getattr(exc, "status_code", None) in (429, 503)
            or "UNAVAILABLE" in texto
            or "HIGH DEMAND" in texto
            or "RESOURCE_EXHAUSTED" in texto
        )

    def _generar(self, imagen_bytes, tipo_mime, respuesta_invalida):
        if not self.api_key or not self.modelo:
            raise ErrorProveedorIA(
                "El servicio de análisis no está configurado. Contacta al administrador.",
                503,
            )
        try:
            from google import genai
            from google.genai import types
        except Exception as exc:
            raise ErrorProveedorIA(
                "El servicio de análisis no está disponible.",
                503,
            ) from exc

        partes = [
            types.Part.from_bytes(data=imagen_bytes, mime_type=tipo_mime),
            types.Part.from_text(text="Extrae el horario de esta imagen y responde solo con el JSON solicitado."),
        ]
        contenidos = [types.Content(role="user", parts=partes)]
        if respuesta_invalida is not None:
            contenidos.append(
                types.Content(role="model", parts=[types.Part.from_text(text=respuesta_invalida or "{}")])
            )
            contenidos.append(
                types.Content(
                    role="user",
                    parts=[
                        types.Part.from_text(
                            text="La respuesta anterior no fue JSON válido. Responde únicamente con el JSON válido solicitado, sin texto adicional."
                        )
                    ],
                )
            )
        ultimo_error = None
        for modelo in self.modelos:
            try:
                cliente = genai.Client(api_key=self.api_key)
                respuesta = cliente.models.generate_content(
                    model=modelo,
                    contents=contenidos,
                    config=types.GenerateContentConfig(
                        system_instruction=PROMPT_SISTEMA_HORARIO,
                        max_output_tokens=4096,
                        response_mime_type="application/json",
                    ),
                )
                return getattr(respuesta, "text", None) or ""
            except Exception as exc:
                ultimo_error = exc
                if self._es_fallo_temporal(exc) and modelo != self.modelos[-1]:
                    logger.warning("Modelo %s no disponible; se usa respaldo", modelo)
                    continue
                logger.exception("Fallo del proveedor Gemini al analizar el horario")
                raise ErrorProveedorIA(
                    "No se pudo analizar la imagen en este momento. Inténtalo de nuevo.",
                    502,
                ) from exc
        raise ErrorProveedorIA(
            "No se pudo analizar la imagen en este momento. Inténtalo de nuevo.",
            502,
        ) from ultimo_error


def obtener_proveedor():
    nombre = os.environ.get("HORARIO_IA_PROVEEDOR", "anthropic").strip().lower()
    if nombre == "gemini":
        return GeminiProveedor()
    if nombre == "anthropic":
        return AnthropicProveedor()
    raise ErrorProveedorIA(
        "El servicio de análisis no está configurado. Contacta al administrador.",
        503,
    )


def analizar_horario(imagen_bytes, tipo_mime, proveedor=None):
    proveedor = proveedor or obtener_proveedor()
    return proveedor.analizar(imagen_bytes, tipo_mime)
