from rest_framework import serializers

from .models import Aviso


class AvisoEntradaSerializer(serializers.Serializer):
    """Solo comprueba que lleguen los datos; las reglas están en AvisoService."""

    titulo = serializers.CharField(allow_blank=True)
    mensaje = serializers.CharField(allow_blank=True)
    # id del servicio (número) o su nombre
    servicio = serializers.CharField(allow_blank=True)


class AvisoActualizarSerializer(serializers.Serializer):
    titulo = serializers.CharField(required=False, allow_blank=True)
    mensaje = serializers.CharField(required=False, allow_blank=True)
    servicio = serializers.CharField(required=False, allow_blank=True)


class AvisoSerializer(serializers.ModelSerializer):
    servicio = serializers.CharField(source="servicio.nombre", read_only=True)
    servicio_id = serializers.IntegerField(read_only=True)

    class Meta:
        model = Aviso
        fields = [
            "id",
            "titulo",
            "mensaje",
            "servicio",
            "servicio_id",
            "fecha_actualizacion",
        ]
