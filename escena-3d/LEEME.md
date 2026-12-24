# Escenas 3D de la web

Código fuente de lo que se compila en `web/`:

| Fuente | Resultado | Qué hace |
|---|---|---|
| `kit.js` | `escena.js` | Portada, viaje de la tecla, despiece y Kibi |
| `galeria.js`, `galeria-objetos.js` | `galeria.js` | Los seis mundos de «Qué hace cada clic». Se carga al acercarse |
| `familia-escena.js`, `familia.js` | iguales | La baraja del final, común a las cuatro webs |

three se comparte en un trozo común (`trozo-*.js`). El `build` borra los trozos anteriores antes de generar los nuevos: publica siempre la carpeta `web/` completa.

El carrusel de la galería (posición, arrastre, teclado y textos) está en `web/kit.js` y se construye a partir de la tabla de `index.html`. `galeria.js` solo dibuja los objetos. Para cambiar un texto basta con editar la tabla.

```bash
cd escena-3d
npm install --ignore-scripts
npm run build
```

Usa [three.js](https://threejs.org) 0.188.0, con licencia MIT (`LICENCIA-three.txt`). La web sirve los archivos ya compilados, sin CDN. Con `prefers-reduced-motion` la escena queda quieta y, sin WebGL o sin JavaScript, la página muestra su versión en HTML y SVG. En la galería, esa versión es la tabla de reglas.
