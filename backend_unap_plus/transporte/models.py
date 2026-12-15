from django.db import models


class DestinoInterprovincial(models.Model):
    provincia = models.CharField(max_length=100)
    punto_salida = models.CharField(max_length=200, blank=True, default="")
    horarios = models.CharField(max_length=200, blank=True, default="")
    descripcion = models.TextField(blank=True, default="")
    activo = models.BooleanField(default=True)
    orden = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["orden", "provincia"]
        verbose_name = "destino interprovincial"
        verbose_name_plural = "destinos interprovinciales"

    def __str__(self):
        return self.provincia
