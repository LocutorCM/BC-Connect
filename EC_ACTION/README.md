# EC ACTION — FPS Survival para Android

Proyecto independiente creado con Godot 4.3 y renderizador Compatibility para ampliar la compatibilidad con dispositivos Android.

## Incluido
- Modo supervivencia sin conexión con oleadas progresivas, puntuación, salud, munición y recarga.
- Controles táctiles: joystick, giro de cámara por arrastre, disparo mantenido, salto y recarga.
- Controles de teclado para pruebas en escritorio.
- Escenario 3D procedural con iluminación, niebla, cielo y coberturas.
- Primera base cooperativa LAN con ENet: anfitrión, unión por IP local y avatares con movimiento sincronizado (hasta 4 jugadores).
- Preset Android ARMv7/ARM64 y workflow de GitHub Actions para validar e intentar exportar un APK de depuración.

## Limitaciones actuales
La conexión LAN es una primera fase de red: sincroniza la presencia y el movimiento de los jugadores, pero todavía no sincroniza las oleadas, enemigos, daño, disparos ni puntuación entre clientes. No es todavía un modo cooperativo completo. El multijugador por Internet requiere servidor público o una solución de relay/NAT traversal y queda pendiente. Los modelos y materiales actuales son provisionales; no son gráficos realistas AAA. El APK solo se considera disponible cuando GitHub Actions complete el workflow correctamente.

## Abrir y probar
1. Instala Godot 4.3 o posterior.
2. Abre EC_ACTION/project.godot.
3. Ejecuta Main.tscn.
4. Para LAN, conecta ambos dispositivos a la misma red Wi-Fi. Un jugador crea la partida y el otro introduce la IP local del anfitrión. El puerto UDP es 2456.

Consulta EXPORT_ANDROID.md para preparar el APK localmente.
