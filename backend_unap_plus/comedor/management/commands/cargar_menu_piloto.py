from django.core.management.base import BaseCommand

from comedor.models import MenuComedor

# Menú de EJEMPLO: el responsable del comedor lo reemplaza desde /admin/.
DESAYUNO = ["Avena con leche", "Pan con huevo", "Fruta de estación"]
ALMUERZO = {
    1: ["Sopa de verduras", "Arroz con pollo", "Refresco de cebada"],
    2: ["Crema de zapallo", "Tallarín saltado", "Mazamorra morada"],
    3: ["Sopa de quinua", "Estofado de res con arroz", "Chicha morada"],
    4: ["Sopa de fideos", "Ají de gallina", "Gelatina"],
    5: ["Caldo de gallina", "Pescado frito con ensalada", "Refresco de maracuyá"],
}


class Command(BaseCommand):
    help = "Carga un menú de ejemplo de lunes a viernes (no pisa los ya existentes)."

    def handle(self, *args, **opciones):
        creados = 0
        for dia in range(1, 6):
            for comida, platos in (("desayuno", DESAYUNO), ("almuerzo", ALMUERZO[dia])):
                _, nuevo = MenuComedor.objects.get_or_create(
                    dia=dia, comida=comida, defaults={"platos": "\n".join(platos)}
                )
                creados += int(nuevo)
        self.stdout.write(self.style.SUCCESS(f"Menús creados: {creados}"))
