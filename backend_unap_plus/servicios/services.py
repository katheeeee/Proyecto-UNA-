"""Gestión de Servicios: interfaz pública del componente (la usan los avisos)."""
from .models import Servicio


class ServicioService:
    @staticmethod
    def verificar_servicio_activo(identificador):
        """Devuelve el Servicio si existe y está activo; si no, None.

        `identificador` puede ser el id (número) o el nombre del servicio.
        """
        if isinstance(identificador, bool):
            return None
        if isinstance(identificador, int) or (
            isinstance(identificador, str) and identificador.strip().isdigit()
        ):
            return Servicio.objects.filter(pk=int(identificador), estado=True).first()
        if isinstance(identificador, str) and identificador.strip():
            return Servicio.objects.filter(
                nombre__iexact=identificador.strip(), estado=True
            ).first()
        return None
