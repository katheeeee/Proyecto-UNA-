from django.contrib import admin

from .models import Actividad


@admin.register(Actividad)
class ActividadAdmin(admin.ModelAdmin):
    list_display = ("titulo", "curso", "tipo", "fecha_entrega", "completada", "estudiante")
    list_filter = ("tipo", "completada")
    search_fields = ("titulo", "curso", "estudiante__username")
