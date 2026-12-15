from django.contrib.auth import get_user_model
from django.db import transaction
from rest_framework import serializers

from .models import Perfil
from .permisos import modulos_de, rol_efectivo

User = get_user_model()

DOMINIO_INSTITUCIONAL = "@est.unap.edu.pe"
ROLES = tuple(rol for rol, _ in Perfil.ROLES)
ROLES_API = ROLES + ("administrador",)


def rol_de(usuario):
    return rol_efectivo(usuario)


def representar_usuario(usuario):
    """Datos del usuario tal como los recibe la app."""
    perfil = getattr(usuario, "perfil", None)
    if perfil is not None and perfil.nombre_completo:
        nombre = perfil.nombre_completo
    else:
        nombre = usuario.get_full_name() or usuario.username
    return {
        "id": usuario.id,
        "correo": usuario.email or usuario.username,
        "nombre": nombre,
        "escuela_profesional": perfil.escuela_profesional if perfil else "",
        "codigo": perfil.codigo_estudiante if perfil else "",
        "telefono": perfil.telefono if perfil else "",
        "rol": rol_de(usuario),
        "modulos": modulos_de(usuario),
    }


class RegistroSerializer(serializers.Serializer):
    correo = serializers.EmailField(max_length=150)
    contrasena = serializers.CharField(
        write_only=True, min_length=8, max_length=128, trim_whitespace=False
    )
    nombre = serializers.CharField(max_length=150)
    escuela_profesional = serializers.CharField(
        max_length=100, required=False, allow_blank=True, default=""
    )
    codigo = serializers.CharField(
        max_length=20, required=False, allow_blank=True, default=""
    )
    telefono = serializers.CharField(
        max_length=20, required=False, allow_blank=True, default=""
    )

    def validate_correo(self, valor):
        correo = valor.strip().lower()
        if not correo.endswith(DOMINIO_INSTITUCIONAL):
            raise serializers.ValidationError(
                "Use su correo institucional (@est.unap.edu.pe)."
            )
        existe = (
            User.objects.filter(username__iexact=correo).exists()
            or User.objects.filter(email__iexact=correo).exists()
        )
        if existe:
            raise serializers.ValidationError("Ya existe una cuenta con ese correo.")
        return correo

    def create(self, datos):
        with transaction.atomic():
            usuario = User.objects.create_user(
                username=datos["correo"],
                email=datos["correo"],
                password=datos["contrasena"],
                first_name=datos["nombre"][:150],
            )
            Perfil.objects.create(
                usuario=usuario,
                nombre_completo=datos["nombre"],
                escuela_profesional=datos.get("escuela_profesional", ""),
                codigo_estudiante=datos.get("codigo", ""),
                telefono=datos.get("telefono", ""),
            )
        return usuario


class LoginSerializer(serializers.Serializer):
    # CharField (no EmailField) para que el administrador pueda entrar con "admin".
    correo = serializers.CharField()
    contrasena = serializers.CharField(trim_whitespace=False)


class LoginGoogleSerializer(serializers.Serializer):
    id_token = serializers.CharField()


class PerfilActualizarSerializer(serializers.Serializer):
    nombre = serializers.CharField(max_length=150, required=False)
    escuela_profesional = serializers.CharField(
        max_length=100, required=False, allow_blank=True
    )
    codigo = serializers.CharField(max_length=20, required=False, allow_blank=True)
    telefono = serializers.CharField(max_length=20, required=False, allow_blank=True)


class CambiarContrasenaSerializer(serializers.Serializer):
    actual = serializers.CharField(trim_whitespace=False)
    nueva = serializers.CharField(min_length=8, max_length=128, trim_whitespace=False)


class UsuarioAdminSerializer(serializers.Serializer):
    """Solo lectura: lista de usuarios para el panel de administración."""

    def to_representation(self, usuario):
        datos = representar_usuario(usuario)
        datos["activo"] = usuario.is_active
        datos["fecha_registro"] = serializers.DateTimeField().to_representation(
            usuario.date_joined
        )
        return datos


class UsuarioAdminActualizarSerializer(serializers.Serializer):
    activo = serializers.BooleanField(required=False)
    rol = serializers.ChoiceField(choices=ROLES_API, required=False)


class UsuarioAdminCrearSerializer(serializers.Serializer):
    nombre = serializers.CharField(max_length=150)
    correo = serializers.EmailField(max_length=150)
    contrasena = serializers.CharField(
        write_only=True, min_length=8, max_length=128, trim_whitespace=False
    )
    rol = serializers.ChoiceField(choices=ROLES)
    escuela_profesional = serializers.CharField(
        max_length=100, required=False, allow_blank=True, default=""
    )

    def validate_correo(self, valor):
        correo = valor.strip().lower()
        if not correo.endswith(DOMINIO_INSTITUCIONAL):
            raise serializers.ValidationError(
                "Use su correo institucional (@est.unap.edu.pe)."
            )
        if (
            User.objects.filter(username__iexact=correo).exists()
            or User.objects.filter(email__iexact=correo).exists()
        ):
            raise serializers.ValidationError("Ya existe una cuenta con ese correo.")
        return correo
