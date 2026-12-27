# Exportación Android

## Requisitos
- Godot 4.3 o posterior.
- Plantillas de exportación correspondientes a la versión de Godot.
- Android SDK y herramientas de compilación instaladas.
- JDK 17 (según la versión de Godot y Android Gradle Plugin).

## Configuración
1. En Godot, configura las rutas del Android SDK y JDK en Editor Settings.
2. Instala las export templates de la misma versión de Godot.
3. En Project > Export, crea un preset Android.
4. Usa el identificador com.locutorcm.ecaction.
5. Habilita ARM64; ARMv7 puede habilitarse como arquitectura adicional si se desea.
6. Exporta primero un APK de depuración y pruébalo en un teléfono real en orientación horizontal.

## Pruebas necesarias
Verifica multitáctil (mover, apuntar y disparar al mismo tiempo), tamaño de botones, consumo de memoria, temperatura, estabilidad, audio y rendimiento sostenido. Prueba también dos dispositivos en la misma Wi-Fi para la fase LAN.

No se adjunta un APK en este repositorio todavía. La compilación y las pruebas Android deben pasar antes de considerar el juego listo para instalar.
