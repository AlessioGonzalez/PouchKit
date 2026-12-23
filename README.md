# PouchKit 2.0 · Candidata de prueba

<img src="Resources/Kibi.svg" width="72" alt="Kibi">

El botón rojo puede solicitar la salida de una app completa o conservar el cierre habitual de macOS. Kibi, en la barra de menús, permite pausar, excluir la app actual y editar sus reglas. **La regla inicial solicita salir de toda la aplicación.** Pulsa Mayús antes del clic para cerrar solo la ventana. PouchKit nunca fuerza el cierre.

[Web del proyecto](https://alessiogonzalez.github.io/PouchKit/) · [Compilar](#compilar) · [Instalación](docs/instalacion.md) · [Pruebas y compatibilidad](docs/validacion.md)

Para descargar la app compilada, abre **Actions → PouchKit** en el repositorio. Selecciona una ejecución correcta y descarga el artefacto **PouchKit-Mac**. Descomprime el artefacto y después el ZIP de la app.

## Primer uso

1. Mueve `PouchKit.app` a Aplicaciones. Si compilaste el proyecto, la encontrarás en `build/`. Cierra la utilidad anterior antes de actualizar. Esta compilación tiene firma local y carece de notarización. Si macOS impide abrirla, mantén activadas sus protecciones y compila el código localmente.
2. Abre PouchKit. Revisa la regla general antes de conceder Accesibilidad. Para usarlo solo en algunas aplicaciones elige «Mantener el cierre habitual» y configura excepciones.
3. En Ajustes del Sistema → Privacidad y seguridad → Accesibilidad, autoriza únicamente la copia de confianza. Prueba con documentos vacíos. Finder, Dock, SystemUIServer, loginwindow y PouchKit están protegidos.

## Qué incluye

- Pausa persistente, cancelación de gestos al cambiar reglas, recuperación tras reposo y bloqueo de instancias simultáneas de la nueva versión.
- Reglas por identificador de aplicación, búsqueda, excepciones y simulador local. Mayús, Control, Comando y Opción al pulsar conservan el comportamiento nativo.
- «Última ventana» experimental para TextEdit. Solo se habilita tras comprobar 2 → 1 → 2 ventanas en la misma sesión. Consulta los límites antes de activarlo.
- Inicio de sesión opcional, importación y exportación JSON y copia anterior a la importación. Los ajustes importados se aplican en pausa.
- Diagnóstico local y voluntario de tiempos en memoria. Sin historial de posiciones, títulos, contenido de documentos ni servicios de red en la app.

## Compilar

Necesitas un Mac con Apple Silicon, Swift 6 y las herramientas de Xcode. El destino mínimo declarado es macOS 13. Desde la raíz del proyecto ejecuta lo siguiente.

```bash
bash build.sh
(cd build && shasum -a 256 -c SHA256SUMS)
```

El script ejecuta las pruebas, crea `build/PouchKit.app` y verifica la firma local tras extraer el ZIP. GitHub Actions utiliza el mismo proceso. Los archivos CSV de referencia se generan a partir de secuencias simuladas. La plantilla manual se proporciona vacía.

Esta edición usa el identificador `org.pouchkit.PouchKit`. Al cambiar de edición, sal de la copia anterior antes de abrir la nueva y comprueba los permisos.

Código Swift con AppKit y SwiftUI. [Licencia MIT](LICENSE).
