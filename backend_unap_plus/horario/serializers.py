import unicodedata

from rest_framework import serializers

from .models import DIAS, BloqueHorario

NOMBRE_POR_NUMERO = dict(DIAS)


def _sin_acentos(texto):
    normalizado = unicodedata.normalize("NFD", texto)
    return "".join(c for c in normalizado if unicodedata.category(c) != "Mn")


NUMERO_POR_NOMBRE = {
    _sin_acentos(nombre).lower(): numero for numero, nombre in DIAS
}


class DiaField(serializers.Field):
    default_error_messages = {
        "invalido": "Día no válido. Usa de Lunes a Domingo (o un número del 1 al 7).",
    }

    def to_representation(self, valor):
        return NOMBRE_POR_NUMERO[valor]

    def to_internal_value(self, dato):
        if isinstance(dato, bool):
            self.fail("invalido")
        if isinstance(dato, int) or (isinstance(dato, str) and dato.strip().isdigit()):
            numero = int(dato)
            if numero in NOMBRE_POR_NUMERO:
                return numero
            self.fail("invalido")
        if isinstance(dato, str):
            clave = _sin_acentos(dato).strip().lower()
            if clave in NUMERO_POR_NOMBRE:
                return NUMERO_POR_NOMBRE[clave]
        self.fail("invalido")


class BloqueHorarioSerializer(serializers.ModelSerializer):
    dia = DiaField()

    class Meta:
        model = BloqueHorario
        fields = ["id", "curso", "aula", "docente", "dia", "hora_inicio", "hora_fin"]
        read_only_fields = ["id"]

    def validate(self, datos):
        instancia = self.instance
        inicio = datos.get("hora_inicio", getattr(instancia, "hora_inicio", None))
        fin = datos.get("hora_fin", getattr(instancia, "hora_fin", None))
        dia = datos.get("dia", getattr(instancia, "dia", None))

        if inicio is not None and fin is not None and fin <= inicio:
            raise serializers.ValidationError(
                {"hora_fin": "La hora de fin debe ser posterior a la hora de inicio."}
            )

        usuario = self.context["request"].user
        cruces = BloqueHorario.objects.filter(
            usuario=usuario, dia=dia, hora_inicio__lt=fin, hora_fin__gt=inicio
        )
        if instancia is not None:
            cruces = cruces.exclude(pk=instancia.pk)
        choque = cruces.first()
        if choque is not None:
            raise serializers.ValidationError(
                f"Se cruza con «{choque.curso}» "
                f"({choque.hora_inicio:%H:%M} a {choque.hora_fin:%H:%M})."
            )
        return datos


class BloqueDetectadoSerializer(serializers.Serializer):
    curso = serializers.CharField(max_length=150, allow_blank=False)
    codigo = serializers.CharField(max_length=50, allow_blank=True, allow_null=True, required=False, default=None)
    grupo = serializers.CharField(max_length=50, allow_blank=True, allow_null=True, required=False, default=None)
    dia = DiaField()
    hora_inicio = serializers.TimeField()
    hora_fin = serializers.TimeField()
    aula = serializers.CharField(max_length=50, allow_blank=True, allow_null=True, required=False, default=None)
    confianza = serializers.ChoiceField(choices=["alta", "media", "baja"], required=False, default="media")

    def validate(self, datos):
        inicio = datos.get("hora_inicio")
        fin = datos.get("hora_fin")
        if inicio is not None and fin is not None and fin <= inicio:
            raise serializers.ValidationError(
                {"hora_fin": "La hora de fin debe ser posterior a la hora de inicio."}
            )
        for campo in ("codigo", "grupo", "aula"):
            valor = datos.get(campo)
            if isinstance(valor, str):
                valor = valor.strip()
                if valor.lower() in {"sin asignar", "sin asignación", "sin asignacion", "null", "none"}:
                    valor = ""
                datos[campo] = valor or None
        curso = datos.get("curso")
        if isinstance(curso, str):
            datos["curso"] = " ".join(curso.split())
        return datos


class AnalisisHorarioRespuestaSerializer(serializers.Serializer):
    bloques = BloqueDetectadoSerializer(many=True)
    advertencias = serializers.ListField(
        child=serializers.CharField(allow_blank=False), required=False, default=list
    )

    def to_representation(self, instance):
        data = super().to_representation(instance)
        # Normaliza el día al formato legible usado por la app (ej. "Lunes").
        bloques = []
        for bloque in data.get("bloques", []):
            dia = bloque.get("dia")
            if isinstance(dia, int) and dia in NOMBRE_POR_NUMERO:
                bloque["dia"] = NOMBRE_POR_NUMERO[dia]
            elif isinstance(dia, str):
                try:
                    interno = DiaField().to_internal_value(dia)
                    bloque["dia"] = NOMBRE_POR_NUMERO.get(interno, dia)
                except Exception:
                    pass
            bloques.append(bloque)
        data["bloques"] = bloques
        return data


class GuardarBloquesSerializer(serializers.Serializer):
    bloques = BloqueDetectadoSerializer(many=True, allow_empty=True)
