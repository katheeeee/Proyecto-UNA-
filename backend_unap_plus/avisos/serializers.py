from rest_framework import serializers

from .models import Aviso


class FechaEventoField(serializers.DateTimeField):
    def to_internal_value(self, data):
        if data is None or (isinstance(data, str) and data.strip() in ("", "null", "None")):
            return None
        return super().to_internal_value(data)


class AvisoEntradaSerializer(serializers.Serializer):
    """Solo comprueba que lleguen los datos; las reglas están en AvisoService."""

    titulo = serializers.CharField(allow_blank=True)
    mensaje = serializers.CharField(allow_blank=True)
    # id del servicio (número) o su nombre
    servicio = serializers.CharField(allow_blank=True)
    fecha_evento = FechaEventoField(required=False, allow_null=True)


class AvisoActualizarSerializer(serializers.Serializer):
    titulo = serializers.CharField(required=False, allow_blank=True)
    mensaje = serializers.CharField(required=False, allow_blank=True)
    servicio = serializers.CharField(required=False, allow_blank=True)
    fecha_evento = FechaEventoField(required=False, allow_null=True)


class AvisoSerializer(serializers.ModelSerializer):
    servicio = serializers.CharField(source="servicio.nombre", read_only=True)
    servicio_id = serializers.IntegerField(read_only=True)
    imagen_url = serializers.SerializerMethodField()

    class Meta:
        model = Aviso
        fields = [
            "id",
            "titulo",
            "mensaje",
            "servicio",
            "servicio_id",
            "imagen_url",
            "fecha_evento",
            "fecha_actualizacion",
        ]

    def get_imagen_url(self, aviso):
        if not aviso.imagen:
            return None
        url = aviso.imagen.url
        request = self.context.get("request")
        if request is not None:
            return request.build_absolute_uri(url)
        return url
