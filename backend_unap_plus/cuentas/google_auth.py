import os

from django.contrib.auth import get_user_model
from django.db import transaction
from rest_framework import status
from rest_framework.authtoken.models import Token
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Perfil
from .serializers import LoginGoogleSerializer, representar_usuario

User = get_user_model()

DOMINIO_INSTITUCIONAL = '@est.unap.edu.pe'


def _verificar_id_token(id_token):
    from concurrent.futures import ThreadPoolExecutor, TimeoutError as FuturesTimeout
    from google.auth.transport import requests as google_requests
    from google.oauth2 import id_token as google_id_token

    audiencia = os.environ.get('GOOGLE_OAUTH_CLIENT_ID', '').strip()
    audiencias = [audiencia] if audiencia else None
    request = google_requests.Request()

    def _verificar():
        return google_id_token.verify_oauth2_token(id_token, request, audience=audiencias)

    with ThreadPoolExecutor(max_workers=1) as ex:
        futuro = ex.submit(_verificar)
        try:
            datos = futuro.result(timeout=10)
        except FuturesTimeout as exc:
            raise ValueError('Tiempo de espera agotado al verificar token de Google.') from exc

    if audiencias and datos.get('aud') not in audiencias:
        raise ValueError('Audiencia de token no válida.')
    return datos


class LoginGoogleView(APIView):
    authentication_classes = []
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = LoginGoogleSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        id_token = serializer.validated_data['id_token']
        try:
            datos = _verificar_id_token(id_token)
        except Exception as e:
            print('GOOGLE_AUTH_ERROR', type(e).__name__, str(e))
            return Response(
                {'detail': 'No se pudo verificar la cuenta de Google.'},
                status=status.HTTP_401_UNAUTHORIZED,
            )

        correo = (datos.get('email') or '').strip().lower()
        verificado = bool(datos.get('email_verified'))
        nombre = (datos.get('name') or '').strip()

        if not correo or not verificado:
            return Response(
                {'detail': 'La cuenta de Google no tiene un correo verificado.'},
                status=status.HTTP_400_BAD_REQUEST,
            )
        if not correo.endswith(DOMINIO_INSTITUCIONAL):
            return Response(
                {'detail': 'Usa tu correo institucional (@est.unap.edu.pe).'},
                status=status.HTTP_403_FORBIDDEN,
            )

        with transaction.atomic():
            usuario = User.objects.filter(username__iexact=correo).first()
            if usuario is None:
                usuario = User.objects.filter(email__iexact=correo).first()
            if usuario is None:
                base = nombre or correo.split('@')[0]
                usuario = User.objects.create_user(
                    username=correo,
                    email=correo,
                    password=None,
                    first_name=base[:150],
                )
                usuario.set_unusable_password()
                usuario.save(update_fields=['password'])
                Perfil.objects.create(
                    usuario=usuario,
                    nombre_completo=base[:150],
                )
            else:
                if not usuario.is_active:
                    return Response(
                        {'detail': 'Esta cuenta está desactivada.'},
                        status=status.HTTP_403_FORBIDDEN,
                    )
                perfil, _ = Perfil.objects.get_or_create(
                    usuario=usuario,
                    defaults={'nombre_completo': nombre or usuario.get_full_name() or usuario.username},
                )
                if nombre and not perfil.nombre_completo:
                    perfil.nombre_completo = nombre[:150]
                    perfil.save(update_fields=['nombre_completo'])

        token, _ = Token.objects.get_or_create(user=usuario)
        return Response({'token': token.key, 'usuario': representar_usuario(usuario)})
