# EC AdBlock
Aplicación Android ligera para filtrar dominios publicitarios mediante una VPN DNS local.

## Mejoras
- Lista de dominios basada en StevenBlack/hosts, descargada durante la compilación e incluida en el APK.
- Lista local de respaldo si la descarga falla.
- Usa primero los DNS IPv4 de la red activa y después resolutores públicos.
- Si ningún DNS responde, cierra automáticamente la VPN local y restaura la resolución DNS normal de Android (modo fail-open).
- Solo enruta el DNS IPv4 virtual; no redirige todo el tráfico de Internet.

## Límites
No existe un bloqueo universal de anuncios mediante DNS. YouTube y otras plataformas pueden servir anuncios desde los mismos dominios que el contenido, por lo que no se garantiza eliminarlos. DNS privado/DoH/DoT, IPv6 y apps con IPs directas pueden evitar el filtro. Android permite una VPN activa a la vez. La lista puede ocasionar falsos positivos; pausa EC AdBlock si una app deja de funcionar.

## Compilación
GitHub Actions ejecuta :app:assembleDebug y publica el artefacto EC-AdBlock-Android-APK.
