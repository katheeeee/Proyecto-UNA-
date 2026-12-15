from .models import Actividad


class ActividadRepository:
    """Único lugar que habla con la base de datos para las actividades."""

    def guardar(self, datos):
        return Actividad.objects.create(**datos)

    def obtener_por_id(self, actividad_id):
        return Actividad.objects.filter(id=actividad_id).first()

    def obtener_por_estudiante(self, estudiante):
        return Actividad.objects.filter(estudiante=estudiante).order_by("fecha_entrega")
