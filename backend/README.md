# BC Connect backend (sin Firebase)

Servidor propio Node.js + WebSocket. No requiere Firebase, cuentas de correo ni proveedor de SMS. Los números son identificadores declarados por el usuario, **no están verificados**.

## Ejecutar localmente
```sh
cd backend
npm install
npm test
npm start
```
Health check: `GET /health`. Puerto predeterminado: 8787. Mantén `BC_DATA_DIR` en un volumen persistente.

## API
- `POST /v1/register` { phone: "+52...", deviceId: "UUID" } — registro sin verificación, token aleatorio por instalación.
- `GET /v1/me`, `GET /v1/contacts`
- `POST /v1/contacts` { phone }
- `GET /v1/messages?with=+52...`, `POST /v1/messages` {to,type,text,mediaId}
- `POST /v1/media` con Content-Type de imagen/video/audio admitido; máximo 25 MiB.
- `GET /v1/media/:id`
- WebSocket `/v1/socket?token=...` para eventos de mensaje y señalización WebRTC (call-offer, call-answer, ice-candidate, call-end, call-reject).

## Límites y advertencias
- Sin verificación SMS, cualquiera puede registrar un número ajeno antes que su propietario. La primera instalación que lo reclame queda vinculada al UUID de dispositivo; no hay recuperación segura si se pierde el dispositivo.
- El servidor debe exponerse mediante HTTPS/WSS en Internet. No publiques HTTP sin TLS.
- La persistencia usa JSON y disco local: adecuada para prototipo/pruebas pequeñas, no para producción multi-instancia. Los archivos multimedia consumen almacenamiento y ancho de banda.
- El servidor retransmite señalización, no audio. El audio requiere WebRTC en Android y STUN/TURN; sin TURN algunas redes móviles/CGNAT impedirán conectar. No se configura ningún servicio de pago.
- Este servidor no incluye push de Android; para llamadas entrantes en segundo plano el cliente debe permanecer conectado con servicio foreground. Android puede detener procesos y limitar conexiones. Sin FCM no se garantiza recibir llamadas cuando el sistema cierre la app.
- La ruta PSTN (llamar a teléfonos que no usan BC Connect) no existe; solo llamadas app-a-app.
