from django.db import models


class ServicioMedico(models.Model):
    nombre = models.CharField(max_length=120)
    ubicacion = models.CharField(max_length=200)
    latitud = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    longitud = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    correo = models.EmailField(blank=True, default="")
    telefono = models.CharField(max_length=30, blank=True, default="")

    class Meta:
        verbose_name = "servicio médico"
        verbose_name_plural = "servicios médicos"

    def __str__(self):
        return self.nombre


class Especialidad(models.Model):
    nombre = models.CharField(max_length=80)
    descripcion = models.TextField(blank=True, default="")
    icono = models.CharField(max_length=50, blank=True, default="medical_services")
    orden = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["orden", "id"]

    def __str__(self):
        return self.nombre


class HorarioAtencion(models.Model):
    DIAS = [
        (1, "Lunes"),
        (2, "Martes"),
        (3, "Miércoles"),
        (4, "Jueves"),
        (5, "Viernes"),
        (6, "Sábado"),
        (7, "Domingo"),
    ]

    servicio = models.ForeignKey(
        ServicioMedico, on_delete=models.CASCADE, related_name="horarios"
    )
    especialidad = models.ForeignKey(
        Especialidad,
        on_delete=models.CASCADE,
        related_name="horarios",
        null=True,
        blank=True,
        help_text="Si se indica, sobrescribe el horario general para esta especialidad.",
    )
    dia_semana = models.PositiveSmallIntegerField(choices=DIAS)
    hora_inicio = models.TimeField()
    hora_fin = models.TimeField()

    class Meta:
        ordering = ["dia_semana", "hora_inicio"]
        verbose_name = "horario de atención"
        verbose_name_plural = "horarios de atención"

    def __str__(self):
        destino = self.especialidad.nombre if self.especialidad else self.servicio.nombre
        return f"{destino} - {self.get_dia_semana_display()} {self.hora_inicio}-{self.hora_fin}"
