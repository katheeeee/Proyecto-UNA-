from django.conf import settings
from django.db import models


class Perfil(models.Model):
    """Datos académicos y rol del usuario dentro de la aplicación."""

    ROLES = [
        ("estudiante", "Estudiante"),
        ("superadmin", "Superadministrador"),
        ("avisos", "Encargado de avisos"),
        ("comedor", "Encargado de comedor"),
        ("transporte", "Encargado de transporte"),
        ("medico", "Encargado de servicio médico"),
        ("social", "Encargado de servicio social"),
        ("servicios", "Encargado de servicios"),
    ]

    usuario = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="perfil",
    )
    nombre_completo = models.CharField(max_length=150)
    escuela_profesional = models.CharField(max_length=100, blank=True, default="")
    codigo_estudiante = models.CharField(max_length=20, blank=True, default="")
    telefono = models.CharField(max_length=20, blank=True, default="")
    rol = models.CharField(max_length=20, choices=ROLES, default="estudiante")

    def __str__(self):
        return self.nombre_completo
