from django.utils import timezone
from rest_framework import serializers

from .models import Actividad


class ActividadRegistroSerializer(serializers.Serializer):
    """Datos para crear una actividad. El estudiante sale del token."""

    titulo = serializers.CharField(max_length=150)
    curso = serializers.CharField(max_length=100)
    tipo = serializers.ChoiceField(choices=["tarea", "evaluacion", "actividad"])
    fecha_entrega = serializers.DateTimeField()
    descripcion = serializers.CharField(required=False, allow_blank=True, default="")


class ActividadSerializer(serializers.ModelSerializer):
    class Meta:
        model = Actividad
        fields = [
            "id",
            "titulo",
            "curso",
            "tipo",
            "fecha_entrega",
            "descripcion",
            "completada",
            "fecha_registro",
        ]
        read_only_fields = ["id", "fecha_registro"]

    def validate_fecha_entrega(self, valor):
        # Solo se exige fecha futura si la fecha realmente cambia.
        if self.instance is not None and valor == self.instance.fecha_entrega:
            return valor
        if valor <= timezone.now():
            raise serializers.ValidationError("La fecha de entrega debe ser futura.")
        return valor
