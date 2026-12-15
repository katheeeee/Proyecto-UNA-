from rest_framework import serializers

from .models import Recordatorio


class RecordatorioSerializer(serializers.ModelSerializer):
    actividad_titulo = serializers.CharField(source="actividad.titulo", read_only=True)

    class Meta:
        model = Recordatorio
        fields = [
            "id",
            "actividad",
            "actividad_titulo",
            "mensaje",
            "fecha_hora",
            "leido",
            "enviado",
        ]
        read_only_fields = fields


class DispositivoSerializer(serializers.Serializer):
    token = serializers.CharField(max_length=255)
    plataforma = serializers.ChoiceField(
        choices=["android", "ios", "web"], required=False, default="android"
    )
