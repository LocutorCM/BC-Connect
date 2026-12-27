# EC AdBlock
Aplicación Android ligera para filtrar dominios publicitarios mediante una VPN DNS local.

## Mejoras
- Lista de dominios basada en StevenBlack/hosts, descargada durante la compilación e incluida en el APK.
- Lista local de respaldo si la descarga falla.
- Prioriza AdGuard DNS cifrado mediante DNS-over-TLS (`dns.adguard-dns.com`, puerto 853), usando las direcciones IPv4 oficiales de AdGuard para evitar un bucle de resolución.
- Si la red Wi-Fi bloquea DNS-over-TLS, intenta los DNS de la red física y después los servidores AdGuard IPv4 por DNS tradicional.
- Solo desactiva la VPN y restaura el DNS de Android después de tres consultas consecutivas fallidas; un único timeout no apaga la protección.
- Solo enruta el DNS IPv4 virtual; no redirige todo el tráfico de Internet.

## Límites
No existe un bloqueo universal de anuncios mediante DNS. YouTube y otras plataformas pueden servir anuncios desde los mismos dominios que el contenido, por lo que no se garantiza eliminarlos. DNS privado/DoH/DoT, IPv6 y apps con IPs directas pueden evitar el filtro. Android permite una VPN activa a la vez. La lista puede ocasionar falsos positivos; pausa EC AdBlock si una app deja de funcionar.

## Compilación
GitHub Actions ejecuta :app:assembleDebug y publica el artefacto EC-AdBlock-Android-APK.
