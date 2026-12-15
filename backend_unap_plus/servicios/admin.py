from django.contrib import admin

from .models import Servicio


@admin.register(Servicio)
class ServicioAdmin(admin.ModelAdmin):
    list_display = ("nombre", "categoria", "estado", "fecha_actualizacion")
    list_filter = ("categoria", "estado")
    search_fields = ("nombre", "descripcion")
    actions = ["activar", "desactivar"]

    @admin.action(description="Activar los servicios seleccionados")
    def activar(self, request, queryset):
        for servicio in queryset:
            servicio.estado = True
            servicio.save()

    @admin.action(description="Desactivar los servicios seleccionados")
    def desactivar(self, request, queryset):
        for servicio in queryset:
            servicio.estado = False
            servicio.save()
