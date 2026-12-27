# EC CINEMATIC STUDIO

Proyecto de producción cinematográfica automatizada para **EC ACTION: THE LAST FRONTIER**.

## Estado inicial
Esta rama añade el estudio sin borrar ni modificar los archivos del juego. El guion completo está en `CINEMATIC/SCREENPLAY.md`. El generador Blender crea una secuencia 3D procedural de prueba con planos, escenarios, iluminación, títulos y cámara; FFmpeg ensambla el resultado en MP4.

## Requisitos locales
- Blender 4.5 LTS o compatible.
- FFmpeg.
- Python 3 (incluido en Blender para el generador).

En macOS Monterey Intel, abre Terminal en la carpeta del repositorio y ejecuta:

```bash
blender -b --python CINEMATIC/tools/build_film.py
ffmpeg -y -framerate 24 -i CINEMATIC/output/frames/shot_%04d.png -c:v libx264 -pix_fmt yuv420p -crf 20 CINEMATIC/output/EC_ACTION_preview.mp4
```

## GitHub Actions
En Actions ejecuta **EC Cinematic Render**. El modo inicial es una prueba corta de baja resolución para validar el flujo. El render completo puede tardar bastante y está sujeto a los límites de GitHub Actions; no se promete render ilimitado ni calidad de largometraje con recursos gratuitos.

## Próximas fases
1. Sustituir los bloques geométricos por personajes y escenarios con licencia compatible.
2. Añadir rigging, animaciones, actuación facial y sincronización labial.
3. Grabar o generar voces con herramientas gratuitas locales y añadir subtítulos.
4. Expandir el montaje escena por escena hasta cubrir el guion completo.

## Licencias
Solo incorporar assets propios o con licencia que permita su uso y redistribución. No se incluyen modelos comerciales de Call of Duty ni material protegido de terceros.
