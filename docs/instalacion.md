# Instalar y recuperar PouchKit 2.0

## Antes de conceder permisos

Usa un Mac con Apple Silicon y macOS 13 o posterior. La compilación se dirige a macOS 13, aunque la compatibilidad con cada versión aún requiere pruebas. Si ya hay una copia de PouchKit abierta, sal de ella y conserva la app anterior hasta validar la actualización.

Descarga `PouchKit-Mac.zip` de la [última versión](https://github.com/AlessioGonzalez/PouchKit/releases/latest) y descomprímelo, o ejecuta `bash build.sh` desde la raíz del proyecto para obtener `build/PouchKit.app`. Mueve la app a Aplicaciones y ábrela desde allí. La firma local no acredita al distribuidor. Si macOS la bloquea, revisa las fuentes y compila con `bash build.sh`. No desactives las protecciones de macOS.

Busca el hámster Kibi en la barra de menús. Si falta el permiso se abrirán los ajustes. Elige la regla general antes de dar acceso. «Salir de toda la aplicación» puede afectar a otras ventanas abiertas. Para empezar con una sola aplicación, selecciona «Mantener el cierre habitual» y asigna «Salir de la app» solo a la aplicación de prueba.

En Ajustes del Sistema → Privacidad y seguridad → Accesibilidad, añade la copia de confianza. Si la conexión no se recupera, pulsa Reintentar. Tras reemplazar la app puede ser necesario volver a autorizarla. El permiso permite inspeccionar controles de otras aplicaciones.

## Reglas y simulación

En Aplicaciones, busca una app abierta o elige Añadir. Heredar utiliza la regla general. Cierre habitual deja el gesto a macOS. Salir de la app solicita la salida normal al pulsar y soltar en el mismo botón. Cambiar una regla cancela el objetivo pendiente. Una app puede preguntar si deseas guardar o rechazar la salida.

Probar regla muestra la decisión prevista sin generar clics. La pausa, la conexión y las excepciones influyen en el resultado. La simulación no comprueba físicamente la interfaz de la app.

## Última ventana · Prueba voluntaria

Solo TextEdit ofrece esta opción experimental. Cierra o guarda el trabajo real antes de probar. Pausa PouchKit, selecciona TextEdit y Última ventana. Abre dos ventanas vacías independientes en el mismo escritorio. Comprueba el paso 1, cierra una ventana, comprueba el paso 2, abre otra y comprueba el paso 3. Reanuda cuando aparezca la confirmación.

El recuento se comprueba al pulsar, al soltar y antes de enviar la petición. Si el primer recuento no es fiable se permite el clic nativo. Si la pulsación ya se interceptó y cambia el objetivo, el clic se cancela. La comprobación se pierde al desconectar, entrar en reposo o salir de TextEdit.

El recuento de Accesibilidad puede omitir ventanas o pestañas. Evita este modo con varios escritorios, ventanas minimizadas, pantalla completa, pestañas o diálogos. Mantén Mayús desde antes de pulsar para preservar el cierre habitual.

## Copias y vuelta atrás

Diagnóstico → Exportar guarda las reglas y los identificadores de aplicación. Trata el JSON como información privada. Al importar o restablecer se conserva una copia anterior si los ajustes vigentes son válidos. Recuperar copia deja la app en pausa. El inicio de sesión y la autorización del sistema se administran fuera del JSON.

Los archivos locales están en `~/Library/Application Support/PouchKit/`. Si la configuración es incompatible, el filtro se detiene. Recupera una copia válida o restablece los ajustes antes de reanudar.

Para volver a la beta, desactiva el inicio de sesión, sal de PouchKit, conserva el JSON fuera de la carpeta de la app y reemplaza la nueva versión por la anterior. La beta 0.2.0 no interpreta las reglas de la 2.0. Para desinstalar, desactiva también el permiso y mueve la app a la papelera.
