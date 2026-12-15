from rest_framework import serializers

from .models import HorarioAtencionSocial, ServicioSocial


class HorarioAtencionSocialSerializer(serializers.ModelSerializer):
    dia_nombre = serializers.CharField(source="get_dia_semana_display", read_only=True)

    class Meta:
        model = HorarioAtencionSocial
        fields = ["id", "dia_semana", "dia_nombre", "hora_inicio", "hora_fin"]


class HorarioAtencionSocialEscrituraSerializer(serializers.ModelSerializer):
    class Meta:
        model = HorarioAtencionSocial
        fields = ["id", "dia_semana", "hora_inicio", "hora_fin"]


class ServicioSocialSerializer(serializers.ModelSerializer):
    class Meta:
        model = ServicioSocial
        fields = ["id", "nombre", "descripcion", "ubicacion", "latitud", "longitud", "correo", "telefono"]
