from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from config.utilidades import es_verdadero
from cuentas.permisos import EsGestorModulo, es_gestor_modulo

from .models import DestinoInterprovincial
from .serializers import DestinoInterprovincialSerializer

CONTACTO = "transporte@unap.edu.pe"


class InterprovincialView(APIView):
    def get_permissions(self):
        if self.request.method == "POST":
            return [EsGestorModulo("transporte")]
        return [AllowAny()]

    def get(self, request):
        destinos = DestinoInterprovincial.objects.all()
        ver_todos = es_gestor_modulo(
            request.user, "transporte"
        ) and es_verdadero(request.query_params.get("todos"))
        if not ver_todos:
            destinos = destinos.filter(activo=True)
        return Response(
            {
                "contacto": CONTACTO,
                "destinos": DestinoInterprovincialSerializer(
                    destinos, many=True
                ).data,
            }
        )

    def post(self, request):
        serializador = DestinoInterprovincialSerializer(data=request.data)
        serializador.is_valid(raise_exception=True)
        serializador.save()
        return Response(serializador.data, status=status.HTTP_201_CREATED)


class InterprovincialDetailView(APIView):
    def get_permissions(self):
        return [EsGestorModulo("transporte")]

    def patch(self, request, pk):
        destino = get_object_or_404(DestinoInterprovincial, pk=pk)
        serializador = DestinoInterprovincialSerializer(
            destino, data=request.data, partial=True
        )
        serializador.is_valid(raise_exception=True)
        serializador.save()
        return Response(serializador.data)

    def delete(self, request, pk):
        destino = get_object_or_404(DestinoInterprovincial, pk=pk)
        destino.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)
