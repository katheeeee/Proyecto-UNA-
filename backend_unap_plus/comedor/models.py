from django.conf import settings
from django.db import models

DIAS_MENU = [(1, "Lunes"), (2, "Martes"), (3, "Miércoles"), (4, "Jueves"), (5, "Viernes")]


class MenuComedor(models.Model):
    """Menú de una comida (desayuno o almuerzo) de un día de la semana."""

    COMIDAS = [("desayuno", "Desayuno"), ("almuerzo", "Almuerzo")]

    dia = models.PositiveSmallIntegerField(choices=DIAS_MENU)  # 1 = lunes ... 5 = viernes
    comida = models.CharField(max_length=10, choices=COMIDAS)
    platos = models.TextField(help_text="Un plato por línea.")
    fecha_actualizacion = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["dia", "comida"]
        constraints = [
            models.UniqueConstraint(fields=["dia", "comida"], name="un_menu_por_dia_y_comida")
        ]

    def lista_platos(self):
        return [p.strip() for p in self.platos.splitlines() if p.strip()]

    def __str__(self):
        return f"{self.get_comida_display()} del {self.get_dia_display()}"


class ObjetoExtraviado(models.Model):
    """Objeto perdido o encontrado, reportado por un usuario."""

    TIPOS = [("perdido", "Perdido"), ("encontrado", "Encontrado")]

    usuario = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="objetos_reportados"
    )
    tipo = models.CharField(max_length=10, choices=TIPOS)
    titulo = models.CharField(max_length=80)
    descripcion = models.TextField(blank=True, default="")
    lugar = models.CharField(max_length=100, blank=True, default="")
    contacto = models.CharField(max_length=100, blank=True, default="")
    resuelto = models.BooleanField(default=False)
    fecha_reporte = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["resuelto", "-fecha_reporte"]

    def __str__(self):
        return f"{self.get_tipo_display()}: {self.titulo}"
