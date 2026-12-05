from django.test import TestCase

from usuarios.models import Usuario
from usuarios.serializers import RegistroSerializer


class ValidarCorreoTests(TestCase):
    def test_rama_no_existe_normaliza(self):
        serializador = RegistroSerializer(data={
            'nombre_completo': 'Nuevo Estudiante',
            'correo': '  Nuevo@EST.UNAP.EDU.PE ',
            'escuela_profesional': 'Ingeniería de Sistemas',
            'password': '12345678',
        })
        self.assertTrue(serializador.is_valid(), serializador.errors)
        self.assertEqual(
            serializador.validated_data['email'],
            'nuevo@est.unap.edu.pe',
        )

    def test_rama_existe_rechaza(self):
        Usuario.objects.create_user(
            username='existe@est.unap.edu.pe',
            email='existe@est.unap.edu.pe',
            password='12345678',
            nombre_completo='Estudiante Existente',
            escuela_profesional='Ingeniería de Sistemas',
        )
        serializador = RegistroSerializer(data={
            'nombre_completo': 'Otro Estudiante',
            'correo': 'EXISTE@EST.UNAP.EDU.PE',
            'escuela_profesional': 'Ingeniería de Sistemas',
            'password': '12345678',
        })
        self.assertFalse(serializador.is_valid())
        self.assertIn('correo', serializador.errors)
        self.assertIn(
            'El correo ya está registrado.',
            serializador.errors['correo'],
        )
