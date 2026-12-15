from django.contrib.auth import authenticate, get_user_model
from django.db.models import Q
from django.shortcuts import get_object_or_404
from rest_framework import generics, status
from rest_framework.authtoken.models import Token
from rest_framework.permissions import AllowAny, IsAdminUser
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Perfil
from .serializers import (
    CambiarContrasenaSerializer,
    LoginSerializer,
    PerfilActualizarSerializer,
    RegistroSerializer,
    UsuarioAdminActualizarSerializer,
    UsuarioAdminSerializer,
    representar_usuario,
)

User = get_user_model()


class RegistroView(APIView):
    """RF01: registro de estudiantes. Los administradores se crean en el panel."""

    authentication_classes = []
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = RegistroSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        usuario = serializer.save()
        token, _ = Token.objects.get_or_create(user=usuario)
        return Response(
            {"token": token.key, "usuario": representar_usuario(usuario)},
            status=status.HTTP_201_CREATED,
        )


class LoginView(APIView):
    """RF01: inicio de sesión con correo y contraseña. Devuelve el token."""

    authentication_classes = []
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        correo = serializer.validated_data["correo"].strip()
        contrasena = serializer.validated_data["contrasena"]

        usuario = authenticate(username=correo, password=contrasena)
        if usuario is None:
            usuario = authenticate(username=correo.lower(), password=contrasena)
        if usuario is None:
            return Response(
                {"detail": "Correo o contraseña incorrectos."},
                status=status.HTTP_401_UNAUTHORIZED,
            )

        token, _ = Token.objects.get_or_create(user=usuario)
        return Response({"token": token.key, "usuario": representar_usuario(usuario)})


class LogoutView(APIView):
    def post(self, request):
        Token.objects.filter(user=request.user).delete()
        return Response({"detail": "Sesión cerrada."})


class PerfilView(APIView):
    def get(self, request):
        return Response(representar_usuario(request.user))

    def patch(self, request):
        serializer = PerfilActualizarSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        datos = serializer.validated_data

        perfil, _ = Perfil.objects.get_or_create(
            usuario=request.user,
            defaults={
                "nombre_completo": request.user.get_full_name() or request.user.username
            },
        )
        if "nombre" in datos:
            perfil.nombre_completo = datos["nombre"]
        if "escuela_profesional" in datos:
            perfil.escuela_profesional = datos["escuela_profesional"]
        if "codigo" in datos:
            perfil.codigo_estudiante = datos["codigo"]
        perfil.save()

        usuario = User.objects.get(pk=request.user.pk)
        return Response(representar_usuario(usuario))


class CambiarContrasenaView(APIView):
    def post(self, request):
        serializer = CambiarContrasenaSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        if not request.user.check_password(serializer.validated_data["actual"]):
            return Response(
                {"actual": ["La contraseña actual no es correcta."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        request.user.set_password(serializer.validated_data["nueva"])
        request.user.save()
        # Se invalidan las sesiones anteriores y se entrega un token nuevo.
        Token.objects.filter(user=request.user).delete()
        token = Token.objects.create(user=request.user)
        return Response({"detail": "Contraseña actualizada.", "token": token.key})


# ----------------------- Panel de administración (RF07) -----------------------


class UsuarioAdminListView(generics.ListAPIView):
    permission_classes = [IsAdminUser]
    serializer_class = UsuarioAdminSerializer

    def get_queryset(self):
        usuarios = User.objects.select_related("perfil").order_by("id")
        rol = self.request.query_params.get("rol")
        if rol == "administrador":
            usuarios = usuarios.filter(is_staff=True)
        elif rol == "estudiante":
            usuarios = usuarios.filter(is_staff=False)

        activo = self.request.query_params.get("activo")
        if activo in ("true", "1"):
            usuarios = usuarios.filter(is_active=True)
        elif activo in ("false", "0"):
            usuarios = usuarios.filter(is_active=False)

        texto = (self.request.query_params.get("q") or "").strip()
        if texto:
            usuarios = usuarios.filter(
                Q(username__icontains=texto)
                | Q(perfil__nombre_completo__icontains=texto)
            )
        return usuarios


class UsuarioAdminDetalleView(APIView):
    permission_classes = [IsAdminUser]

    def get(self, request, pk):
        usuario = get_object_or_404(User.objects.select_related("perfil"), pk=pk)
        return Response(UsuarioAdminSerializer(usuario).data)

    def patch(self, request, pk):
        usuario = get_object_or_404(User.objects.select_related("perfil"), pk=pk)
        serializer = UsuarioAdminActualizarSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        datos = serializer.validated_data

        if usuario.pk == request.user.pk and (
            datos.get("activo") is False or datos.get("rol") == "estudiante"
        ):
            return Response(
                {"detail": "No puedes desactivarte ni quitarte el rol de administrador."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if "activo" in datos:
            usuario.is_active = datos["activo"]
        if "rol" in datos:
            usuario.is_staff = datos["rol"] == "administrador"
        usuario.save()

        if "activo" in datos and not datos["activo"]:
            Token.objects.filter(user=usuario).delete()

        return Response(UsuarioAdminSerializer(usuario).data)
