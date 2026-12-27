# EC AdBlock
Aplicación Android ligera para filtrar dominios publicitarios mediante una VPN local DNS.

## Características
- Servicio de primer plano: continúa con la app cerrada y pantalla apagada.
- Solo enruta consultas DNS a una dirección virtual; no redirige todo Internet.
- El tráfico normal de Wi-Fi y datos móviles permanece en su conexión habitual.
- Lista inicial de dominios publicitarios, contadores y botón de pausa.
- Resolutores de respaldo Cloudflare, Google y Quad9.
- Reintento al reiniciar Android si el usuario dejó activada la protección.

## Límites
No elimina todos los anuncios. YouTube puede servir publicidad desde infraestructura compartida con el video. DNS privado/DoH y algunas apps pueden evitar el filtro. Android permite una sola VPN activa a la vez. Esta versión necesita pruebas reales en el teléfono; el objetivo es filtrar DNS sin interrumpir la conectividad.

## Compilación
GitHub Actions ejecuta :app:assembleDebug y publica el artefacto EC-AdBlock-Android-APK.
