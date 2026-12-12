# Instalar PouchKit en tu Mac

[Inicio](../README.md) · [Informe](informe.md)

En ** → Acerca de este Mac** comprueba que aparece un chip Apple de la serie M y macOS 13 o posterior. La compilación incluida es para arm64. Si tienes abierta otra copia de PouchKit, sal de ella antes de abrir la nueva para evitar dos filtros activos.

## 1. Elige la descarga que tienes

| Archivo | Qué hacer |
|---|---|
| PouchKit-0.2.0-Mac.zip, de la página de descarga | Doble clic en Finder. Debe aparecer PouchKit.app. Pasa al paso 2. |
| PouchKit-main.zip (Code → Download ZIP) o clon de Git | Contienen el proyecto. Compila como se explica a continuación. |
| Artefacto de GitHub Actions | Descomprime el paquete externo y después PouchKit-Mac.zip. |

### Compilar el código

Abre Terminal desde Spotlight con ⌘ + espacio. Si nunca has usado Swift o Git en ese Mac, ejecuta el siguiente comando y espera a que termine el instalador. Si ya están instaladas las herramientas, continúa.

```bash
xcode-select --install
```

Descomprime el código. En Terminal escribe `cd`, añade un espacio, arrastra desde Finder la carpeta en la que ves **build.sh**, y pulsa Intro. Ejecuta estas líneas de una en una.

```bash
ls build.sh
bash build.sh
open build
```

Comprueba que ves `40 checks passed`, que las cuatro últimas columnas de cada fila numérica tienen ceros y que el script termina sin errores. Si falla, no uses el contenido de una compilación anterior. En la carpeta abierta busca **PouchKit.app**. No hace falta instalar paquetes de Swift ni abrir un proyecto en Xcode.

## 2. Instalar y conceder Accesibilidad

1. Arrastra PouchKit.app a **Aplicaciones** en Finder. Si macOS oculta la extensión, verás **PouchKit**.
2. Abre la app desde Aplicaciones. Funciona en la barra superior, sin ventana principal. Si aparece el aviso inicial, elige **Abrir Ajustes**.
3. Ve a **Ajustes del Sistema → Privacidad y seguridad → Accesibilidad**. Es el panel de permisos dentro de Privacidad y seguridad.
4. Si PouchKit no está en la lista, pulsa **+**, selecciona Aplicaciones → PouchKit y confirma. Activa su interruptor y autoriza el cambio si macOS lo solicita.
5. PouchKit se conecta sola en unos segundos; si no, pulsa **PK ! → Reintentar**. Al pulsar **PK** debería verse **PouchKit · Activo**. Si sigue desconectado, pulsa **Salir de PouchKit** y ábrelo de nuevo.

El permiso permite inspeccionar controles de otras aplicaciones. Revisa la procedencia de la copia. La firma local no acredita la identidad del distribuidor. Si macOS bloquea el archivo descargado, puedes revisar las fuentes y compilar en tu equipo. Mantén activas las protecciones del sistema.

## 3. Verificar sin arriesgar documentos

Guarda el trabajo pendiente y cierra todos los documentos de TextEdit. Abre dos ventanas vacías independientes. Si están en pestañas, sepáralas antes de probar.

| Acción | Resultado esperado |
|---|---|
| Mayús pulsada antes de hacer clic en el rojo | Queda una ventana y TextEdit sigue ejecutándose |
| Abre otra ventana, pulsa el rojo y suelta fuera | Ambas permanecen abiertas |
| Clic normal en el rojo | Se solicita salir de TextEdit con las dos ventanas |
| Busca TextEdit en Monitor de Actividad | Si aceptó la salida, su proceso habrá desaparecido |

## Si algo falla

| Síntoma | Acción |
|---|---|
| Terminal indica que no encuentra build.sh | Repite el paso de arrastrar la carpeta descomprimida que contiene el archivo. |
| Falta swiftc o no hay SDK | Instala o actualiza las herramientas de Xcode y comprueba `xcrun swiftc --version`. |
| PK ! persiste tras actualizar | Sal de PouchKit, retira la copia anterior del panel de permisos, añade la de Aplicaciones y ábrela otra vez. |
| PK Ⅱ | Selecciona **Reanudar**. |
| Funciona en TextEdit pero no en otra app | Comprueba si es Finder o si usa controles propios. Usa ⌘ + Q para salir manualmente. |
| Una app pregunta si debe guardar | Responde al diálogo. Cancelar puede mantener la app abierta. |

## Actualizar o desinstalar

Selecciona **PK → Salir de PouchKit**. Para actualizar, reemplaza la app y revisa el permiso de nuevo. Para quitarla, retírala de Accesibilidad y mueve la app a la papelera. Esta versión no instala un servicio de inicio automático.

[Guía de permisos de Apple](https://support.apple.com/es-es/guide/mac-help/mh43185/mac) · [Herramientas de Xcode](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/)
