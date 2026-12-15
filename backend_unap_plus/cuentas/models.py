from django.conf import settings
from django.db import models


class Perfil(models.Model):
    """Datos académicos del usuario. El rol sale de `usuario.is_staff`."""

    usuario = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="perfil",
    )
    nombre_completo = models.CharField(max_length=150)
    escuela_profesional = models.CharField(max_length=100, blank=True, default="")
    codigo_estudiante = models.CharField(max_length=20, blank=True, default="")

    def __str__(self):
        return self.nombre_completo
