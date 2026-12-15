from django.contrib import admin

from .models import DispositivoFCM, Recordatorio


@admin.register(Recordatorio)
class RecordatorioAdmin(admin.ModelAdmin):
    list_display = ("mensaje", "estudiante", "fecha_hora", "enviado", "leido")
    list_filter = ("enviado", "leido")
    search_fields = ("mensaje", "estudiante__username")


@admin.register(DispositivoFCM)
class DispositivoFCMAdmin(admin.ModelAdmin):
    list_display = ("usuario", "plataforma", "fecha_registro")
    list_filter = ("plataforma",)
