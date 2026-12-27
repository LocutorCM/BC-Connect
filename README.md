# EC Movies para Android

Aplicación Android gratuita para descubrir, reproducir y descargar películas que estén disponibles con licencias abiertas o de dominio público en Internet Archive.

## Incluye
- Catálogo y búsqueda mediante Internet Archive Advanced Search.
- Comprobación del campo de licencia antes de habilitar reproducción/descarga.
- Reproductor integrado y descargas mediante Android Download Manager.
- Sin cuentas, Firebase, claves API ni suscripciones.

## Límites
EC Movies no aloja películas; consulta archivos de terceros. Un registro puede tener licencia ausente, incorrecta o disputada. La comprobación automática no sustituye una revisión legal. No todos los títulos tienen MP4 ni están disponibles en todas las regiones. No se incluyen copias no autorizadas de películas comerciales.

## Compilar
Ejecuta gradle assembleDebug. La APK queda en app/build/outputs/apk/debug/app-debug.apk.

GitHub Actions compila la APK en cada actualización de esta rama y publica el artefacto de compilación.

Fuente: https://archive.org/developers/

Builds are published as GitHub Actions artifacts from the `ec-movies-android` branch.
