from rest_framework.authentication import TokenAuthentication


class BearerTokenAuthentication(TokenAuthentication):
    """Igual que TokenAuthentication, pero con la cabecera `Bearer <token>`.

    La app Flutter envía `Authorization: Bearer <token>`; Postman puede seguir
    usando `Authorization: Token <token>` (se acepta en la siguiente clase).
    """

    keyword = "Bearer"
