# Vídeo explicativo

`PouchKit-video.mp4` (1920 × 1080, 30 fps, H.264 + AAC estéreo a 48 kHz, unos 52 s) se genera con `bash video/generar.sh` en un Mac con las herramientas de Xcode. El resultado queda en `build/video/`. Para publicarlo, copia el MP4 junto a `PouchKit-0.2.0-Mac.zip` y ejecuta `python3 scripts/publicar.py`, que añade el reproductor y la transcripción a la página.

## Origen de cada recurso

| Recurso | Origen |
|---|---|
| Imagen y animación | Dibujadas por código en `pouchvideo.swift` con Core Graphics. Sin imágenes externas. |
| Tipografía | Fuente del sistema de macOS (San Francisco), rasterizada en los fotogramas. No se distribuye la fuente. |
| Música | Sintetizada por código en `pouchvideo.swift`: pad, arpegio, bajo y pulso en do mayor a 96 BPM. Sin muestras. |
| Efectos | Clic, barrido, pop, campanilla y tecla, sintetizados por código a partir de ondas y ruido. Sin muestras. |
| Póster | `poster.jpg`, fotograma del propio vídeo generado por el mismo programa. |

El vídeo no lleva narración: lo explican los textos en pantalla. La música y los efectos son originales de este proyecto y se distribuyen con la licencia MIT del repositorio.
