# EC ACTION — FPS Survival para Android

EC ACTION es un prototipo FPS 3D para Android construido con Godot 4.3 y el renderizador Compatibility.

## Dirección visual integrada
- Calle urbana de combate con edificios de varios pisos, fachadas, ventanas, asfalto y marcas viales.
- Escombros, bloques de concreto, barricadas militares, cajas y vehículos destruidos.
- Cielo atmosférico, niebla, iluminación cálida/fría y sombras dinámicas.
- Rifle 3D visible en primera persona con retroceso visual básico.
- Enemigos humanoides 3D con extremidades y animación procedural de movimiento.
- HUD táctil en español, oleadas, salud, munición y puntuación.

Los modelos y el escenario de esta fase se generan proceduralmente en Godot. La dirección visual se acerca al concepto cinematográfico aprobado, pero todavía no equivale a modelos AAA, texturas PBR de alta resolución, captura de movimiento ni calidad de Call of Duty Mobile. Se prioriza mantener el renderizador Compatibility para Android.

## Jugabilidad actual
- Modo supervivencia offline con oleadas progresivas.
- Joystick táctil, giro de cámara, disparo mantenido, salto y recarga.
- Teclado y ratón para pruebas de escritorio.
- Primera base cooperativa LAN ENet de hasta cuatro jugadores: presencia y movimiento solamente.

## Pendiente
- Sincronización completa de combate, enemigos, oleadas, daño y puntuación en multijugador.
- Servidor/relay para partidas por Internet público.
- Modelos de personajes, armas y escenarios de calidad AAA, texturas PBR y efectos avanzados.
- Optimización y pruebas en dispositivos Android reales.
- El APK solo se considera disponible cuando GitHub Actions termine la exportación correctamente.

## Abrir
1. Instala Godot 4.3 o posterior.
2. Abre `EC_ACTION/project.godot`.
3. Ejecuta `Main.tscn`.
4. Para LAN, conecta los dispositivos a la misma Wi-Fi; el puerto UDP es 2456.
