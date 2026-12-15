from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand
from django.db import transaction
from django.db.models import Q

from cuentas.models import Perfil

User = get_user_model()

CUENTAS = [
    ("admin@est.unap.edu.pe", "Administrador", "UnapDemo2026", "superadmin"),
    ("avisos@est.unap.edu.pe", "Encargado de Avisos", "Avisos2026", "avisos"),
    ("comedor@est.unap.edu.pe", "Encargado de Comedor", "Comedor2026", "comedor"),
    (
        "transporte@est.unap.edu.pe",
        "Encargado de Transporte",
        "Transporte2026",
        "transporte",
    ),
    ("medico@est.unap.edu.pe", "Encargado de Médico", "Medico2026", "medico"),
    ("social@est.unap.edu.pe", "Encargado de Social", "Social2026", "social"),
    (
        "servicios@est.unap.edu.pe",
        "Encargado de Servicios",
        "Servicios2026",
        "servicios",
    ),
]


class Command(BaseCommand):
    help = "Crea o actualiza las cuentas de encargado por área de UNA+."

    @transaction.atomic
    def handle(self, *args, **options):
        for correo, nombre, contrasena, rol in CUENTAS:
            usuario = User.objects.filter(
                Q(username__iexact=correo) | Q(email__iexact=correo)
            ).first()
            creado = usuario is None
            if usuario is None:
                usuario = User.objects.create_user(
                    username=correo,
                    email=correo,
                    password=contrasena,
                    first_name=nombre,
                )
            usuario.email = correo
            usuario.first_name = nombre
            usuario.is_staff = rol == "superadmin"
            if rol != "superadmin":
                usuario.is_superuser = False
            usuario.save()

            perfil, _ = Perfil.objects.get_or_create(
                usuario=usuario,
                defaults={"nombre_completo": nombre},
            )
            perfil.nombre_completo = nombre
            perfil.rol = rol
            perfil.save()

            estado = "creada" if creado else "actualizada"
            self.stdout.write(f"{correo} -> {rol} ({estado})")
