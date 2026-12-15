from django.conf import settings
from django.db import models


class Actividad(models.Model):
    """Tarea, evaluación o actividad de un estudiante (RF03)."""

    TIPOS_ACTIVIDAD = [
        ("tarea", "Tarea"),
        ("evaluacion", "Evaluación"),
        ("actividad", "Actividad"),
    ]

    estudiante = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="actividades",
    )
    titulo = models.CharField(max_length=150)
    curso = models.CharField(max_length=100)
    tipo = models.CharField(max_length=20, choices=TIPOS_ACTIVIDAD)
    fecha_entrega = models.DateTimeField()
    descripcion = models.TextField(blank=True, default="")
    completada = models.BooleanField(default=False)
    fecha_registro = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["fecha_entrega"]

    def __str__(self):
        return self.titulo
