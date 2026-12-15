from rest_framework import generics, status
from rest_framework.exceptions import PermissionDenied
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from config.utilidades import es_verdadero
from cuentas.permisos import EsGestorModulo, es_gestor_modulo

from .models import MenuComedor, ObjetoExtraviado
from .serializers import MenuSerializer, ObjetoExtraviadoSerializer

HORARIOS = {
    "desayuno": {"inicio": "06:30", "fin": "09:00"},
    "almuerzo": {"inicio": "11:30", "fin": "14:00"},
}


class MenuView(APIView):
    """GET (público): horarios y menú de la semana. POST (admin): crea o reemplaza un menú."""

    def get_permissions(self):
        return [EsGestorModulo("comedor")] if self.request.method == "POST" else [AllowAny()]

    def get(self, request):
        menus = MenuComedor.objects.all()
        return Response(
            {"horarios": HORARIOS, "menus": MenuSerializer(menus, many=True).data}
        )

    def post(self, request):
        serializer = MenuSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        datos = serializer.validated_data
        menu, creado = MenuComedor.objects.update_or_create(
            dia=datos["dia"], comida=datos["comida"], defaults={"platos": datos["platos"]}
        )
        return Response(
            MenuSerializer(menu).data,
            status=status.HTTP_201_CREATED if creado else status.HTTP_200_OK,
        )


class ExtraviadoListCreateView(generics.ListCreateAPIView):
    """GET: objetos reportados (?resueltos=1 también los resueltos). POST: reportar uno."""

    serializer_class = ObjetoExtraviadoSerializer

    def get_queryset(self):
        objetos = ObjetoExtraviado.objects.select_related("usuario__perfil")
        if not es_verdadero(self.request.query_params.get("resueltos")):
            objetos = objetos.filter(resuelto=False)
        tipo = self.request.query_params.get("tipo")
        if tipo:
            objetos = objetos.filter(tipo=tipo)
        return objetos

    def perform_create(self, serializer):
        serializer.save(usuario=self.request.user)


class ExtraviadoDetalleView(generics.RetrieveUpdateDestroyAPIView):
    """Solo quien lo reportó (o un administrador) puede editarlo, resolverlo o borrarlo."""

    serializer_class = ObjetoExtraviadoSerializer
    queryset = ObjetoExtraviado.objects.select_related("usuario__perfil")

    def _revisar_dueno(self, objeto):
        if objeto.usuario_id != self.request.user.id and not es_gestor_modulo(
            self.request.user, "comedor"
        ):
            raise PermissionDenied("Solo quien lo reportó puede modificarlo.")

    def perform_update(self, serializer):
        self._revisar_dueno(serializer.instance)
        serializer.save()

    def perform_destroy(self, instancia):
        self._revisar_dueno(instancia)
        instancia.delete()
