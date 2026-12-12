# PouchKit. Evaluación de la salida de aplicaciones mediante el botón de cierre de macOS

**Alessio Gonzalez** · 12 de diciembre de 2026 · Informe 1.1 · PouchKit 0.2.0 beta · MIT

![Figura 1. Efecto previsto de los dos gestos sobre una aplicación con dos ventanas. Esquema conceptual.](figuras/clic.svg)

## Resumen

Cerrar una ventana y salir de una aplicación son acciones distintas en macOS. PouchKit permite solicitar la segunda con el botón rojo y conservar la primera manteniendo Mayús. El riesgo principal es solicitar una salida cuando el usuario cancela el gesto o suelta sobre otra ventana. Para estudiar ese riesgo, se comparó la implementación en Swift con una regla que reconstruye la intención a partir del historial de eventos.

Se evaluaron 132.858 secuencias simuladas de uno a cinco eventos. La implementación emitió las 1.844 solicitudes previstas y ninguna adicional. Al eliminar en una copia de prueba la comprobación de identidad del botón aparecieron 1.844 falsos positivos. El ensayo valida una decisión de software dentro de un modelo acotado. Quedan por medir la identificación del botón real, la respuesta de las aplicaciones y el efecto sobre los usuarios.

## 1. Planteamiento

### 1.1 Problema y contexto

Imaginemos dos documentos de TextEdit abiertos en ventanas distintas. Al cerrar el primero, el segundo puede seguir en pantalla. El usuario que intenta salir de TextEdit debe distinguir entre actuar sobre el documento y actuar sobre la aplicación. PouchKit cambia el alcance del gesto habitual, lo que introduce un coste potencial para quien trabaja con varios documentos.

La diferencia importa al evaluar el resultado. Una ventana que desaparece no demuestra que haya terminado el proceso. Según la documentación de Apple, el valor devuelto por `terminate()` indica si se envió la solicitud. La aplicación puede tardar en salir o mostrar un diálogo [1].

### 1.2 Pregunta e hipótesis

¿Puede el filtro distinguir un clic completo sobre el mismo botón de una pulsación cancelada o interrumpida, sin enviar solicitudes mientras está en pausa?

**H1.** En modo activo, el último evento debe generar una única solicitud dirigida al objetivo inicial si se suelta sobre el mismo botón válido que se pulsó, sin una interrupción intermedia. El arrastre por sí solo conserva la pulsación.

**H2.** En pausa, el filtro debe dejar pasar todos los eventos y omitir cualquier solicitud.

**H3.** Si se elimina la comparación de identidad, deben aparecer solicitudes adicionales al soltar sobre otro botón válido. Este control comprueba la sensibilidad del ensayo a un defecto concreto.

El criterio de aceptación para H1 y H2 exige cero discrepancias de destino, número de solicitudes y consumo de eventos. Para H3 se exige al menos un falso positivo atribuible al cambio.

### 1.3 Alcance

La unidad de análisis es la decisión ante el último evento de una secuencia. Se examina el componente que recibe botones ya clasificados. Se estudian aparte los filtros de aplicación, modificadores y atributos de accesibilidad. No participaron personas ni se usaron documentos personales.

## 2. Materiales

| Componente | Configuración del ensayo |
|---|---|
| Sistema | macOS 27.0, compilación 26A428, arm64 |
| Compilador | Apple Swift 6.4.2, modo de lenguaje Swift 5 |
| Destino de la app | Apple Silicon, versión mínima declarada macOS 13.0 |
| Integración | AppKit, Core Graphics y Accesibilidad |
| Lógica evaluada | `Sources/Click.swift`, tipo genérico Click |
| Ensayos | `Tests/main.swift` y `Tests/Sequences/main.swift` |
| Integridad | SHA-256 de las fuentes y tablas en `docs/datos/SHA256SUMS` |

La versión mínima es un parámetro de compilación. La ejecución en macOS 13 y en otras versiones anteriores a la del ensayo queda pendiente. Los ensayos se ejecutan sin permisos de Accesibilidad porque sustituyen los controles reales por identificadores.

## 3. Métodos

### 3.1 Arquitectura y permisos

PouchKit instala un filtro de eventos de sesión para la pulsación, el arrastre y la liberación del botón izquierdo [2]. Al pulsar, consulta el elemento situado bajo el cursor mediante Accesibilidad [3]. Verifica el subrol de cierre y el estado habilitado. Solo entonces comprueba que el botón es el botón de cierre propio de una ventana estándar, lo que excluye paneles, hojas y barras de pestañas, y consulta la aplicación propietaria. Descarta aplicaciones sin identificador, procesos ajenos a la categoría regular, Finder, Dock, SystemUIServer y loginwindow. Con Mayús, Control, Opción o Comando al comenzar el gesto se conserva la acción nativa.

Si admite el gesto, guarda el botón y la aplicación. Al soltar, compara ambos objetos con los detectados en ese momento. Si coinciden, programa en la cola principal una solicitud de salida normal. Si se suelta fuera, descarta el gesto. Una desactivación del filtro borra la pulsación pendiente. El código intenta reactivar el filtro después de una interrupción. Cada tres segundos compara el permiso de Accesibilidad con el estado del filtro: se desconecta si el permiso se retira y se conecta sola cuando se concede.

La consulta de Accesibilidad establece un tiempo de espera de 60 ms para la mensajería. Este ajuste no permite inferir la duración total de un clic. Varias consultas pueden acumular demora. El programa no registra el contenido de documentos ni transmite eventos por red.

### 3.2 Instalación para replicar la prueba

En un Mac con Apple Silicon instala las herramientas de línea de comandos de Xcode si faltan, mediante `xcode-select --install` [4]. Abre Terminal en la carpeta que contiene `build.sh` y ejecuta los comandos del apartado 3.5. Para la prueba gráfica, mueve `build/PouchKit.app` a Aplicaciones y ábrela. Activa PouchKit en **Ajustes del Sistema → Privacidad y seguridad → Accesibilidad** [5]. Pulsa **PK ! → Reintentar**. Verifica que el menú indica **Activo**.

La app descargada tiene firma local y carece de notarización. Si el sistema bloquea la apertura, revisa y compila el código en el Mac de destino. La guía de instalación incluida en el repositorio describe los dos formatos de descarga y la retirada del permiso.

### 3.3 Diseño del ensayo

Se definieron dos objetivos válidos, A y B, y una posición exterior. El alfabeto contiene nueve símbolos. Hay tres pulsaciones y tres liberaciones, una por cada posición. Los tres restantes representan arrastre, interrupción por tiempo de espera e interrupción por entrada del usuario.

Cada secuencia comenzó sin pulsación pendiente. Se generaron todas las combinaciones con repetición de longitud 1 a 5, primero en modo activo y luego en pausa. El modo permaneció constante dentro de cada secuencia. El total fue **2 × (9 + 81 + 729 + 6.561 + 59.049) = 132.858**. El límite de cinco incluye, por ejemplo, dos clics consecutivos separados por una interrupción. Se admitieron también órdenes atípicos, como dos pulsaciones seguidas.

La implementación mantiene un estado pendiente. El comparador calcula el resultado esperado leyendo hacia atrás desde el evento final, saltando arrastres. Una liberación en A solo debe producir salida si el primer evento anterior relevante fue una pulsación en A y el modo es activo. La misma regla se aplica a B. Solo se puntúa el último evento para que cada prefijo tenga su propia fila lógica una vez en la enumeración.

### 3.4 Variables y control experimental

Una solicitud es una llamada a una función de prueba que guarda el identificador recibido. Un falso positivo es una secuencia que produce una llamada cuando se esperaban cero. Un falso negativo omite una llamada prevista. Se contabilizan por separado los errores de destino o multiplicidad y los eventos indebidamente interceptados o propagados.

El control altera una copia temporal de Click. Sustituye la igualdad entre el objetivo inicial y el final por la condición de que exista algún objetivo al soltar. El programa de control usa la misma enumeración y exige detectar errores. La copia alterada nunca se incorpora al paquete de la aplicación.

### 3.5 Reproducción

Ejecuta cada línea desde la raíz del proyecto. Las comparaciones con `diff` deben terminar sin mostrar diferencias. La última orden verifica las huellas de los archivos de referencia.

```bash
bash build.sh
bash scripts/control.sh
diff -u docs/datos/sequences.csv build/sequences.csv
diff -u docs/datos/control.csv build/control.csv
shasum -a 256 -c docs/datos/SHA256SUMS
```

Para repetir únicamente la enumeración después de compilar, ejecuta `build/sequences`. La compilación normal genera el ejecutable de prueba optimizado con `-O`. La firma local del paquete se comprueba mediante `codesign --verify --strict`.

## 4. Resultados

### 4.1 Comprobaciones puntuales

Se superaron 40 comprobaciones. Diez corresponden a la aplicación y los modificadores, cuatro al subrol y estado del botón, cuatro al tipo de ventana propietaria y veintidós al procesamiento de eventos y las solicitudes registradas. Varias aserciones pertenecen a la misma interacción. El recuento no equivale a 40 aplicaciones probadas.

### 4.2 Enumeración de secuencias

Cada fila muestra el número de secuencias **por modo**. Las solicitudes previstas, observadas y adicionales del control corresponden al modo activo. En pausa se observaron cero solicitudes en las dos implementaciones.

| Longitud | Casos por modo | Previstas | Observadas | Adicionales del control |
|---|---:|---:|---:|---:|
| 1 | 9 | 0 | 0 | 0 |
| 2 | 81 | 2 | 2 | 2 |
| 3 | 729 | 20 | 20 | 20 |
| 4 | 6.561 | 182 | 182 | 182 |
| 5 | 59.049 | 1.640 | 1.640 | 1.640 |
| Total | 66.429 | 1.844 | 1.844 | 1.844 |

En el modo activo, 64.585 secuencias debían terminar sin solicitar la salida. La versión normal no produjo falsos positivos en ese conjunto ni falsos negativos en las 1.844 secuencias positivas. Se observaron cero errores de consumo, destino o multiplicidad en ambos modos.

El control emitió 3.688 solicitudes en modo activo. De ellas, 1.844 correspondían a soltar sobre otro botón válido. El ejemplo de longitud dos permite comprobarlo a mano. De las 81 parejas posibles, solo pulsar A y soltar A o pulsar B y soltar B justifican la salida. La copia alterada acepta además A → B y B → A.

### 4.3 Integración

Se pudo construir el paquete arm64 y verificar la firma local. El proceso de prueba gráfica se interrumpió durante el registro de la aplicación auxiliar en la sesión de macOS. No se llegó a observar un clic físico ni una salida real. El resultado de integración queda sin determinar.

## 5. Discusión

### 5.1 Interpretación

Los datos respaldan H1 y H2 en el dominio enumerado. El control respalda H3 y muestra por qué importa distinguir dos botones aunque ambos sean de cierre. Identificar únicamente el tipo de control al soltar habría permitido salir accidentalmente de la aplicación de origen.

Una política alternativa sería salir solo después de cerrar la última ventana. Reduciría el alcance de un clic accidental, pero impediría salir con un solo gesto cuando quedan varios documentos. La versión evaluada respeta la decisión de salir desde cualquier ventana y ofrece Mayús como alternativa.

### 5.2 Amenazas a la validez

A y B son cadenas de texto. En producción se comparan objetos del sistema. Una app puede recrear sus controles entre la pulsación y la liberación, omitir un atributo o mostrar un botón personalizado. El ensayo no mide estos casos. Tampoco cubre cambios de modo dentro de una secuencia, bloqueos de la cola principal ni revocaciones de permisos durante el clic.

El comparador y la implementación parten de la misma especificación. Un error compartido de interpretación podría pasar inadvertido. La enumeración cubre un dominio finito cuyos eventos no tienen la distribución de los gestos humanos. No procede calcular intervalos de confianza poblacionales ni convertir el resultado en una tasa de éxito de usuarios. No se midieron memoria, batería, latencia o productividad.

### 5.3 Protocolo pendiente de validación gráfica

En una sesión gráfica, guarda todo el trabajo y usa dos ventanas independientes con documentos de prueba. Anota en Monitor de Actividad el identificador de proceso antes de cada intento. Repite cinco veces cada condición de la tabla en TextEdit y en una segunda aplicación que admita varias ventanas. Restablece las condiciones iniciales en cada intento y alterna el orden de los modos. El plan abarca 40 intentos.

| Condición | Gesto | Observación prevista |
|---|---|---|
| Activo | Clic en rojo | Se solicita salir y, si la app acepta, desaparece el proceso |
| Activo | Mayús + clic | Se conserva el comportamiento habitual |
| Activo | Pulsar y soltar fuera | No se solicita salir |
| Pausa | Clic en rojo | Se observa el comportamiento nativo de referencia |

Anota las ventanas restantes y la presencia del mismo proceso a los cinco segundos. Registra por separado los diálogos de guardado y las cancelaciones. Si el proceso sigue vivo, anota el resultado como pendiente de diagnóstico. El plazo de observación no demuestra por sí solo que la aplicación rechazara la solicitud. La plantilla manual se entrega vacía.

## 6. Conclusiones

PouchKit cumplió las reglas de activación, cancelación y pausa para las secuencias simuladas especificadas. La igualdad del objetivo evitó solicitudes espurias en el ensayo de control. La siguiente decisión de publicación depende de probar que macOS reconoce los controles y que las aplicaciones responden al gesto como se describe. Hasta entonces se mantiene la etiqueta beta.

## Glosario

**AX.** Interfaz de Accesibilidad utilizada para consultar controles de otras aplicaciones.

**Consumir un evento.** Interceptarlo para evitar que llegue también al destinatario original.

**PID.** Identificador que permite distinguir una instancia de una aplicación de una apertura posterior.

## Referencias

[1] Apple. [NSRunningApplication.terminate()](https://developer.apple.com/documentation/appkit/nsrunningapplication/terminate%28%29). Semántica de la solicitud de salida.

[2] Apple. [Core Graphics, CGEvent](https://developer.apple.com/documentation/coregraphics/cgevent). Eventos de ratón y filtros de sesión.

[3] Apple. [AXUIElement](https://developer.apple.com/documentation/applicationservices/axuielement). Identificación de elementos de interfaz.

[4] Apple. [Installing the command-line tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/). Preparación del entorno.

[5] Apple. [Permisos de Accesibilidad en el Mac](https://support.apple.com/es-es/guide/mac-help/mh43185/mac). Concesión y retirada de acceso.

## Licencia

Código y documentación bajo licencia MIT. La presentación web adapta los estilos del [informe de Cerebro](https://github.com/AlessioGonzalez/obsidian-portable-cerebro/tree/8e0d8697c197abf274ece47509b42d92180ba10b), de AlessioGonzalez, con la misma licencia.

## Material suplementario

[Resultados originales](datos/sequences.csv) · [Control experimental](datos/control.csv) · [Plantilla manual](datos/manual.csv) · [Huellas SHA-256](datos/SHA256SUMS) · [Instalación](instalacion.md)

## Registro de cambios

**1.1 · 12 de diciembre de 2026.** La salida se limita al botón de cierre propio de las ventanas estándar, se añaden cuatro comprobaciones y la app vigila el permiso de Accesibilidad. El ZIP se empaqueta sin atributos extendidos para que la firma sea válida con cualquier descompresor. La enumeración de secuencias no cambia.

**1.0 · 12 de diciembre de 2026.** Primera evaluación reproducible de la lógica de PouchKit 0.2.0. Incluye la comparación con el control alterado y el protocolo de integración pendiente.
