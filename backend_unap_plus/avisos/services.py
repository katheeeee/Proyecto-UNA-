"""Gestión de Avisos. REQUIERE el servicio de Gestión de Servicios (integración)."""
from servicios.services import ServicioService

from .models import Aviso

MAX_TITULO = 80
MIN_MENSAJE = 10

_SIN_CAMBIO = object()


class AvisoService:
    @staticmethod
    def validar_aviso(titulo, mensaje):
        """Valida el formato de los datos. Lanza ValueError con el motivo."""
        if not isinstance(titulo, str) or not isinstance(mensaje, str):
            raise ValueError("El título y el mensaje deben ser texto.")
        if titulo.strip() == "":
            raise ValueError("El título no puede estar vacío.")
        if len(titulo.strip()) > MAX_TITULO:
            raise ValueError("El título no puede pasar de 80 caracteres.")
        if len(mensaje.strip()) < MIN_MENSAJE:
            raise ValueError("El mensaje debe tener al menos 10 caracteres.")

    @staticmethod
    def _servicio_activo(servicio):
        if servicio is None or (isinstance(servicio, str) and servicio.strip() == ""):
            raise ValueError("Debes indicar el servicio del aviso.")
        activo = ServicioService.verificar_servicio_activo(servicio)  # <-- integración
        if activo is None:
            raise ValueError("El servicio no existe o no está activo.")
        return activo

    @staticmethod
    def registrar_aviso(
        titulo, mensaje, servicio, autor=None, imagen=None, fecha_evento=None
    ):
        """Valida, pide a Gestión de Servicios verificar el servicio y guarda."""
        AvisoService.validar_aviso(titulo, mensaje)
        servicio_activo = AvisoService._servicio_activo(servicio)
        return Aviso.objects.create(
            titulo=titulo.strip(),
            mensaje=mensaje.strip(),
            servicio=servicio_activo,
            autor=autor,
            imagen=imagen,
            fecha_evento=fecha_evento,
        )

    @staticmethod
    def actualizar_aviso(
        aviso,
        titulo=None,
        mensaje=None,
        servicio=None,
        imagen=None,
        fecha_evento=_SIN_CAMBIO,
        quitar_imagen=False,
    ):
        nuevo_titulo = aviso.titulo if titulo is None else titulo
        nuevo_mensaje = aviso.mensaje if mensaje is None else mensaje
        AvisoService.validar_aviso(nuevo_titulo, nuevo_mensaje)
        if servicio is not None:
            aviso.servicio = AvisoService._servicio_activo(servicio)
        if fecha_evento is not _SIN_CAMBIO:
            aviso.fecha_evento = fecha_evento
        if quitar_imagen and aviso.imagen:
            aviso.imagen.delete(save=False)
            aviso.imagen = None
        elif imagen is not None:
            if aviso.imagen:
                aviso.imagen.delete(save=False)
            aviso.imagen = imagen
        aviso.titulo = nuevo_titulo.strip()
        aviso.mensaje = nuevo_mensaje.strip()
        aviso.save()
        return aviso
