from django.conf import settings
from django.db import models

DIAS = [
    (1, "Lunes"),
    (2, "Martes"),
    (3, "Miércoles"),
    (4, "Jueves"),
    (5, "Viernes"),
    (6, "Sábado"),
    (7, "Domingo"),
]


class BloqueHorario(models.Model):
    """Una clase del horario semanal del estudiante (RF02)."""

    usuario = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="bloques_horario",
    )
    curso = models.CharField(max_length=100)
    aula = models.CharField(max_length=50, blank=True, default="")
    docente = models.CharField(max_length=100, blank=True, default="")
    dia = models.PositiveSmallIntegerField(choices=DIAS)  # 1 = lunes ... 7 = domingo
    hora_inicio = models.TimeField()
    hora_fin = models.TimeField()

    class Meta:
        ordering = ["dia", "hora_inicio"]

    def __str__(self):
        return f"{self.curso} ({self.get_dia_display()} {self.hora_inicio:%H:%M})"
