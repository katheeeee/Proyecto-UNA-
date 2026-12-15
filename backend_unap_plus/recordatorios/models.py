from django.conf import settings
from django.db import models


class Recordatorio(models.Model):
    """Aviso programado para una actividad (RF04)."""

    estudiante = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="recordatorios",
    )
    actividad = models.ForeignKey(
        "actividades.Actividad",
        on_delete=models.CASCADE,
        related_name="recordatorios",
    )
    fecha_hora = models.DateTimeField()  # momento en que debe avisarse
    mensaje = models.CharField(max_length=400)
    enviado = models.BooleanField(default=False)  # ya se envió la notificación push
    leido = models.BooleanField(default=False)  # el estudiante ya lo vio en la app

    class Meta:
        ordering = ["fecha_hora"]

    def __str__(self):
        return f"{self.mensaje} ({self.fecha_hora:%d/%m/%Y %H:%M})"


class DispositivoFCM(models.Model):
    """Token de Firebase Cloud Messaging de un celular del usuario."""

    PLATAFORMAS = [("android", "Android"), ("ios", "iOS"), ("web", "Web")]

    usuario = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="dispositivos",
    )
    token = models.CharField(max_length=255, unique=True)
    plataforma = models.CharField(max_length=20, choices=PLATAFORMAS, default="android")
    fecha_registro = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.usuario} - {self.plataforma}"
