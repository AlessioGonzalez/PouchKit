// El botón rojo como objeto: recorrido con tope, muelle, luz interior, onda y ventanas con masa.
// Sigue la regla de PouchKit: clic, sale la app; con Mayús, solo una ventana; Finder, solo su ventana.
import * as T from 'three';
import {quieto, acerca, suave, limita, mezcla, sombra, monta as montaKibi} from './base.js';
import {monta, muelle, tira} from './kit-estudio.js';
import {aro, ranura, tecla, base, protegidas, dial, ventana} from './kit-piezas.js';
import {viaje} from './kit-viaje.js';
import {kibi} from './kibi.js';

const PI = Math.PI, V3 = (...a) => new T.Vector3(...a);
// p: sitio en escritorio; m: sitio en móvil.
const VENT = [
  {app: 'TextEdit', t: 'Ideas', dibujo: 'ideas', p: [-2.45, 2.05, -.4], m: [-1.35, 2.2, -.3], g: [-.12, .32, .035]},
  {app: 'Vista Previa', t: 'montaña.png', dibujo: 'foto', p: [-1.55, 3.95, -2.6], m: [-1.3, 3.55, -2.4], g: [-.08, .2, -.04]},
  {app: 'Finder', t: 'Documentos', dibujo: 'finder', p: [3.25, 3.35, -2.2], m: [1.35, 3.45, -2], g: [-.08, -.3, .04]},
  {app: 'TextEdit', t: 'Lista de la compra', dibujo: 'lista', p: [3.05, 1.35, -.1], m: [1.35, 2.05, -.2], g: [-.14, -.36, -.035]},
  {app: 'Vista Previa', t: 'plano de casa.pdf', dibujo: 'plano', p: [.75, 3.05, -3.3], m: [.05, 2.85, -3.6], g: [-.06, -.04, .015]},
];
const GRANDE = 1.2, BOCA = V3(0, .66, 0);
const cubica = t => t * t * t, anticipa = t => t * t * (2.6 * t - 1.6), pasa = t => 1 + 2.2 * (t - 1) ** 3 + 1.2 * (t - 1) ** 2;
const fuentes = () => Promise.all([document.fonts.load('700 36px Bricolage'), document.fonts.load('400 36px Bricolage')]).catch(() => {});
const vuelo = {fuera: false};

async function portada() {
  const caja = document.getElementById('escena'), lienzo = caja?.querySelector('canvas'); if (!lienzo) return;
  await fuentes();
  const pulsa = document.getElementById('pulsa'), dice = document.getElementById('dice3d'), seccion = caja.closest('.portada');
  let dentro = false, encima = false, mayus = false, vs, vuelve = 0, onda = 9, alumbra = 0, t0 = 0, sobre = null, camaraRef;
  const hondo = muelle(0), sube = muelle(quieto.matches ? 1 : 0), sacude = muelle(), toca = new T.Raycaster(), raton = new T.Vector2();
  const e = monta(lienzo, {fov: 24, crea({escena, camara, puntero}) {
    camaraRef = camara;
    const todo = new T.Group(); escena.add(todo);
    const sol = new T.DirectionalLight('#fff0e4', 2); sol.position.set(-4, 10, 5); sol.castShadow = true;
    Object.assign(sol.shadow.camera, {left: -11, right: 11, top: 11, bottom: -11, near: 1, far: 30}); sol.shadow.mapSize.set(1024, 1024); sol.shadow.radius = 7; sol.shadow.blurSamples = 16; sol.shadow.bias = -.0005; todo.add(sol, sol.target);
    const contra = new T.DirectionalLight('#ffb7a8', 1.4); contra.position.set(6, 3, -6); todo.add(contra);
    const suelo = new T.Mesh(new T.PlaneGeometry(17, 15), new T.ShadowMaterial({color: '#5a0a06', opacity: .2})); suelo.rotation.x = -PI / 2; suelo.position.y = -.31; suelo.receiveShadow = true; todo.add(suelo);
    const contacto = sombra(T, 7.4, 7.4, '#5a0a06', .5); contacto.rotation.x = -PI / 2; contacto.position.y = -.3; todo.add(contacto);

    const b = new T.Group(); todo.add(b);
    b.add(aro());
    const luz = ranura(); luz.position.y = .02; b.add(luz);
    const cap = tecla(); b.add(cap.g);
    const fondo = new T.Mesh(new T.CircleGeometry(1.7, 96), new T.MeshStandardMaterial({color: '#1c0503', roughness: .7})); fondo.rotation.x = -PI / 2; fondo.position.y = -.28; b.add(fondo);
    const dentroLuz = new T.PointLight('#ff6a4a', 0, 5, 1.6); dentroLuz.position.y = .45; b.add(dentroLuz);

    // Ondas: dos aros finos que corren por el suelo.
    const ondas = [0, 1].map(() => { const m = new T.Mesh(new T.RingGeometry(.965, 1, 160), new T.MeshBasicMaterial({color: '#ffe3d6', transparent: true, depthWrite: false, toneMapped: false, opacity: 0})); m.rotation.x = -PI / 2; m.position.y = -.29; todo.add(m); return m; });

    vs = VENT.map((v, i) => {
      const w = ventana(v); todo.add(w.g);
      return {...v, o: v.g, ...w, i, fuera: false, q: quieto.matches ? 0 : 1, espera: .3 + i * .09, modo: 'succion', casa: V3(), zz: muelle(), giro: muelle(), alza: muelle(), tocada: true};
    });

    let movil = false, W = 1, H = 1;
    const tmp = V3(), a = V3(), c = V3(), mira = V3(0, 1.6, 0); let lejos = 20;
    function mueve(v, dt) {
      v.espera -= dt;
      const meta = v.fuera ? 1 : 0, dur = v.fuera ? (v.modo === 'succion' ? .72 : .6) : .85;
      if (v.espera <= 0) v.q = meta ? Math.min(1, v.q + dt / dur) : Math.max(0, v.q - dt / dur);
      // La onda empuja a cada ventana cuando llega hasta ella.
      const s = v.casa, dist = Math.hypot(s.x, s.z) + .8;
      if (!v.tocada && onda * 9 > dist) { v.tocada = true; if (!v.fuera) { v.zz.v -= 7 - dist; v.giro.v += (s.x < 0 ? 1 : -1) * 1.8; v.alza.v += 2.6; } }
      tira(v.zz, 0, 70, 8, dt); tira(v.giro, 0, 60, 7, dt); tira(v.alza, sobre === v ? .18 : 0, 90, 10, dt);
      const g = v.o, q = v.q;
      tmp.set(s.x, s.y + v.alza.x * .4, s.z + v.zz.x * .35 + v.alza.x);
      let ex = 1, ey = 1, rx = g[0] + v.giro.x * .09 - puntero.y * .05, ry = g[1] + v.giro.x * .12 + puntero.x * .09, rz = g[2];
      if (q > 0 && v.modo === 'succion') {
        // Sale: toma impulso, sube en arco y cae dentro del botón. Vuelve: sale disparada y se asienta.
        const k = v.fuera ? limita(anticipa(q), -.12, 1) : 1 - pasa(1 - q), kk = limita(k);
        a.copy(tmp).lerp(c.set(s.x * .25, Math.max(3.4, s.y + .6), .4), k); c.set(s.x * .25, Math.max(3.4, s.y + .6), .4).lerp(BOCA, k); tmp.copy(a).lerp(c, k);
        rx = mezcla(rx, -PI / 2, suave(kk)); ry = mezcla(ry, 0, kk); rz += kk * kk * (s.x < 0 ? -1.4 : 1.4);
        const n = 1 - .97 * cubica(kk); ex = n; ey = n * (1 + Math.sin(kk * PI) * .14);
      } else if (q > 0) {
        // Con Mayús: se abate sobre su canto inferior, sin ir a ningún sitio.
        const k = v.fuera ? suave(q) : 1 - pasa(1 - q), giro = k * 1.5;
        rx -= giro; tmp.y += -.82 * (1 - Math.cos(giro)) - cubica(limita(k)) * .9; tmp.z -= .82 * Math.sin(giro);
        const n = 1 - cubica(limita(q * 1.15 - .15)); ex = mezcla(1, .9, limita(k)) * Math.max(.001, n); ey = Math.max(.001, n);
      }
      const t = movil ? .92 : 1;
      v.g.position.copy(tmp); v.g.rotation.set(rx, ry, rz); v.g.scale.set(ex * t, ey * t, ex * t); v.g.visible = q < .995;
    }

    const paso = dt => {
      // Recorrido: primero resistencia (un cuarto) y después el tope. Al soltar, rebote.
      const meta = dentro ? (performance.now() - t0 > 60 || quieto.matches ? 1 : .28) : encima ? .07 : 0;
      tira(hondo, meta, dentro ? 900 : 520, dentro ? 36 : 15, dt);
      tira(sube, 1, 110, 13, dt); tira(sacude, 0, 160, 11, dt);
      alumbra = Math.max(0, alumbra - dt * 1.7); onda += dt;
      const h = Math.min(1.12, hondo.x), brasa = Math.max(0, h) * .75 + alumbra * alumbra;
      cap.g.position.y = .2 - h * .3; cap.g.visible = !vuelo.fuera;
      cap.laca.emissiveIntensity = .1 + (encima ? .12 : 0) + brasa;
      luz.material.color.set(mayus ? '#fff1dc' : '#ff7a58').multiplyScalar(.55 + brasa * 1.1 + (mayus ? .5 : 0));
      dentroLuz.color.set(mayus ? '#ffe2bd' : '#ff6a4a'); dentroLuz.intensity = 1.2 + brasa * 16 + (mayus ? 4 : 0) + (vuelo.fuera ? 5 : 0);
      const s = sube.x; b.position.y = -(1 - s) * .7 - Math.max(0, h) * .02; b.scale.setScalar((.82 + s * .18) * GRANDE); b.rotation.y = -(1 - s) * 1.6;
      ondas.forEach((m, i) => { const u = onda - i * .11, k = limita(u / 1.05); m.scale.setScalar(2.1 + 8 * (1 - (1 - k) ** 2.4)); m.material.opacity = u > 0 && u < 1.05 ? (1 - k) ** 2 * (i ? .35 : .7) : 0; });
      if (vuelve > 0 && (vuelve -= dt) <= 0) abre();
      vs.forEach(v => mueve(v, dt));
      // Cámara de óptica larga; el cursor la orbita muy poco y el golpe la acerca.
      const az = puntero.x * .06, el = .5 - puntero.y * .03, d = lejos - sacude.x * .35;
      camara.position.set(mira.x + Math.sin(az) * Math.cos(el) * d, mira.y + Math.sin(el) * d, mira.z + Math.cos(az) * Math.cos(el) * d); camara.lookAt(mira);
      // El <button> real se coloca encima de la tecla.
      camara.updateMatrixWorld();
      const P = (x, y, z) => { c.set(x, y, z).project(camara); return [(c.x + 1) / 2 * W, (1 - c.y) / 2 * H]; };
      const R = 1.75 * GRANDE, [x0] = P(-R, .5, 0), [x1] = P(R, .5, 0), [, y0] = P(0, .85 * GRANDE, -R), [, y1] = P(0, .3, R);
      const st = pulsa.style; st.left = x0 + 'px'; st.top = y0 + 'px'; st.width = x1 - x0 + 'px'; st.height = y1 - y0 + 'px';
    };
    paso.talla = (w, h) => {
      W = w; H = h; movil = w < 900;
      vs.forEach(v => v.casa.set(...(movil ? v.m : v.p)));
      const tg = Math.tan(12 * PI / 180);
      if (movil) { mira.set(0, 1.85, 0); lejos = Math.max(5.5 / (2 * tg * (w / h)), 7.4 / (2 * tg)); camara.clearViewOffset(); }
      else {
        // El botón queda a la derecha del titular, con las ventanas alrededor.
        lejos = Math.max(7.1, 15.2 / (w / h)) / (2 * tg); mira.set(0, 1.62, 0);
        camara.setViewOffset(w, h, -w * .185, 0, w, h);
      }
      camara.updateProjectionMatrix();
    };
    return paso;
  }});
  if (!e) return;
  const cuenta = k => k === 1 ? 'su ventana' : `sus ${k} ventanas`;
  function abre() { vs.filter(v => v.fuera).forEach((v, i) => { v.fuera = false; v.espera = i * .11; }); vuelve = 0; onda = 0; alumbra = .6; vs.forEach(v => v.tocada = !v.fuera && v.q > 0); dice.textContent = 'Todo abierto otra vez. Pulsa el botón rojo.'; e.refresca(); }
  function accion(sola, elegida) {
    const van = vs.filter(v => !v.fuera); if (!van.length) return abre();
    const una = elegida && !elegida.fuera ? elegida : van[0], app = una.app, prot = app === 'Finder';
    const lista = sola || prot ? [una] : [una, ...van.filter(v => v.app === app && v !== una)];
    lista.forEach((v, i) => { v.fuera = true; v.modo = sola || prot ? 'pliegue' : 'succion'; v.espera = .08 + i * .2; });
    onda = 0; alumbra = 1; sacude.v += 7; vs.forEach(v => v.tocada = v.fuera);
    dice.textContent = prot ? 'Finder está protegido: se cierra solo esa ventana.' : sola ? `Con Mayús se cierra solo «${una.t}». ${app} sigue abierta.` : `${app} ha salido con ${cuenta(lista.length)}.`;
    vuelve = !quieto.matches && vs.every(v => v.fuera) ? 2.2 : 0; e.refresca();
  }
  const conMayus = ev => ev.shiftKey || document.getElementById('mayus')?.getAttribute('aria-pressed') === 'true';
  let suelta = 0;
  const hunde = s => {
    clearTimeout(suelta);
    if (s) { dentro = true; t0 = performance.now(); e.refresca(); return; }
    // Un toque muy corto también hace todo el recorrido.
    suelta = setTimeout(() => { dentro = false; e.refresca(); }, Math.max(0, 140 - (performance.now() - t0)));
  };
  pulsa.addEventListener('pointerdown', () => hunde(true));
  for (const k of ['pointerup', 'pointercancel']) pulsa.addEventListener(k, () => dentro && hunde(false));
  pulsa.addEventListener('pointerenter', ev => { if (ev.pointerType === 'mouse') { encima = true; e.refresca(); } });
  pulsa.addEventListener('pointerleave', () => { encima = false; if (dentro) hunde(false); e.refresca(); });
  pulsa.addEventListener('keydown', ev => { if ((ev.key === 'Enter' || ev.key === ' ') && !ev.repeat) hunde(true); });
  pulsa.addEventListener('keyup', () => dentro && hunde(false));
  pulsa.addEventListener('click', ev => { if (!ev.detail && !dentro) { hunde(true); hunde(false); } accion(conMayus(ev)); });
  for (const k of ['keydown', 'keyup']) addEventListener(k, ev => { if (ev.key === 'Shift') { mayus = k === 'keydown'; e.refresca(); } });
  addEventListener('blur', () => { mayus = false; });
  // Cada ventana tiene su propio botón rojo, como en el Mac.
  const bajo = ev => {
    const r = lienzo.getBoundingClientRect(); raton.set((ev.clientX - r.left) / r.width * 2 - 1, 1 - (ev.clientY - r.top) / r.height * 2);
    toca.setFromCamera(raton, camaraRef);
    const h = toca.intersectObjects(vs.filter(v => !v.fuera).map(v => v.g), true)[0]; if (!h) return {};
    const v = vs.find(v => v.g === h.object.parent), p = v.g.worldToLocal(h.point.clone());
    return {v, rojo: Math.hypot(p.x - v.rojo.position.x, p.y - v.rojo.position.y) < .2};
  };
  seccion.addEventListener('pointermove', ev => {
    const {v, rojo} = ev.target === lienzo ? bajo(ev) : {}; sobre = v || null; lienzo.style.cursor = rojo ? 'pointer' : '';
    vs.forEach(x => { const s = x === v && rojo ? 1.45 : 1; x.rojo.scale.set(s, s, s * .45); }); e.refresca();
  });
  lienzo.addEventListener('click', ev => { const {v, rojo} = bajo(ev); if (!v) return; if (rojo) accion(conMayus(ev), v); else { v.zz.v -= 5; v.giro.v += 2; e.refresca(); } });
  pulsa.hidden = false;
  vuelo.cambia = () => e.refresca();
  viaje(vuelo);
}

// Despiece: al bajar, el botón se abre en las cinco comprobaciones que hace PouchKit.
async function despiece() {
  const sec = document.getElementById('decide'), lienzo = sec?.querySelector('canvas'); if (!lienzo) return;
  await fuentes();
  const pasos = [...sec.querySelectorAll('li')];
  const avance = () => { const r = sec.getBoundingClientRect(); return limita(-r.top / Math.max(1, r.height - innerHeight)); };
  let activo = -1;
  const e = monta(lienzo, {fov: 24, crea({escena, camara, puntero}) {
    const todo = new T.Group(); escena.add(todo);
    const sol = new T.DirectionalLight('#fff0e4', 2.2); sol.position.set(-5, 8, 6); escena.add(sol);
    const contra = new T.DirectionalLight('#ff8a78', 2.4); contra.position.set(6, 1, -5); escena.add(contra);
    const c1 = tecla(), sensor = new T.Group(), l = ranura(); l.position.y = .12; sensor.add(aro(), l);
    const capas = [c1.g, sensor, protegidas(), dial(), base()];
    capas.forEach(c => todo.add(c));
    // Cada capa guarda su color para apagarse cuando no es la que se explica.
    const tintes = capas.map(c => { const l = []; c.traverse(o => o.material && l.push([o.material, o.material.color.clone()])); return l; });
    const junta = [.2, 0, -.3, -.45, -.55];
    const m = capas.map(() => muelle()), sep = muelle(quieto.matches ? 1 : 0);
    let p = 0, lejos = 18;
    const paso = dt => {
      p = quieto.matches ? .5 : acerca(p, avance(), 9, dt);
      const i = quieto.matches ? -1 : Math.min(4, Math.floor(limita((p - .12) / .86) * 5));
      if (i !== activo) { activo = i; pasos.forEach((li, k) => li.classList.toggle('activo', k === i)); }
      tira(sep, quieto.matches ? 1 : suave(p / .16), 80, 14, dt);
      capas.forEach((c, k) => {
        const on = tira(m[k], k === activo ? 1 : 0, 130, 15, dt);
        c.position.set(on * .55 * sep.x, mezcla(junta[k], (2 - k) * 1.32 - .1, sep.x), on * .7 * sep.x); c.scale.setScalar(1 + on * .08);
        const luzca = activo < 0 ? 1 : .38 + limita(on) * .62; if (k !== 1) tintes[k].forEach(([mat, col]) => mat.color.copy(col).multiplyScalar(luzca)); else tintes[k][0][0].color.copy(tintes[k][0][1]).multiplyScalar(luzca);
      });
      c1.laca.emissiveIntensity = .1 + m[0].x * .8;
      l.material.color.set('#ff7a58').multiplyScalar(.5 + m[1].x * 1.2);
      todo.rotation.y = -.5 + p * 1.5 + puntero.x * .12; capas[3].rotation.y = -todo.rotation.y;
      const el = .36 - puntero.y * .05;
      camara.position.set(0, Math.sin(el) * lejos, Math.cos(el) * lejos); camara.lookAt(0, 0, 0);
    };
    paso.talla = (w, h) => { const tg = Math.tan(12 * PI / 180); lejos = Math.max(8.3 / (2 * tg), 5.8 / (2 * tg * (w / h))); };
    return paso;
  }});
  if (!e) return;
  sec.classList.toggle('vivo', !quieto.matches); e.refresca();
  addEventListener('scroll', () => e.refresca(), {passive: true});
  quieto.addEventListener('change', () => { sec.classList.toggle('vivo', !quieto.matches); e.refresca(); });
}

function hamster() {
  const caja = document.getElementById('kibi3d'), lienzo = caja?.querySelector('canvas'); if (!lienzo) return;
  montaKibi(lienzo, {fov: 28, luz: .5, crea({escena, camara, puntero}) {
    const k = kibi({tarjeta: true}); k.position.y = .05; escena.add(k); const l = new T.DirectionalLight('#fff4e4', 1.5); l.position.set(-2, 3, 4); escena.add(l);
    const s = sombra(T, 2.5, .5, '#7a4a1c', .6); s.position.set(0, -1.06, .1); escena.add(s);
    camara.position.set(0, .1, 5.3); camara.lookAt(0, .02, 0);
    return (dt, t) => k.userData.vive(dt, t, puntero.x, puntero.y);
  }});
}
// Sin WebGL no se intenta nada: la página ya está completa.
if (document.createElement('canvas').getContext('webgl2')) { portada(); despiece(); hamster(); }
