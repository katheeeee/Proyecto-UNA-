from django.conf import settings
from django.db import models

from servicios.models import Servicio


class Aviso(models.Model):
    """Aviso o comunicado institucional que ve el estudiante (RF06)."""

    titulo = models.CharField(max_length=80)
    mensaje = models.TextField()
    servicio = models.ForeignKey(
        Servicio, on_delete=models.PROTECT, related_name="avisos"
    )
    autor = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="avisos_publicados",
    )
    fecha_creacion = models.DateTimeField(auto_now_add=True)
    fecha_actualizacion = models.DateTimeField(auto_now=True)
    fecha_evento = models.DateTimeField(null=True, blank=True)
    imagen = models.ImageField(upload_to="avisos/", null=True, blank=True)

    class Meta:
        ordering = ["-fecha_actualizacion", "-id"]

    def __str__(self):
        return self.titulo
