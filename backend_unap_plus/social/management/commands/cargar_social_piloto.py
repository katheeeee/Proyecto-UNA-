from django.core.management.base import BaseCommand

from social.models import HorarioAtencionSocial, ServicioSocial


class Command(BaseCommand):
    help = "Carga el Servicio Social (piloto, idempotente)."

    def handle(self, *args, **options):
        servicio, _ = ServicioSocial.objects.update_or_create(
            nombre="Sub Unidad de Servicio Social",
            defaults={
                "descripcion": "Responsable de promover el bienestar social de estudiantes, docentes y personal administrativo a través de programas de asesoría y orientación.",
                "ubicacion": "Estadio Monumental UNA Puno, Tribuna Sur, 2.º nivel",
                "latitud": None,
                "longitud": None,
                "correo": "serviciosocial@unap.edu.pe",
                "telefono": "951 305 452",
            },
        )
        for dia in range(1, 6):  # lunes a viernes
            HorarioAtencionSocial.objects.update_or_create(
                servicio=servicio,
                dia_semana=dia,
                defaults={"hora_inicio": "07:30", "hora_fin": "14:30"},
            )
        self.stdout.write(self.style.SUCCESS("Servicio social cargado."))
