"""Envío de notificaciones push con Firebase Cloud Messaging (FCM).

`firebase-admin` solo se importa cuando se usa de verdad, de modo que el resto
del backend funciona sin instalarlo.
"""


class NotificadorFCM:
    def __init__(self, ruta_credenciales):
        import firebase_admin
        from firebase_admin import credentials

        if not firebase_admin._apps:
            firebase_admin.initialize_app(credentials.Certificate(ruta_credenciales))

    def enviar(self, tokens, titulo, cuerpo, datos=None):
        """Devuelve {"entregados": n, "invalidos": [tokens que ya no sirven]}."""
        from firebase_admin import messaging

        mensaje = messaging.MulticastMessage(
            tokens=list(tokens),
            notification=messaging.Notification(title=titulo, body=cuerpo),
            data=datos or {},
        )
        respuesta = messaging.send_each_for_multicast(mensaje)

        entregados = 0
        invalidos = []
        for token, resultado in zip(tokens, respuesta.responses):
            if resultado.success:
                entregados += 1
            elif isinstance(
                resultado.exception,
                (messaging.UnregisteredError, messaging.SenderIdMismatchError),
            ):
                invalidos.append(token)
        return {"entregados": entregados, "invalidos": invalidos}


class NotificadorConsola:
    """Simula el envío escribiendo en pantalla (pruebas y desarrollo)."""

    def enviar(self, tokens, titulo, cuerpo, datos=None):
        for token in tokens:
            print(f"[simulado] -> {token[:12]}... | {titulo}: {cuerpo}")
        return {"entregados": len(tokens), "invalidos": []}
