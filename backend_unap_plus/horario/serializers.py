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
    """Se muestra como «Lunes»... y se acepta como nombre o número del 1 al 7."""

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
