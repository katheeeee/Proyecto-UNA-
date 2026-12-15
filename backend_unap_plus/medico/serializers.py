from rest_framework import serializers

from .models import Especialidad, HorarioAtencion, ServicioMedico


class HorarioAtencionSerializer(serializers.ModelSerializer):
    dia_nombre = serializers.CharField(source="get_dia_semana_display", read_only=True)
    especialidad = serializers.IntegerField(source="especialidad_id", read_only=True)

    class Meta:
        model = HorarioAtencion
        fields = [
            "id",
            "dia_semana",
            "dia_nombre",
            "hora_inicio",
            "hora_fin",
            "especialidad",
        ]


class HorarioAtencionEscrituraSerializer(serializers.ModelSerializer):
    class Meta:
        model = HorarioAtencion
        fields = ["id", "dia_semana", "hora_inicio", "hora_fin", "especialidad"]


class EspecialidadSerializer(serializers.ModelSerializer):
    horarios = HorarioAtencionSerializer(many=True, read_only=True)

    class Meta:
        model = Especialidad
        fields = ["id", "nombre", "descripcion", "icono", "orden", "horarios"]


class ServicioMedicoSerializer(serializers.ModelSerializer):
    class Meta:
        model = ServicioMedico
        fields = ["id", "nombre", "ubicacion", "latitud", "longitud", "correo", "telefono"]
