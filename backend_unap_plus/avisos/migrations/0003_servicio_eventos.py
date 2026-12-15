from django.db import migrations

NOMBRE_SERVICIO = "Eventos universitarios"


def crear_servicio(apps, schema_editor):
    Servicio = apps.get_model("servicios", "Servicio")
    Servicio.objects.get_or_create(
        nombre=NOMBRE_SERVICIO,
        defaults={
            "descripcion": "Eventos y actividades organizadas por la universidad.",
            "categoria": "avisos",
            "estado": True,
        },
    )


def eliminar_servicio(apps, schema_editor):
    Servicio = apps.get_model("servicios", "Servicio")
    Servicio.objects.filter(nombre=NOMBRE_SERVICIO, avisos__isnull=True).delete()


class Migration(migrations.Migration):

    dependencies = [
        ("avisos", "0002_aviso_fecha_evento_aviso_imagen"),
        ("servicios", "0001_initial"),
    ]

    operations = [
        migrations.RunPython(crear_servicio, eliminar_servicio),
    ]
