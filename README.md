# BC Connect

Aplicación Android nativa para comunicación entre usuarios mediante Internet. El objetivo es que las llamadas y mensajes entre cuentas BC Connect sean gratuitos y que ninguna llamada a la red telefónica genere cargos sin autorización.

## Preparación incorporada

- Proyecto Android Kotlin + Jetpack Compose.
- Interfaz de marcador y secciones de Mensajes, Contactos y Actividad.
- Dependencia WebRTC Android incorporada para preparar audio en tiempo real.
- Permiso de micrófono declarado; Android solicitará autorización antes de usarlo.
- Política de enrutamiento que separa llamadas entre usuarios de llamadas a números convencionales.
- Workflow de GitHub Actions para compilar el APK.

## Estado real: todavía no es una app de llamadas operativa

La dependencia WebRTC por sí sola no conecta dos usuarios. Para habilitar llamadas reales todavía hacen falta:
1. Backend de autenticación y directorio de usuarios.
2. Canal de señalización para intercambiar ofertas/respuestas SDP y candidatos ICE.
3. Servicio de notificaciones de llamadas entrantes.
4. Pruebas de conectividad y, cuando sea necesario, un servidor TURN.
5. Integración de la interfaz con el ciclo de vida de la llamada y permisos de micrófono.

La mensajería real también requiere backend, almacenamiento, sincronización y notificaciones.

## Llamadas a números convencionales (PSTN)

La aplicación queda preparada para distinguir números telefónicos de usuarios BC Connect, pero **no se habilita ningún proveedor PSTN**. No hay una ruta gratuita universal verificada para llamar a cualquier número de México. Las ofertas gratuitas de terceros pueden estar limitadas, no ofrecer API/SIP o cambiar sus condiciones.

Regla de seguridad: BC Connect no debe enviar llamadas PSTN a proveedores de pago ni iniciar cargos automáticamente. Solo se habilitará una ruta si se comprueba que es gratuita, compatible con integración y se conocen sus límites. Cualquier ruta de pago requerirá autorización explícita del usuario.

## Llamadas entre usuarios

La meta es WebRTC de usuario a usuario, con STUN y un relay TURN solo cuando sea necesario. TURN alojado por terceros puede tener costos; se priorizará infraestructura propia o gratuita y no se activarán servicios facturables sin consentimiento.

## Compilar

GitHub Actions ejecuta `assembleDebug`, publica el APK como artefacto y crea un prerelease en GitHub Releases.
