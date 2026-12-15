from django.db import models


class ServicioSocial(models.Model):
    nombre = models.CharField(max_length=150)
    descripcion = models.TextField(blank=True, default="")
    ubicacion = models.CharField(max_length=200)
    latitud = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    longitud = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    correo = models.EmailField(blank=True, default="")
    telefono = models.CharField(max_length=30, blank=True, default="")

    class Meta:
        verbose_name = "servicio social"
        verbose_name_plural = "servicios sociales"

    def __str__(self):
        return self.nombre


class HorarioAtencionSocial(models.Model):
    DIAS = [
        (1, "Lunes"), (2, "Martes"), (3, "Miércoles"), (4, "Jueves"),
        (5, "Viernes"), (6, "Sábado"), (7, "Domingo"),
    ]
    servicio = models.ForeignKey(ServicioSocial, on_delete=models.CASCADE, related_name="horarios")
    dia_semana = models.PositiveSmallIntegerField(choices=DIAS)
    hora_inicio = models.TimeField()
    hora_fin = models.TimeField()

    class Meta:
        ordering = ["dia_semana", "hora_inicio"]
        verbose_name = "horario de atención"
        verbose_name_plural = "horarios de atención"

    def __str__(self):
        return f"{self.servicio.nombre} - {self.get_dia_semana_display()} {self.hora_inicio}-{self.hora_fin}"
