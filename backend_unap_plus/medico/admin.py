from django.contrib import admin

from .models import Especialidad, HorarioAtencion, ServicioMedico

admin.site.register(ServicioMedico)
admin.site.register(Especialidad)
admin.site.register(HorarioAtencion)
