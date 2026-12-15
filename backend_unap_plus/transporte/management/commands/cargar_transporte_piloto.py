from django.core.management.base import BaseCommand

from transporte.models import DestinoInterprovincial

DESTINOS = [
    ("Melgar", 1),
    ("Azángaro", 2),
    ("Yunguyo", 3),
    ("Huancané", 4),
]


class Command(BaseCommand):
    help = "Carga destinos interprovinciales piloto (idempotente)."

    def handle(self, *args, **options):
        creados = 0
        for provincia, orden in DESTINOS:
            _, creado = DestinoInterprovincial.objects.get_or_create(
                provincia=provincia,
                defaults={
                    "punto_salida": "",
                    "horarios": "",
                    "descripcion": "Servicio gratuito para estudiantes.",
                    "activo": True,
                    "orden": orden,
                },
            )
            creados += int(creado)
        self.stdout.write(self.style.SUCCESS(f"Destinos creados: {creados}"))
