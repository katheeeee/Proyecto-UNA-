from rest_framework import serializers

from .models import DestinoInterprovincial


class DestinoInterprovincialSerializer(serializers.ModelSerializer):
    class Meta:
        model = DestinoInterprovincial
        fields = ["id", "provincia", "punto_salida", "horarios", "descripcion", "activo", "orden"]
