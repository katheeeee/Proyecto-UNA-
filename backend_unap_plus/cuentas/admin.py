from django.contrib import admin

from .models import Perfil


@admin.register(Perfil)
class PerfilAdmin(admin.ModelAdmin):
    list_display = ("nombre_completo", "usuario", "escuela_profesional", "codigo_estudiante")
    search_fields = ("nombre_completo", "usuario__username", "codigo_estudiante")
    list_filter = ("escuela_profesional",)
