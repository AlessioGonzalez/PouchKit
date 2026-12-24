// Plató propio de PouchKit: cajas de luz, bucle con pausa fuera de pantalla y muelles.
import * as T from 'three';
import {quieto} from './base.js';

// Un muelle: x persigue a `meta` con rigidez k y freno c.
export const muelle = (x = 0) => ({x, v: 0});
export function tira(m, meta, k, c, dt) { for (let n = Math.ceil(dt / .008) || 0, h = dt / n; n > 0; n--) { m.v += ((meta - m.x) * k - m.v * c) * h; m.x += m.v * h; } return m.x; }

// Entorno de estudio: fondo cálido oscuro y tres cajas de luz que dan los brillos largos.
export function plato(render) {
  const s = new T.Scene(); s.background = new T.Color('#4a2a22');
  const caja = (w, h, c, f, x, y, z) => { const m = new T.Mesh(new T.PlaneGeometry(w, h), new T.MeshBasicMaterial({color: new T.Color(c).multiplyScalar(f), side: T.DoubleSide})); m.position.set(x, y, z); m.lookAt(0, 0, 0); s.add(m); };
  caja(7, 2.2, '#fff6ea', 4.2, -2, 6, 2.5);   // principal, cenital
  caja(1.1, 7, '#ffffff', 3, -6, 1.5, 1);     // tira izquierda
  caja(.7, 6, '#ffd9cf', 4.5, 5, 2, -3.5);    // contra
  caja(5, 3, '#ffc9bc', .9, 6, .5, 4);        // relleno
  caja(8, 1.4, '#fff1e8', 2.6, -2, 3.6, -6);  // reflejo largo sobre las caras planas
  caja(14, 14, '#c9564b', .55, 0, -6, 0);     // rebote del suelo rojo
  const pm = new T.PMREMGenerator(render), t = pm.fromScene(s, .02).texture; pm.dispose(); return t;
}

export function monta(lienzo, {fov = 26, crea}) {
  let render;
  try { render = new T.WebGLRenderer({canvas: lienzo, antialias: true, alpha: true, powerPreference: 'high-performance'}); } catch { return null; }
  render.toneMapping = T.NeutralToneMapping;
  render.shadowMap.enabled = true; render.shadowMap.type = T.VSMShadowMap;
  const escena = new T.Scene(), camara = new T.PerspectiveCamera(fov, 1, .5, 80), reloj = new T.Timer();
  escena.environment = plato(render);
  const puntero = {x: 0, y: 0};
  const paso = crea({escena, camara, render, puntero});
  let visible = false, dentro = false, raf = 0, t = 0;
  const pinta = dt => { t += dt; paso(dt, t); render.render(escena, camara); };
  const bucle = ahora => { raf = 0; reloj.update(ahora); pinta(Math.min(.05, reloj.getDelta())); if (visible && !quieto.matches) pide(); };
  const pide = () => { if (!raf) raf = requestAnimationFrame(bucle); };
  // Con movimiento reducido se salta al estado final y se pinta una sola vez.
  const refresca = () => { if (quieto.matches) { for (let i = 0; i < 50; i++) paso(.05, t += .05); pinta(0); } else if (visible) pide(); };
  const talla = () => {
    const w = lienzo.clientWidth, h = lienzo.clientHeight; if (!w || !h) return;
    render.setPixelRatio(Math.min(devicePixelRatio || 1, innerWidth < 800 ? 1.5 : 2)); render.setSize(w, h, false);
    camara.aspect = w / h; camara.updateProjectionMatrix(); paso.talla?.(w, h); pinta(0);
  };
  const corta = new AbortController(), op = {signal: corta.signal, passive: true}, ro = new ResizeObserver(talla); ro.observe(lienzo);
  const mira = () => { visible = dentro && !document.hidden; if (visible) pide(); };
  const io = new IntersectionObserver(es => { dentro = es.at(-1).isIntersecting; mira(); }); io.observe(lienzo);
  document.addEventListener('visibilitychange', mira, op);
  addEventListener('pointermove', e => { puntero.x = e.clientX / innerWidth * 2 - 1; puntero.y = 1 - e.clientY / innerHeight * 2; }, op);
  lienzo.addEventListener('webglcontextlost', () => { visible = false; lienzo.closest('[data-3d]')?.removeAttribute('data-listo'); });
  talla(); refresca(); lienzo.closest('[data-3d]')?.setAttribute('data-listo', '');
  // Suelta la memoria de vídeo: geometrías, materiales, texturas y el contexto entero.
  const quita = () => {
    visible = dentro = false; cancelAnimationFrame(raf); raf = 0; corta.abort(); ro.disconnect(); io.disconnect();
    escena.traverse(o => { o.geometry?.dispose(); for (const m of [o.material ?? []].flat()) { Object.values(m).forEach(t => t?.isTexture && t !== escena.environment && t.dispose()); m.dispose(); } }); escena.environment.dispose();
    render.dispose(); render.forceContextLoss();
  };
  return {refresca, render, talla, quita};
}
