# BC Connect

Cliente Android nativo Kotlin/Compose y backend propio Node.js + WebSocket. No usa Firebase, correo, contraseña ni proveedor SMS.

## Estado de esta entrega
- Backend propio con registro por número declarado + UUID de instalación (sin verificación), contactos, mensajes, carga/descarga de imágenes/videos/audios y WebSocket de señalización.
- Cliente Android de red con registro, contactos, texto, multimedia y socket de señalización.
- WebRTC SDK ya incluido en Android, pero el ciclo de llamada/audio todavía necesita integración y pruebas.
- No hay proveedor PSTN: BC Connect solo pretende conectar usuarios de la misma app.
- La interfaz principal aún debe conectarse a estos métodos; este commit incorpora la base de red y servidor, no una aplicación completa lista para comunicación real.

## Ejecutar backend
```sh
cd backend
npm install
npm test
npm start
```
Por defecto escucha en el puerto 8787. Mantén `BC_DATA_DIR` en almacenamiento persistente. Para Internet necesita un servidor accesible con HTTPS/WSS y almacenamiento persistente. El repositorio no incluye hosting gratuito automático.

## Seguridad y limitaciones
- El número no se verifica: cualquiera puede reclamar un número antes que su dueño. El registro queda ligado al UUID de esa instalación; al perder el dispositivo no existe recuperación segura.
- El token de dispositivo se guarda en preferencias privadas de Android; no debe compartirse.
- No hay cifrado de extremo a extremo implementado todavía.
- El servidor de ejemplo usa JSON en disco y no es apto para grandes volúmenes ni múltiples instancias.
- Multimedia máximo 25 MiB por archivo; el servidor requiere disco y ancho de banda.
- Las llamadas requieren WebRTC peer connection, STUN y posiblemente TURN. No se activa ningún servicio de pago. Sin TURN, algunas redes no conectarán.
- No hay push remoto (FCM eliminado deliberadamente): las llamadas entrantes no se garantizan si Android suspende o cierra la app. Se necesita un servicio foreground persistente mientras el usuario mantiene BC Connect conectado.
- Sin conexión a Internet no se pueden comunicar teléfonos distantes usando solo este servidor.
- No se realizan llamadas a números convencionales ni se generan cargos telefónicos.

## Android
La clase `BcConnectClient` expone las operaciones de registro, contactos, mensajes, subida multimedia y WebSocket. El siguiente paso es conectar la UI y el flujo WebRTC al endpoint HTTPS del servidor desplegado.
