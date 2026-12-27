# EC AdBlock
Aplicación Android ligera para filtrar dominios publicitarios mediante una VPN DNS local.

## Mejoras de esta versión
- APK incorpora una lista de dominios basada en StevenBlack/hosts, descargada durante la compilación y empaquetada dentro de la app.
- Lista local de respaldo si la descarga de la lista principal falla.
- Usa primero los servidores DNS IPv4 de la red activa y después resolutores públicos de respaldo.
- Si no consigue resolver una consulta permitida, desactiva y cierra automáticamente la VPN para restaurar el DNS normal de Android (modo fail-open); no deja el teléfono atrapado detrás de un túnel DNS roto.
- Mantiene el enrutamiento limitado al DNS IPv4 virtual; no redirige todo el tráfico de Internet.

## Límites importantes
No existe un bloqueo universal de anuncios mediante DNS. YouTube y otras plataformas pueden servir anuncios desde los mismos dominios que el contenido, por lo que bloquearlos puede romper la reproducción y no se garantiza su eliminación. DNS privado/DoH/DoT, IPv6 y apps con IPs directas pueden evitar el filtro. Android permite una VPN activa a la vez. La lista de bloqueo puede ocasionar falsos positivos; si una app deja de funcionar, pausa EC AdBlock.

## Compilación
GitHub Actions ejecuta :app:assembleDebug y publica el artefacto EC-AdBlock-Android-APK.
