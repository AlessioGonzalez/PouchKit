// La tecla roja sale de su base al bajar, gira con peso y encaja en el botón rojo de una ventana de la demo.
// Todo sale del scroll: subiendo, deshace el camino. Con movimiento reducido no hay viaje.
import * as T from 'three';
import {quieto, limita, mezcla, suave} from './base.js';
import {plato} from './kit-estudio.js';
import {tecla} from './kit-piezas.js';

const PI = Math.PI;
export function viaje(vuelo) {
  const pulsa = document.getElementById('pulsa'), mesa = document.getElementById('mesa'); if (!mesa) return;
  const lienzo = document.createElement('canvas'); lienzo.className = 'viajera'; lienzo.setAttribute('aria-hidden', 'true');
  let render; try { render = new T.WebGLRenderer({canvas: lienzo, antialias: true, alpha: true}); } catch { return; }
  document.body.append(lienzo);
  render.toneMapping = T.NeutralToneMapping;
  const escena = new T.Scene(), camara = new T.OrthographicCamera(-2.1, 2.1, 2.1, -2.1, .1, 30); camara.position.z = 10;
  escena.environment = plato(render);
  const sol = new T.DirectionalLight('#fff0e4', 2); sol.position.set(-4, 7, 6); escena.add(sol);
  const c = tecla(), eje = new T.Group(); c.g.position.y = -.25; eje.add(c.g); escena.add(eje); c.laca.emissiveIntensity = .14;
  let p = 0, raf = 0, lado = 0, antes = 0, diana = null;
  const elige = () => { const l = [...mesa.querySelectorAll('.vent:not(.fuera):not(.sale) .luz')]; return l.find(b => b.getAttribute('aria-label').includes('«Ideas»')) || l.at(-1); };
  const enciende = b => { if (diana && diana !== b) diana.classList.remove('encendido'); diana = b; b?.classList.add('encendido'); };
  const suelta = f => { if (vuelo.fuera !== f) { vuelo.fuera = f; pulsa.style.pointerEvents = f ? 'none' : ''; vuelo.cambia?.(); } };
  function quita() { lienzo.style.visibility = 'hidden'; enciende(null); suelta(false); }
  function paso(ahora) {
    raf = 0;
    const b = !quieto.matches && !pulsa.hidden && elige(); if (!b) { p = 0; return quita(); }
    const r = b.getBoundingClientRect(), o = pulsa.getBoundingClientRect(), y = scrollY;
    // El final depende del escritorio, no de la ventana: cerrarla no hace volver a la tecla.
    const m = mesa.getBoundingClientRect(), fin = Math.max(200, m.top + m.height * .2 + y - innerHeight * .5);
    const meta = limita((y - 8) / (fin - 8)), dt = Math.min(.05, (ahora - antes) / 1000 || .016); antes = ahora;
    p += (meta - p) * (1 - Math.exp(-14 * dt)); if (Math.abs(meta - p) < .001) p = meta; else pide();
    if (p <= .001) { p = 0; return quita(); }
    suelta(true);
    if (p >= .999) { lienzo.style.visibility = 'hidden'; return enciende(b); }
    enciende(null);
    const d0 = o.width * .88, S = Math.ceil(d0 * 4.2 / 3.08);
    if (Math.abs(S - lado) > 2) { lado = S; lienzo.style.width = lienzo.style.height = S + 'px'; render.setPixelRatio(Math.min(devicePixelRatio || 1, 1.5)); render.setSize(S, S, false); }
    // Curva: despega hacia arriba, cruza el límite por un lado y cae sobre el botón.
    const ax = o.left + o.width / 2, ay = o.top + y + o.height * .48, bx = r.left + r.width / 2, by = r.top + r.height / 2 + y;
    const q = suave(p) * .55 + p * p * .45, u = 1 - q;
    const bez = (a, b1, b2, z) => u * u * u * a + 3 * u * u * q * b1 + 3 * u * q * q * b2 + q * q * q * z;
    const estrecho = innerWidth < 900, x = bez(ax, ax + innerWidth * (estrecho ? .28 : .09), bx + innerWidth * (estrecho ? .5 : .3), bx), yy = bez(ay, ay - innerHeight * .2, by - innerHeight * .42, by) - y;
    const golpe = p > .9 ? Math.sin((p - .9) / .1 * PI) * .16 : 0;
    const k = Math.exp(mezcla(0, Math.log(18.4 / d0), limita((p - .28) / .72) ** 1.7));
    lienzo.style.visibility = 'visible';
    lienzo.style.transform = `translate(${x - S / 2}px,${yy - S / 2}px) scale(${k * (1 + golpe)},${k * (1 - golpe)})`;
    eje.rotation.set(mezcla(.5, PI / 2, suave(p)) + Math.sin(p * PI) * .5, 0, -Math.sin(p * PI * 2) * .35);
    c.g.rotation.y = suave(p) * PI * 4;
    c.g.position.y = -.25 * Math.cos(eje.rotation.x - .5);
    render.render(escena, camara);
  }
  const pide = () => { if (!raf) raf = requestAnimationFrame(paso); };
  addEventListener('scroll', pide, {passive: true}); addEventListener('resize', pide); quieto.addEventListener('change', pide);
  new MutationObserver(pide).observe(mesa, {childList: true, subtree: true, attributes: true, attributeFilter: ['class']});
  pide();
}
