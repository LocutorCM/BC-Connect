# BC Connect

Aplicación Android para comunicación entre usuarios mediante Internet, sin saldo telefónico ni proveedor comercial de llamadas/SMS.

## Incluido en esta primera entrega

- Proyecto Android nativo con Kotlin y Jetpack Compose.
- Pantalla de marcador con teclado numérico.
- Secciones de Mensajes, Contactos y Actividad.
- Interfaz oscura con identidad visual azul y cian.
- Workflow de GitHub Actions para compilar y publicar el APK debug como artefacto.

## Estado funcional

Esta entrega es la base de la aplicación y su interfaz. **Todavía no realiza llamadas ni envía mensajes reales.** El marcador no inicia llamadas telefónicas.

Para activar la comunicación entre usuarios se deben integrar:
- Registro, inicio de sesión y directorio de usuarios.
- Mensajería en tiempo real y almacenamiento.
- Señalización y negociación de llamadas WebRTC.
- Notificaciones de llamadas y mensajes.
- Servicio de conexión para redes que no permitan P2P directo.

Se priorizarán componentes autoalojables y niveles gratuitos. Los servicios relay TURN administrados pueden tener límites o costes; no se activará ningún servicio de pago sin autorización.

**No se incluyen llamadas a números convencionales ni SMS de operadores**, ya que requieren acuerdos/proveedores de telefonía.

## Compilar

El workflow de GitHub Actions genera `app/build/outputs/apk/debug/app-debug.apk` y lo publica como artefacto `BC-Connect-debug`.
