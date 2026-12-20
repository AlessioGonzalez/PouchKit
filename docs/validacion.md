# PouchKit 2.0 · Matriz de validación

Candidata de prueba para Apple Silicon. Ninguna aplicación tiene aún certificación de uso prolongado.

| Prueba | Resultado |
|---|---|
| Compilación Swift 6, destino arm64 macOS 13 | Verificación local con Swift 6 |
| Filtros y gestos originales | 40 comprobaciones superadas |
| Enumeración original, modo fijo | 132.858 secuencias, CSV idéntico al de referencia |
| Control al eliminar la comparación de botones | El ensayo detecta los 1.844 falsos positivos esperados |
| Cambios de modo y cancelaciones | 597.870 trazas de longitud 1 a 6 sin discrepancias |
| Reglas, copias, cambios de modo, estadísticas y calibración | 922 comprobaciones, incluidas 400 pulsaciones modificadas sin llamar al detector |
| Controlador sin filtro de sesión | La pausa se conserva al desconectar |
| Ajustes | Cuatro vistas renderizadas fuera de pantalla. Falta prueba de interacción y VoiceOver |
| Paquete | Firma ad hoc verificada tras extraer el ZIP. Un recurso residual quedó fuera al reconstruir |
| GitHub Actions | Flujo preparado. Falta ejecución remota |
| TextEdit y segunda app real | Pendientes de prueba física |
| Última ventana | Solo TextEdit, experimental y con comprobación manual por sesión |
| Instalación, actualización, inicio de sesión y restauración en macOS | Pendientes en equipos reales. El formato v1 de exclusiones se ensaya con datos sintéticos |
| Firma Developer ID, notarización y uso prolongado | Pendientes |

## Protocolo de aceptación

1. En TextEdit y otra app con varias ventanas independientes, partir siempre de dos documentos desechables. Repetir cinco veces por app un clic normal, Mayús más clic, soltar fuera y clic en pausa. Registrar los 40 intentos en una copia de [la plantilla](datos/manual.csv). Distinguir solicitud, respuesta y desaparición del proceso.
2. Comprobar Finder, ventanas flotantes, cancelación del guardado, retirada y devolución de permisos en pausa, reposo y reactivación. Verificar reglas al cambiar de app. Bloquear la publicación si hay una salida inesperada, repetida o dirigida a otro proceso.
3. Probar Última ventana con una y dos ventanas, pestañas, varios escritorios, minimización, pantalla completa, diálogo y cambio de recuento durante el gesto. Desactivar el modo si un caso ambiguo solicita salir.
4. En Diagnóstico → Medir en memoria, recoger al menos 100 muestras por condición y comparar con la referencia en el mismo equipo y carga. Los tiempos son de la pulsación dentro del filtro, sin incluir la respuesta de la aplicación. Medir aparte consumo en reposo y solicitudes lentas. Las pruebas sintéticas no miden latencia real.
5. Validar instalación limpia, actualización desde una copia anterior, recuperación, inicio opcional, apagado, control por teclado y VoiceOver. Confirmar que no se activan reglas nuevas al importar.
6. Registrar siete días de uso básico y catorce días con la candidata final. Publicar las versiones de macOS y de las apps contrastadas, las incidencias y el resultado de la verificación de firma pública.
