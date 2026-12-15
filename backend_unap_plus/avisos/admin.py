from django.contrib import admin

from .models import Aviso


@admin.register(Aviso)
class AvisoAdmin(admin.ModelAdmin):
    list_display = ("titulo", "servicio", "autor", "fecha_actualizacion")
    list_filter = ("servicio",)
    search_fields = ("titulo", "mensaje")
