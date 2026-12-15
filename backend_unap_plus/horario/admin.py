from django.contrib import admin

from .models import BloqueHorario


@admin.register(BloqueHorario)
class BloqueHorarioAdmin(admin.ModelAdmin):
    list_display = ("curso", "usuario", "dia", "hora_inicio", "hora_fin", "aula")
    list_filter = ("dia",)
    search_fields = ("curso", "usuario__username", "docente")
