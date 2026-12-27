# EC AdBlock + EC WiFi Optimizer

Aplicación Android ligera para filtrar dominios publicitarios mediante una VPN DNS local y diagnosticar el rendimiento de Wi-Fi.

## Protección DNS
- Lista de bloqueo basada en StevenBlack/hosts, incluida durante la compilación.
- Prioriza AdGuard DNS público con DNS-over-TLS: `dns.adguard-dns.com` (el hostname oficial actual del servicio estándar que bloquea anuncios y rastreadores).
- Si la red bloquea DNS-over-TLS, intenta DNS de la red física y después servidores AdGuard IPv4 por DNS tradicional.
- Solo enruta las consultas DNS IPv4 al filtro local; el resto del tráfico sigue por la red física Wi-Fi o móvil.
- Desactiva el filtro en modo fail-open tras fallos DNS repetidos para evitar dejar al usuario sin resolución.

## EC WiFi Optimizer
- Muestra tipo de red, banda/frecuencia, velocidad de enlace Wi-Fi e intensidad de señal cuando Android permite leer esos datos.
- Incluye acceso directo a los ajustes Wi-Fi.
- Prueba opcional de descarga de 5 MB contra Cloudflare, enlazada explícitamente a la red Wi-Fi activa. No ejecuta la prueba sobre datos móviles.
- Informa la velocidad real aproximada en MB/s y Mbps. No altera canales del router ni puede superar límites físicos de señal, plan o servidor.

## Límites
No existe un bloqueo universal de anuncios mediante DNS. YouTube y otras plataformas pueden servir anuncios desde dominios compartidos con el contenido. DNS privado/DoH/DoT, IPv6 y apps con IPs directas pueden evitar el filtro. Android permite una VPN activa a la vez. Una prueba de velocidad depende también del servidor remoto y no garantiza acelerar otras descargas.

## Compilación
GitHub Actions ejecuta `:app:assembleDebug` y publica el artefacto `EC-AdBlock-Android-APK`.
