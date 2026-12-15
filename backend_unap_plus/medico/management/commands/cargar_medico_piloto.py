from django.core.management.base import BaseCommand

from medico.models import Especialidad, HorarioAtencion, ServicioMedico


class Command(BaseCommand):
    help = "Carga el servicio médico de la UNA con sus especialidades y horarios (idempotente)."

    def handle(self, *args, **options):
        servicio, _ = ServicioMedico.objects.update_or_create(
            nombre="Hospital Universitario (UNA Puno)",
            defaults={
                "ubicacion": "Hospital Universitario, Universidad Nacional del Altiplano - Puno",
                "latitud": None,
                "longitud": None,
                "correo": "gvriquelme@unap.edu.pe",
                "telefono": "973 112 046",
            },
        )

        especialidades = [
            ("Medicina general", "Atención médica general.", "medical_services", 1),
            ("Odontología", "Atención odontológica.", "dentistry", 2),
            ("Psicología", "Atención psicológica.", "psychology", 3),
            ("Tópico", "Atención de tópicos y primeros auxilios.", "healing", 4),
            ("Laboratorio", "Análisis y exámenes de laboratorio.", "biotech", 5),
            ("Farmacia", "Dispensación de medicamentos.", "local_pharmacy", 6),
        ]
        for nombre, descripcion, icono, orden in especialidades:
            Especialidad.objects.update_or_create(
                nombre=nombre,
                defaults={"descripcion": descripcion, "icono": icono, "orden": orden},
            )

        # Horario general: lunes a viernes, 08:00 a 18:00
        for dia in range(1, 6):
            HorarioAtencion.objects.update_or_create(
                servicio=servicio,
                especialidad=None,
                dia_semana=dia,
                defaults={"hora_inicio": "08:00", "hora_fin": "18:00"},
            )

        self.stdout.write(self.style.SUCCESS("Servicio médico cargado."))
