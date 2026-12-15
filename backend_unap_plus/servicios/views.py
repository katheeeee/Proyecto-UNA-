from rest_framework import generics
from rest_framework.permissions import AllowAny

from config.utilidades import es_verdadero
from cuentas.permisos import EsGestorModulo, es_gestor_modulo

from .models import Servicio
from .serializers import ServicioSerializer


class ServicioListView(generics.ListCreateAPIView):
    """GET (público): servicios activos. POST (administrador): crea un servicio.

    El administrador puede ver también los inactivos con ?todos=1.
    """

    serializer_class = ServicioSerializer

    def get_permissions(self):
        if self.request.method == "POST":
            return [EsGestorModulo("servicios")]
        return [AllowAny()]

    def get_queryset(self):
        servicios = Servicio.objects.all()
        ver_todos = es_gestor_modulo(self.request.user, "servicios") and es_verdadero(
            self.request.query_params.get("todos")
        )
        if not ver_todos:
            servicios = servicios.filter(estado=True)

        categoria = self.request.query_params.get("categoria")
        if categoria:
            servicios = servicios.filter(categoria=categoria)
        return servicios


class ServicioDetailView(generics.RetrieveUpdateAPIView):
    serializer_class = ServicioSerializer

    def get_queryset(self):
        # Mantenimiento correctivo: un servicio inactivo ya no se entrega a
        # cualquier persona. Solo el administrador puede verlo (y reactivarlo).
        if es_gestor_modulo(self.request.user, "servicios"):
            return Servicio.objects.all()

        return Servicio.objects.filter(estado=True)

    def get_permissions(self):
        if self.request.method in ['PUT', 'PATCH']:
            return [EsGestorModulo("servicios")]

        return [AllowAny()]
