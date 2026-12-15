from django.db import migrations


def asignar_superadmin(apps, schema_editor):
    User = apps.get_model("auth", "User")
    Perfil = apps.get_model("cuentas", "Perfil")
    for usuario in User.objects.filter(is_staff=True) | User.objects.filter(is_superuser=True):
        perfil, _ = Perfil.objects.get_or_create(
            usuario=usuario,
            defaults={
                "nombre_completo": (
                    f"{usuario.first_name} {usuario.last_name}".strip()
                    or usuario.username
                )
            },
        )
        perfil.rol = "superadmin"
        perfil.save(update_fields=["rol"])


def revertir(apps, schema_editor):
    Perfil = apps.get_model("cuentas", "Perfil")
    Perfil.objects.filter(rol="superadmin").update(rol="estudiante")


class Migration(migrations.Migration):

    dependencies = [
        ("cuentas", "0003_perfil_rol"),
    ]

    operations = [
        migrations.RunPython(asignar_superadmin, revertir),
    ]
