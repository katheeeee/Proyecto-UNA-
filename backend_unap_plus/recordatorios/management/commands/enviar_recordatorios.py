from django.conf import settings
from django.core.management.base import BaseCommand, CommandError

from recordatorios.notificaciones import NotificadorConsola, NotificadorFCM
from recordatorios.services import enviar_pendientes


class Command(BaseCommand):
    help = (
        "Envía por notificación push (Firebase) los recordatorios que ya les toca. "
        "Programa este comando cada minuto (Programador de tareas de Windows o cron)."
    )

    def add_arguments(self, parser):
        parser.add_argument(
            "--simular",
            action="store_true",
            help="No usa Firebase: escribe los envíos en pantalla.",
        )

    def handle(self, *args, **opciones):
        if opciones["simular"]:
            notificador = NotificadorConsola()
        else:
            ruta = settings.FIREBASE_CREDENTIALS
            if not ruta:
                raise CommandError(
                    "Falta la variable de entorno FIREBASE_CREDENTIALS con la ruta "
                    "al JSON de Firebase. Usa --simular para probar sin Firebase."
                )
            try:
                notificador = NotificadorFCM(ruta)
            except ImportError:
                raise CommandError("Instala firebase-admin: pip install firebase-admin")

        enviados = enviar_pendientes(notificador)
        self.stdout.write(self.style.SUCCESS(f"Recordatorios enviados: {enviados}"))
