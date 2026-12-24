// Galería «Qué hace cada clic»: seis mundos, un objeto en cada uno. La trae web/kit.js cuando la sección está cerca.
// El HTML manda: `estado` da la posición del carrusel (pos), y aquí solo se dibuja lo que toca.
import * as T from 'three';
import {acerca, limita, mezcla, sombra, suave} from './base.js';
import {monta as plato} from './kit-estudio.js';
import {OBJETOS, PIEZAS} from './galeria-objetos.js';

// Luz de cada mundo: color, fuerza y sitio del sol, luz de estudio, contra y sombra.
const LUZ = {
  rojo: ['#fff0e4', 2.2, [-4, 9, 6], 1, '#ffb7a8', 1.6, '#5a0a06', .5],
  mayus: ['#fff8ee', 2.6, [5, 9, 6], 1.1, '#ffd0a8', 1.4, '#8a5a30', .45],
  fuera: ['#ffd6b8', 3.6, [-7, 5, 5], .5, '#ff4a3c', 6, '#1c0206', .7],
  excluida: ['#fff0d0', 3, [-3, 9, 7], .85, '#ffe0b0', 2.4, '#4a2006', .55],
  finder: ['#fff2dc', 3.4, [-5, 6, 8], .8, '#ffb27a', 3.4, '#04201c', .65],
  pausa: ['#ffd9ad', 3.4, [-6, 5, 6], .5, '#ff8a50', 6, '#080302', .8],
};
// Sitios de las piezas pequeñas: x, y, z, tamaño. La izquierda queda libre para el texto.
const SITIOS = [[-2.7, 2.35, -1.6, .6], [2.95, 2.55, -2.2, .75], [3.75, .75, -.8, .5], [3.05, -2.15, 1.2, .95], [-2.75, -1.95, -1, .5], [4.7, -.9, -2.6, .8], [.35, 2.95, -3, .7], [5.7, .3, -4, .75], [4.3, 2.1, 1.4, .42]];

export async function monta(sec, estado) {
  await Promise.all([document.fonts.load('700 36px Bricolage'), document.fonts.load('400 36px Bricolage')]).catch(() => {});
  const lienzo = document.createElement('canvas'); lienzo.setAttribute('aria-hidden', 'true'); sec.querySelector('.objeto').append(lienzo);
  let mini;
  const e = plato(lienzo, {fov: 24, crea({escena, camara, render, puntero}) {
    const sol = new T.DirectionalLight('#fff', 2); sol.castShadow = true; Object.assign(sol.shadow.camera, {left: -5, right: 5, top: 5, bottom: -5, near: 1, far: 26}); sol.shadow.mapSize.set(1024, 1024); sol.shadow.radius = 5; sol.shadow.blurSamples = 12; sol.shadow.bias = -.0006; escena.add(sol, sol.target);
    const contra = new T.DirectionalLight('#fff', 2); contra.position.set(6, 3, -6); escena.add(contra);
    const mancha = sombra(T, 7.5, 1.5, '#ffffff', .5); mancha.position.set(0, -2.95, -.6); escena.add(mancha);
    const mundos = estado.mundos.map((id, i) => {
      const o = OBJETOS[id](), g = new T.Group(); g.add(o.g); escena.add(g); g.visible = false;
      const molde = PIEZAS[id](), piezas = SITIOS.map(([x, y, z, s], k) => { const m = molde[(k + i) % molde.length].clone(); m.scale.setScalar(s); m.userData = {x, y, z, s, f: k * 1.7 + i}; escena.add(m); m.visible = false; return m; });
      const l = LUZ[id]; return {id, o, g, piezas, s: -1, luz: [new T.Color(l[0]), l[1], l[2], l[3], new T.Color(l[4]), l[5], new T.Color(l[6]), l[7]]};
    });
    let px = 0, py = 0, vez = 0, lejos = 15, movil = false, flota = 0, ritmo = 1;
    const alumbra = (A, B, p) => {
      const n = k => mezcla(A.luz[k], B.luz[k], p); sol.color.lerpColors(A.luz[0], B.luz[0], p); sol.intensity = n(1); sol.position.set(...A.luz[2].map((v, i) => mezcla(v, B.luz[2][i], p)));
      escena.environmentIntensity = n(3); contra.color.lerpColors(A.luz[4], B.luz[4], p); contra.intensity = n(5); mancha.material.color.lerpColors(A.luz[6], B.luz[6], p);
    };
    const paso = dt => {
      const n0 = Math.floor(estado.pos + 1e-4), p = limita(estado.pos - n0), a = estado.en(n0), b = estado.en(n0 + 1), quietos = p < .002;
      px = acerca(px, puntero.x, 5, dt); py = acerca(py, puntero.y, 5, dt);
      const q = suave((p - .25) / .5); alumbra(mundos[a], mundos[b], q);
      const repite = estado.vez !== vez; vez = estado.vez;
      // En el mundo de la pausa las piezas también se paran.
      const centro = mundos[p < .5 ? a : b]; ritmo = acerca(ritmo, centro.id === 'pausa' && centro.s > .5 ? 0 : 1, 7, dt); flota += dt * ritmo;
      mundos.forEach((m, i) => {
        const d = i === a ? -p : i === b && !quietos ? 1 - p : 9, l = Math.abs(d), ve = l < 1; m.g.visible = ve; m.piezas.forEach(z => { z.visible = ve; });
        if (!ve) { if (m.s !== -1) { m.s = -1; m.o.gesto(0, -1); } return; }
        if (l < .12 && (m.s < 0 || repite)) { m.s = 0; m.o.gesto(0, -1); } else if (l > .8) m.s = -1; else if (m.s >= 0) m.s += dt;
        m.o.gesto(dt, m.s);
        // Se cruzan a distinta profundidad: el que llega baja desde el fondo; el que se va cae hacia la cámara.
        const X = (movil ? 5.2 : 8.4) * (d < 0 ? 1.28 : 1), w = Math.sign(d) * l ** 1.12;
        m.g.position.set(w * X, (d > 0 ? l * l * 2.6 : -l * l * 1.5) + Math.sin(flota * .9) * .05, d > 0 ? -l * 5 : l * 4.2);
        m.g.scale.setScalar(movil ? .94 : 1); if (movil && m.id === 'fuera') m.g.position.x -= .42;
        m.g.rotation.set(-py * .06 + l * .25, px * .16 + d * 1.35, -d * .5 - limita(estado.v, -3, 3) * .035);
        const cabe = suave((1 - l) / .4); m.piezas.forEach(z => { const u = z.userData, h = 1 + (u.z + 4) * .16; z.scale.setScalar(Math.max(.001, u.s * cabe)); z.position.set(u.x * (movil ? .62 : 1) + w * X * h + px * h * .22, u.y * (movil ? .92 : 1) + Math.sin(flota * .7 + u.f) * .16 + py * h * .12, u.z + l * 1.5); z.rotation.set(u.f + flota * .22, u.f * 2 + flota * .3 + d * 2, u.f * .6 + d); });
      });
      mancha.material.opacity = mezcla(mundos[a].luz[7], mundos[b].luz[7], q) * (1 - Math.sin(p * Math.PI)) * (movil ? .55 : 1);
      camara.position.set(px * .25, .55 + py * .2, lejos); camara.lookAt(0, 0, 0);
    };
    paso.talla = (w, h) => {
      movil = w <= 760 || w <= h; const tg = Math.tan(12 * Math.PI / 180);
      // Escritorio: el objeto queda a la derecha del texto. Móvil: arriba, con el texto debajo.
      lejos = movil ? Math.max(5.7 / (2 * tg * (w / h)), 11.6 / (2 * tg)) : Math.max(7 / (2 * tg), 11.2 / (2 * tg * (w / h)));
      camara.setViewOffset(w, h, movil ? 0 : -w * .115, movil ? h * .135 : h * .03, w, h); camara.updateProjectionMatrix();
    };
    // Retratos para el selector: los mismos objetos, de cerca y en reposo.
    mini = () => {
      const cam = new T.PerspectiveCamera(24, 1, .5, 60), L = 176; cam.position.set(.2, .5, 17.6); cam.lookAt(.2, .1, 0);
      render.setPixelRatio(1); render.setSize(L, L, false); mancha.visible = false; mundos.forEach(m => { m.g.visible = false; m.piezas.forEach(z => { z.visible = false; }); });
      mundos.forEach((m, i) => {
        m.g.position.set(0, 0, 0); m.g.scale.setScalar(m.id === 'fuera' ? .88 : 1); m.g.rotation.set(0, 0, 0); m.o.gesto(0, -1); for (let t = 0; t < 4; t += .04) m.o.gesto(.04, t);
        m.g.visible = true; alumbra(m, m, 0); render.render(escena, cam); m.g.visible = false; m.o.gesto(0, -1); m.s = -1;
        const c = sec.querySelectorAll('[role=tab] canvas')[i]; c.width = c.height = L; c.getContext('2d').drawImage(lienzo, 0, 0);
      });
      mancha.visible = true;
    };
    return paso;
  }});
  if (!e) { lienzo.remove(); return null; }
  if (!('retratos' in sec.dataset)) { mini(); sec.dataset.retratos = ''; }
  e.talla();
  return {quita() { e.quita(); lienzo.remove(); sec.querySelector('.objeto').removeAttribute('data-listo'); }};
}
