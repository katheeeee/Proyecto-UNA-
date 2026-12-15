from django.core.management.base import BaseCommand

from servicios.models import Servicio

PILOTO = [
    (
        "Comedor universitario",
        "comedor",
        "Información del comedor universitario (menú y horarios). "
        "Pendiente de actualización por el responsable.",
    ),
    (
        "Transporte universitario",
        "transporte",
        "Información del transporte universitario (rutas y horarios). "
        "Pendiente de actualización por el responsable.",
    ),
    (
        "Servicio médico",
        "medico",
        "Información del servicio médico (horarios de atención). "
        "Pendiente de actualización por el responsable.",
    ),
    (
        "Servicio social",
        "social",
        "Información y orientación del Servicio Social universitario (bienestar social, asesoría y orientación). "
        "Pendiente de actualización por el responsable.",
    ),
]


class Command(BaseCommand):
    help = "Crea los tres servicios iniciales si todavía no existen (no pisa los editados)."

    def handle(self, *args, **opciones):
        creados = 0
        for nombre, categoria, descripcion in PILOTO:
            _, creado = Servicio.objects.get_or_create(
                nombre=nombre,
                defaults={"categoria": categoria, "descripcion": descripcion, "estado": True},
            )
            creados += int(creado)
        self.stdout.write(self.style.SUCCESS(f"Servicios creados: {creados}"))
