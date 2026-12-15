import io

import pytest
from django.core.cache import cache
from PIL import Image

from horario import ia
from horario.models import BloqueHorario

pytestmark = pytest.mark.django_db


class ProveedorFalso:
    def __init__(self, respuestas=None, error=None):
        self.respuestas = list(respuestas or [])
        self.error = error
        self.llamadas = []

    def analizar(self, imagen_bytes, tipo_mime):
        self.llamadas.append({"bytes": imagen_bytes, "tipo_mime": tipo_mime})
        if self.error is not None:
            raise self.error
        if not self.respuestas:
            return {"bloques": [], "advertencias": []}
        return self.respuestas.pop(0)


class ProveedorReintento(ia.ProveedorIA):
    def __init__(self, respuestas):
        self.respuestas = list(respuestas)
        self.llamadas = 0
        self.imagenes = []
        self.invalidas = []

    def _generar(self, imagen_bytes, tipo_mime, respuesta_invalida):
        self.llamadas += 1
        self.imagenes.append(imagen_bytes)
        self.invalidas.append(respuesta_invalida)
        return self.respuestas[self.llamadas - 1]


def _imagen(nombre="horario.jpg", content_type="image/jpeg", contenido=None):
    if contenido is None:
        buffer = io.BytesIO()
        Image.new("RGB", (100, 100), color=(255, 255, 255)).save(buffer, format="JPEG")
        contenido = buffer.getvalue()
    archivo = io.BytesIO(contenido)
    archivo.name = nombre
    archivo.content_type = content_type
    return archivo


def _respuesta_valida():
    return {
        "bloques": [
            {
                "curso": "Cálculo",
                "codigo": "MAT101",
                "grupo": "A",
                "dia": "lunes",
                "hora_inicio": "07:00",
                "hora_fin": "09:00",
                "aula": "A-1",
                "confianza": "alta",
            }
        ],
        "advertencias": [],
    }


def test_analizar_foto_exige_sesion(cliente):
    respuesta = cliente.post("/api/horario/analizar-foto/", {"imagen": _imagen()}, format="multipart")
    assert respuesta.status_code == 401


def test_analizar_foto_rechaza_tipo_invalido(cliente_estudiante, monkeypatch):
    cache.clear()
    monkeypatch.setenv("HORARIO_IA_PROVEEDOR", "anthropic")
    monkeypatch.setenv("ANTHROPIC_API_KEY", "test-key")
    respuesta = cliente_estudiante.post(
        "/api/horario/analizar-foto/",
        {"imagen": _imagen(nombre="horario.txt", content_type="text/plain", contenido=b"abc")},
        format="multipart",
    )
    assert respuesta.status_code == 400
    assert "JPG" in respuesta.data["detail"]


def test_analizar_foto_rechaza_tamano_maximo(cliente_estudiante, monkeypatch):
    cache.clear()
    monkeypatch.setenv("HORARIO_IA_PROVEEDOR", "anthropic")
    monkeypatch.setenv("ANTHROPIC_API_KEY", "test-key")
    grande = _imagen(contenido=b"a" * (5 * 1024 * 1024 + 1))
    respuesta = cliente_estudiante.post("/api/horario/analizar-foto/", {"imagen": grande}, format="multipart")
    assert respuesta.status_code == 400
    assert "5 MB" in respuesta.data["detail"]


def test_analizar_foto_devuelve_bloques_y_no_guarda(cliente_estudiante, monkeypatch):
    cache.clear()
    falso = ProveedorFalso([_respuesta_valida()])
    monkeypatch.setattr("horario.views.analizar_horario", lambda b, t, proveedor=None: falso.analizar(b, t))

    respuesta = cliente_estudiante.post(
        "/api/horario/analizar-foto/", {"imagen": _imagen()}, format="multipart"
    )

    assert respuesta.status_code == 200
    assert respuesta.data["bloques"][0]["curso"] == "Cálculo"
    assert respuesta.data["bloques"][0]["dia"] == "Lunes"
    assert BloqueHorario.objects.count() == 0
    assert len(falso.llamadas) == 1


def test_analizar_foto_reintenta_si_json_invalido(monkeypatch):
    monkeypatch.setenv("HORARIO_IA_PROVEEDOR", "anthropic")
    monkeypatch.setenv("ANTHROPIC_API_KEY", "test-key")
    proveedor = ProveedorReintento([
        "no json",
        '{"bloques":[{"curso":"Física","codigo":null,"grupo":null,"dia":"martes","hora_inicio":"09:00","hora_fin":"11:00","aula":null,"confianza":"media"}],"advertencias":["ok"]}',
    ])

    datos = ia.analizar_horario(_imagen().getvalue(), "image/jpeg", proveedor=proveedor)

    assert datos["bloques"][0]["curso"] == "Física"
    assert proveedor.llamadas == 2
    assert proveedor.invalidas[0] is None
    assert proveedor.invalidas[1] == "no json"


def test_analizar_foto_proveedor_mal_configurado(cliente_estudiante, monkeypatch):
    cache.clear()
    monkeypatch.setenv("HORARIO_IA_PROVEEDOR", "anthropic")
    monkeypatch.delenv("ANTHROPIC_API_KEY", raising=False)

    respuesta = cliente_estudiante.post(
        "/api/horario/analizar-foto/", {"imagen": _imagen()}, format="multipart"
    )

    assert respuesta.status_code == 503
    assert respuesta.data["detail"] == "El servicio de análisis no está configurado. Contacta al administrador."


def test_analizar_foto_respeta_limite_por_usuario(cliente_estudiante, monkeypatch):
    cache.clear()
    monkeypatch.setenv("HORARIO_IA_PROVEEDOR", "anthropic")
    monkeypatch.setenv("ANTHROPIC_API_KEY", "test-key")
    monkeypatch.setattr("horario.views.analizar_horario", lambda b, t, proveedor=None: _respuesta_valida())

    ultima = None
    for _ in range(6):
        ultima = cliente_estudiante.post(
            "/api/horario/analizar-foto/", {"imagen": _imagen()}, format="multipart"
        )

    assert ultima.status_code == 429


def test_recorte_superior_se_aplica_antes_de_enviar_al_proveedor(monkeypatch):
    monkeypatch.setenv("HORARIO_IA_PROVEEDOR", "anthropic")
    monkeypatch.setenv("ANTHROPIC_API_KEY", "test-key")
    buffer = io.BytesIO()
    imagen = Image.new("RGB", (100, 100), color=(255, 255, 255))
    for y in range(12):
        for x in range(100):
            imagen.putpixel((x, y), (0, 0, 0))
    imagen.save(buffer, format="PNG")
    original = buffer.getvalue()

    proveedor = ProveedorReintento([
        '{"bloques":[{"curso":"Física","codigo":null,"grupo":null,"dia":"martes","hora_inicio":"09:00","hora_fin":"11:00","aula":null,"confianza":"media"}],"advertencias":[]}'
    ])

    ia.analizar_horario(original, "image/png", proveedor=proveedor)

    enviada = proveedor.imagenes[0]
    with Image.open(io.BytesIO(enviada)) as recortada:
        assert recortada.size == (100, 88)
        assert recortada.getpixel((0, 0)) == (255, 255, 255)


def test_obtener_proveedor_gemini(monkeypatch):
    monkeypatch.setenv("HORARIO_IA_PROVEEDOR", "gemini")
    monkeypatch.setenv("GEMINI_API_KEY", "k")
    monkeypatch.setenv("GEMINI_MODELO", "modelo-prueba")
    proveedor = ia.obtener_proveedor()
    assert isinstance(proveedor, ia.GeminiProveedor)


def test_gemini_usa_modelo_de_respaldo_cuando_hay_503(monkeypatch):
    import sys
    import types as tipos

    class Parte:
        def from_bytes(data, mime_type):
            return None

        def from_text(text):
            return None

    class Contenido:
        def __init__(self, role, parts):
            pass

    class Configuracion:
        def __init__(self, **kwargs):
            pass

    modelos_usados = []

    class Modelos:
        def generate_content(self, model, contents, config):
            modelos_usados.append(model)
            if len(modelos_usados) == 1:
                raise Exception("503 UNAVAILABLE. high demand")
            return tipos.SimpleNamespace(text='{"bloques":[],"advertencias":[]}')

    class Cliente:
        def __init__(self, api_key):
            self.models = Modelos()

    modulo_genai = tipos.SimpleNamespace(Client=Cliente)
    modulo_genai.types = tipos.SimpleNamespace(
        Part=Parte,
        Content=Contenido,
        GenerateContentConfig=Configuracion,
    )
    monkeypatch.setitem(sys.modules, "google", tipos.SimpleNamespace(genai=modulo_genai))
    monkeypatch.setitem(sys.modules, "google.genai", modulo_genai)
    monkeypatch.setenv("GEMINI_API_KEY", "k")
    monkeypatch.setenv("GEMINI_MODELO", "modelo-1")
    monkeypatch.setenv("GEMINI_MODELOS_RESPALDO", "modelo-2")

    proveedor = ia.GeminiProveedor()
    texto = proveedor._generar(b"imagen", "image/jpeg", None)

    assert '"bloques"' in texto
    assert modelos_usados == ["modelo-1", "modelo-2"]


def test_gemini_proveedor_mal_configurado(monkeypatch):
    monkeypatch.setenv("HORARIO_IA_PROVEEDOR", "gemini")
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    monkeypatch.delenv("GEMINI_MODELO", raising=False)
    proveedor = ia.obtener_proveedor()
    with pytest.raises(ia.ErrorProveedorIA) as error:
        proveedor.analizar(_imagen().getvalue(), "image/jpeg")
    assert error.value.status_code == 503
    assert error.value.mensaje == "El servicio de análisis no está configurado. Contacta al administrador."


def test_guardar_bloques_reemplaza_horario(cliente_estudiante, estudiante):
    BloqueHorario.objects.create(
        usuario=estudiante,
        curso="Viejo",
        aula="",
        docente="",
        dia=1,
        hora_inicio="07:00",
        hora_fin="08:00",
    )

    respuesta = cliente_estudiante.post(
        "/api/horario/bloques/",
        {
            "bloques": [
                {
                    "curso": "Programación",
                    "codigo": "SIS100",
                    "grupo": "A",
                    "dia": "Miércoles",
                    "hora_inicio": "10:00",
                    "hora_fin": "12:00",
                    "aula": "Lab 1",
                    "confianza": "alta",
                }
            ]
        },
        format="json",
    )

    assert respuesta.status_code == 201
    assert BloqueHorario.objects.filter(usuario=estudiante).count() == 1
    bloque = BloqueHorario.objects.get(usuario=estudiante)
    assert bloque.curso == "Programación"
    assert bloque.aula == "Lab 1"
    assert respuesta.data["bloques"][0]["dia"] == "Miércoles"
