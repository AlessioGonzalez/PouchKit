# PouchKit

Utilidad para macOS que permite salir de una aplicación con el botón rojo de cualquiera de sus ventanas. Si estás escribiendo en dos documentos y solo quieres cerrar uno, mantén pulsada **Mayús** mientras haces clic. Desde **PK** en la barra de menús puedes pausar PouchKit o salir de la utilidad.

![Esquema de dos ventanas y las dos formas de cerrarlas](docs/figuras/clic.svg)

**[Leer el informe completo](docs/informe.md)** · [Versión web para abrir en local](docs/index.html) · [Instalación detallada](docs/instalacion.md) · [Datos del ensayo](docs/datos/)

> **Beta 0.2.0** · Mac con Apple Silicon · macOS 13 o posterior. El clic normal afecta a **todas las ventanas de la aplicación**. La app puede pedir guardar, cancelar o rechazar la salida. PouchKit nunca fuerza el cierre.

## Qué hay aquí

| Ruta | Contenido |
|---|---|
| [docs/](docs/) | Informe en Markdown y HTML, figura, datos y guía de instalación |
| [Sources/](Sources/) | Integración con macOS y lógica del clic en Swift |
| [Tests/](Tests/) | Pruebas puntuales y enumeración de secuencias de eventos |
| [scripts/](scripts/) | Control experimental y generación de la versión web |
| [build.sh](build.sh) | Compilación, pruebas, firma local y creación del ZIP |
| [Flujo de GitHub Actions](.github/workflows/build.yml) | Compila y empaqueta en macOS con cada cambio |

## Empezar en 3 pasos

1. **Consigue la app.** Si tienes el ZIP de la app (`PouchKit-0.2.0-Mac.zip` de la página de descarga o `PouchKit-Mac.zip` del artefacto de GitHub Actions), descomprímelo. Si descargaste el código con **Code → Download ZIP**, descomprímelo, abre Terminal, escribe `cd ` con un espacio, arrastra la carpeta que contiene `build.sh` y pulsa Intro. Ejecuta `bash build.sh`. Encontrarás la app en `build/PouchKit.app`. [Requisitos y solución de errores](docs/instalacion.md).
2. **Instálala.** Mueve `PouchKit.app` a Aplicaciones y ábrela desde allí. Busca **PK** arriba, junto al reloj. Esta beta tiene firma local y carece de notarización de Apple.
3. **Dale permiso.** Ve a **Ajustes del Sistema → Privacidad y seguridad → Accesibilidad**, añade PouchKit con **+** si hace falta y activa el interruptor. PouchKit se conecta sola en unos segundos; también puedes pulsar **PK ! → Reintentar**. Si persiste el aviso, sal de PouchKit y ábrela de nuevo.

Prueba primero con dos ventanas vacías de TextEdit y sin otros documentos abiertos. Con Mayús + clic debería quedar una. Abre otra y pulsa el rojo sin Mayús. Comprueba en Monitor de Actividad si TextEdit ha salido. Finder está excluido.

## Estado

| Parte | Resultado |
|---|---|
| Compilación arm64 y verificación de firma local | Comprobadas en macOS 27.0 |
| Filtros y gestos | 40 comprobaciones superadas |
| Secuencias simuladas de uno a cinco eventos | 132.858 evaluadas, sin discrepancias |
| Control con un fallo introducido a propósito | 1.844 falsos positivos detectados |
| Accesibilidad, clic físico y salida del proceso | Pendientes de validación en sesión gráfica |
| Distribución | Sin firma Developer ID ni notarización |

El [apartado 4 del informe](docs/informe.md#4-resultados) separa las simulaciones de las pruebas con aplicaciones reales. La figura es un esquema del comportamiento previsto.

## Privacidad

PouchKit observa los eventos del botón izquierdo y consulta el elemento bajo el puntero. No guarda un historial de clics ni envía datos a servidores. Concede Accesibilidad solo a una copia en la que confíes. Los controles personalizados pueden quedar fuera de la detección.

## Licencia

Código y documentación bajo licencia [MIT](LICENSE). Proyecto independiente de Apple.

---

## English summary

PouchKit is a Swift menu bar utility for Apple Silicon Macs. Clicking a standard red close button requests a normal quit for the entire app. Hold Shift to keep the default window action. Run `bash build.sh`, move `build/PouchKit.app` to Applications, enable Accessibility under Privacy & Security and select **PK ! → Reintentar**. This beta is ad hoc signed. The [report](docs/informe.md) includes reproducible, bounded tests of the click logic. Real desktop interaction remains unverified.
