from rest_framework import serializers

from horario.serializers import DiaField

from .models import MenuComedor, ObjetoExtraviado


class PlatosField(serializers.Field):
    """Se muestra como lista y se acepta como lista de textos."""

    def to_representation(self, valor):
        return [p.strip() for p in valor.splitlines() if p.strip()]

    def to_internal_value(self, dato):
        if not isinstance(dato, list) or not all(isinstance(p, str) for p in dato):
            raise serializers.ValidationError("Envía una lista de platos.")
        limpios = [p.strip() for p in dato if p.strip()]
        if not limpios:
            raise serializers.ValidationError("Agrega al menos un plato.")
        return "\n".join(limpios)


class MenuSerializer(serializers.ModelSerializer):
    dia = DiaField()
    platos = PlatosField()

    class Meta:
        model = MenuComedor
        fields = ["id", "dia", "comida", "platos", "fecha_actualizacion"]
        read_only_fields = ["id", "fecha_actualizacion"]
        validators = []  # el servicio hace "crear o reemplazar"

    def validate_dia(self, valor):
        if valor > 5:
            raise serializers.ValidationError("El menú es de Lunes a Viernes.")
        return valor


class ObjetoExtraviadoSerializer(serializers.ModelSerializer):
    reportado_por = serializers.SerializerMethodField()
    es_mio = serializers.SerializerMethodField()

    class Meta:
        model = ObjetoExtraviado
        fields = [
            "id", "tipo", "titulo", "descripcion", "lugar", "contacto",
            "resuelto", "fecha_reporte", "reportado_por", "es_mio",
        ]
        read_only_fields = ["id", "fecha_reporte", "reportado_por", "es_mio"]

    def get_reportado_por(self, objeto):
        perfil = getattr(objeto.usuario, "perfil", None)
        return perfil.nombre_completo if perfil else objeto.usuario.username

    def get_es_mio(self, objeto):
        return objeto.usuario_id == self.context["request"].user.id

    def validate_titulo(self, valor):
        if not valor.strip():
            raise serializers.ValidationError("Escribe qué objeto es.")
        return valor.strip()
