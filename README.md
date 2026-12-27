# FLOW Mix · Android nativo

Aplicación Android para controlar la mezcladora Behringer FLOW 8 directamente mediante Bluetooth Low Energy (BLE), sin Chrome ni Web Bluetooth.

## Qué incluye
- Interfaz FLOW Mix original con Mixer, Stage View, Effects, Snapshots y Menu.
- Escaneo y conexión GATT BLE nativa de Android al servicio FLOW 8.
- Handshake de sesión FLOW 8 y transporte de paquetes BLE.
- Envío de controles mediante el motor de protocolo y calibración compartido con la versión web.
- Recepción de notificaciones BLE cuando el firmware expone la característica y descriptor correspondientes.
- Permisos Bluetooth de Android 12+ y compatibilidad desde Android 8 (API 26).

## Instalar APK de prueba
1. En la pestaña Actions, abre el flujo FLOW Mix Android APK.
2. Descarga el artefacto FLOW-Mix-Android-APK de una ejecución exitosa.
3. Instala el APK en Android.
4. En la FLOW 8, abre MENU > PAIRING > PAIR APP.
5. En FLOW Mix, pulsa Conectar FLOW 8 y concede los permisos Bluetooth.

## Importante
La conexión GATT nativa y el protocolo están implementados, pero la sincronización real debe probarse con una FLOW 8 física. Si el firmware no permite notificaciones BLE en esa característica, la aplicación podrá enviar comandos pero no reflejar todos los cambios realizados desde los controles físicos. Los parámetros no mapeados por el protocolo no se presentan como controles remotos funcionales.

La rama flow8-android original permanece sin cambios; esta implementación vive en flow8-android-native.