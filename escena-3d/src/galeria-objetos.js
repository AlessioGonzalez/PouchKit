// Los seis objetos de «Qué hace cada clic». Cada uno devuelve {g, gesto(dt, s)}:
// s son los segundos desde que llegó al centro y vale -1 mientras espera fuera.
// El rojo es el único que hace salir a la app; en los demás PouchKit no pide nada.
import * as T from 'three';
import {limita, mezcla, suave} from './base.js';
import {muelle, tira} from './kit-estudio.js';
import {aro, ranura, tecla, ventana, redondo, metal, LUCES} from './kit-piezas.js';

const PI = Math.PI, V3 = (...a) => new T.Vector3(...a);
const laca = (color, extra) => new T.MeshPhysicalMaterial({color, roughness: .32, clearcoat: 1, clearcoatRoughness: .08, envMapIntensity: .8, ...extra});
const malla = (geo, mat, x = 0, y = 0, z = 0) => { const m = new T.Mesh(geo, mat); m.position.set(x, y, z); m.castShadow = m.receiveShadow = true; return m; };
// Placa de canto redondeado, centrada en su grosor.
function placa(w, h, r, fondo, canto = .06) {
  const g = new T.ExtrudeGeometry(redondo(w - 2 * canto, h - 2 * canto, r), {depth: fondo - 2 * canto, bevelThickness: canto, bevelSize: canto, bevelSegments: 6, curveSegments: 16});
  g.translate(0, 0, canto - fondo / 2); return g;
}
const forma = p => new T.Shape(p.map(q => new T.Vector2(...q)));
const saca = (s, fondo, canto, borde = canto) => new T.ExtrudeGeometry(s, {depth: fondo, bevelThickness: canto, bevelSize: borde, bevelSegments: 5, curveSegments: 16});

// Cuerpo de tecla: anillos cuadrados de esquina redonda, de abajo arriba, con la cara cóncava.
function capuchon(anillos, n = 14) {
  const pos = [], idx = [], por = 4 * (n + 1);
  for (const [s, r, y] of anillos) for (let q = 0; q < 4; q++) for (let i = 0; i <= n; i++) {
    const a = (q + i / n) * PI / 2, cx = (q === 0 || q === 3 ? 1 : -1) * (s - r), cz = (q < 2 ? 1 : -1) * (s - r);
    pos.push(cx + Math.cos(a) * r, y, cz + Math.sin(a) * r);
  }
  for (let k = 0; k < anillos.length - 1; k++) for (let i = 0; i < por; i++) { const a = k * por + i, b = k * por + (i + 1) % por; idx.push(a, a + por, b, b, a + por, b + por); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals(); return g;
}
const perfilTecla = (s, h) => [[s, .34, 0], [s, .34, .06], [s * .97, .36, .3], [s * .84, .42, h - .16], [s * .82, .42, h - .05], [s * .785, .42, h], [s * .74, .4, h - .012], [s * .5, .36, h - .07], [s * .25, .2, h - .1], [1e-5, 1e-6, h - .105]];

// Ventanas que acompañan: succión hacia un punto o pliegue sobre su canto inferior.
function hoja(v, x, y, z, ry, k = .92) {
  const w = ventana(v), casa = V3(x, y, z), tmp = V3(), arco = V3();
  const pon = (vuelo, pliegue, boca, brinco = 0) => {
    const q = suave(vuelo), giro = pliegue * 1.5; tmp.copy(casa); let e = k;
    if (vuelo > 0) { arco.set(x * .35, y + .8, z * .3); tmp.lerp(arco, q).lerp(boca, q * q); e *= 1 - .97 * q ** 3; }
    if (pliegue > 0) { tmp.y -= .75 * (1 - Math.cos(giro)) + pliegue ** 3 * .8; e *= Math.max(.001, 1 - limita(pliegue * 1.2 - .2) ** 3); }
    w.g.position.copy(tmp); w.g.position.y += brinco; w.g.rotation.set(-.06 - q * 1.4 - giro, ry * (1 - q), -ry * .25 + q * q * (x < 0 ? -1 : 1)); w.g.scale.setScalar(e); w.g.visible = vuelo < .99 && pliegue < .99;
  };
  return {...w, pon};
}
// El botón de la portada, completo.
function boton() {
  const g = new T.Group(), luz = ranura(), c = tecla(); luz.position.y = .02;
  const fondo = malla(new T.CircleGeometry(1.7, 96), new T.MeshStandardMaterial({color: '#1c0503', roughness: .7}), 0, -.28); fondo.rotation.x = -PI / 2;
  g.add(aro(), luz, c.g, fondo);
  const m = muelle();
  return {g, hunde(meta, brasa, dt) { const h = Math.min(1.12, tira(m, meta, meta ? 700 : 420, meta ? 34 : 14, dt)); c.g.position.y = .2 - h * .34; c.laca.emissiveIntensity = .1 + Math.max(0, h) * .75 * brasa; luz.material.color.set('#ff7a58').multiplyScalar(.5 + Math.max(0, h) * 1.4 * brasa); }};
}

function rojo() {
  const g = new T.Group(), b = boton(), eje = new T.Group(); eje.add(b.g); eje.rotation.x = .66; eje.position.y = -.55; g.add(eje);
  const vs = [hoja({t: 'Ideas', dibujo: 'ideas'}, -1.75, 1.72, -1.3, .3), hoja({t: 'Lista de la compra', dibujo: 'lista'}, 1.75, 1.98, -1.9, -.34)];
  vs.forEach(v => g.add(v.g)); const boca = V3(0, -.1, .3), golpe = muelle();
  return {g, gesto(dt, s) {
    const abajo = s > .75 && s < 1.15; b.hunde(abajo ? 1 : 0, 1, dt); if (abajo && s - dt <= .75) golpe.v -= 3;
    tira(golpe, 0, 120, 10, dt); eje.position.y = -.55 + golpe.x * .3;
    vs.forEach((v, i) => v.pon(limita((s - .92 - i * .18) / .8), 0, boca));
  }};
}

function mayus() {
  const g = new T.Group(), eje = new T.Group(), cap = new T.Group(); eje.rotation.x = .78; eje.position.y = -.5; g.add(eje);
  const marco = malla(capuchon([[2.2, .62, -.42], [2.26, .62, -.36], [2.26, .62, -.04], [2.2, .62, .04], [1.98, .5, .04], [1.94, .48, -.02], [1.94, .48, -.3], [.01, .005, -.3]]), metal('#b4948a', .27, {clearcoat: .6, clearcoatRoughness: .2, side: T.DoubleSide}));
  const filo = new T.Mesh(capuchon([[1.93, .47, -.1], [1.7, .4, -.1]]), new T.MeshBasicMaterial({color: '#ff8a70', toneMapped: false, side: T.DoubleSide}));
  const cuerpo = malla(capuchon(perfilTecla(1.84, 1.35)), laca('#3a2116', {side: T.DoubleSide, roughness: .42}));
  const flecha = forma([[0, 1], [.95, .05], [.48, .05], [.48, -.7], [-.48, -.7], [-.48, .05], [-.95, .05]]);
  flecha.holes.push(new T.Path([[0, .774], [.564, .21], [.32, .21], [.32, -.54], [-.32, -.54], [-.32, .21], [-.564, .21]].map(p => new T.Vector2(...p))));
  const brilla = new T.MeshStandardMaterial({color: '#FCE8CC', roughness: .4, emissive: '#ffb27a', emissiveIntensity: 0});
  const signo = malla(saca(flecha, .02, .02), brilla, 0, 1.235, .08); signo.rotation.x = -PI / 2; signo.scale.set(.92, .92, 1);
  cap.add(cuerpo, signo); eje.add(marco, filo, cap);
  const vs = [hoja({t: 'plano de casa.pdf', dibujo: 'plano'}, -1.7, 2.02, -1.5, .3, .9), hoja({t: 'montaña.png', dibujo: 'foto'}, 1.75, 1.8, -2, -.32, .9)]; vs.forEach(v => g.add(v.g));
  const m = muelle(), brinco = muelle();
  return {g, gesto(dt, s) {
    // La tecla se queda pulsada: macOS cierra una sola ventana y la otra sigue.
    const h = tira(m, s > .7 ? 1 : 0, 420, 20, dt); cap.position.y = -h * .42; brilla.emissiveIntensity = Math.max(0, h) * .8; filo.material.color.set('#ff8a60').multiplyScalar(.35 + Math.max(0, h) * .9);
    if (s > 1.35 && s - dt <= 1.35) brinco.v += 1.6; tira(brinco, 0, 90, 8, dt);
    vs[0].pon(0, limita((s - 1.3) / .75)); vs[1].pon(0, 0, null, brinco.x);
  }};
}

const PUNTERO = [[0, 0], [0, -2.9], [.68, -2.27], [1.14, -3.3], [1.62, -3.08], [1.17, -2.08], [2.08, -2.02]];
function puntero() {
  const g = new T.Group(), s = forma(PUNTERO);
  g.add(malla(saca(s, .34, .1, .15), laca('#241009')), malla(saca(s, .06, .05, .01), laca('#FCE8CC', {roughness: .4}), 0, 0, .42)); return g;
}
function fuera() {
  const g = new T.Group(), b = boton(), eje = new T.Group(); eje.add(b.g); eje.rotation.x = .82; eje.scale.setScalar(.86); eje.position.set(-.75, .35, -.8); g.add(eje);
  const c = puntero(); g.add(c); const x = muelle(), pulsa = muelle(), gira = muelle();
  return {g, gesto(dt, s) {
    // Pulsa, arrastra sin soltar y suelta fuera: la tecla vuelve apagada.
    const dentro = s < 1.25; b.hunde(s > .6 && dentro ? 1 : 0, .22, dt); tira(pulsa, s > .55 && s < 1.75 ? 1 : 0, 300, 20, dt);
    tira(x, dentro ? 0 : 1, 34, 7.5, dt); tira(gira, -x.v * .07, 80, 9, dt);
    c.position.set(mezcla(-.62, 1.02, x.x), mezcla(.55, .95, x.x) + Math.sin(limita(x.x) * PI) * .7, mezcla(.75, 1.1, x.x) - pulsa.x * .28);
    c.rotation.set(-.3 + pulsa.x * .08, -.38, .1 + gira.x);
  }};
}

function candado() {
  const g = new T.Group(), v = hoja({t: 'montaña.png', dibujo: 'foto'}, -.35, .5, -.75, .2, 1.78); g.add(v.g);
  const c = new T.Group(); c.position.set(.72, -.95, .95); c.rotation.set(-.04, -.34, .03); g.add(c);
  c.add(malla(placa(2.7, 2.15, .42, 1.05, .16), laca('#2f1a10', {roughness: .36})), malla(placa(2.3, 1.75, .3, .1, .04), metal('#a07c6c', .32), 0, 0, .53));
  const ojo = new T.Shape(); ojo.absarc(0, .16, .24, -PI * .3, PI * 1.3); ojo.lineTo(-.22, -.46); ojo.lineTo(.22, -.46); ojo.closePath();
  const brasa = new T.MeshStandardMaterial({color: '#1d0a05', roughness: .5, emissive: '#ff5a3c', emissiveIntensity: 1}); c.add(malla(saca(ojo, .02, .015), brasa, 0, 0, .57));
  class Asa extends T.Curve { getPoint(t, p = V3()) { const L = 1.15, R = .82, tot = 2 * L + PI * R, d = t * tot; if (d < L) return p.set(-R, d - L, 0); if (d > tot - L) return p.set(R, tot - L - d, 0); const a = PI - (d - L) / R; return p.set(Math.cos(a) * R, Math.sin(a) * R, 0); } }
  const asa = malla(new T.TubeGeometry(new Asa(), 90, .21, 24), metal('#e9ddd5', .2)); c.add(asa);
  for (const x of [-.82, .82]) { const b = malla(new T.TorusGeometry(.25, .07, 12, 32), metal('#a07c6c', .3), x, 1.07); b.rotation.x = PI / 2; c.add(b); }
  const cae = muelle(1), tiembla = muelle(), rojoV = v.rojo.material, encendido = new T.Color(LUCES[0]), apagado = new T.Color('#8c6f60');
  return {g, gesto(dt, s) {
    // El arco cae y encaja: esa app queda fuera de la regla y su botón rojo deja de pedir la salida.
    if (s < 0) { cae.x = 1; cae.v = 0; }
    const y = tira(cae, s > .7 ? 0 : 1, 260, 13, dt), cerrado = s > .88; if (cerrado && s - dt <= .88) tiembla.v += 5;
    asa.position.y = 1.5 + Math.max(-.05, y) * .62; asa.rotation.y = limita(y) * .55; tira(tiembla, 0, 210, 10, dt);
    c.position.y = -.95 - tiembla.x * .3; c.rotation.z = .03 + tiembla.x * .12; v.pon(0, 0, null, -tiembla.x * .12);
    brasa.emissiveIntensity = mezcla(brasa.emissiveIntensity, cerrado ? .04 : 1, 1 - Math.exp(-9 * dt)); const l = limita(brasa.emissiveIntensity); rojoV.color.lerpColors(encendido, apagado, 1 - l); rojoV.emissiveIntensity = .35 * l;
  }};
}

const CARPETA = [[-.5, -.36], [.5, -.36], [.5, .27], [.02, .27], [-.08, .39], [-.5, .39]];
function carpeta(color = '#F2B06A') {
  const g = new T.Group(); g.add(malla(saca(forma(CARPETA), .06, .035), laca(new T.Color(color).multiplyScalar(.72))));
  const f = malla(placa(1.08, .7, .07, .1, .035), laca(color), 0, -.055, .17); f.rotation.x = .1; g.add(f); return g;
}
function archivos() {
  const g = new T.Group(), w = new T.Group(); g.add(w); const W = 4.7, H = 3.35;
  w.add(malla(placa(W, H, .3, .42, .1), laca('#efdcc4', {roughness: .42})), malla(placa(W - .2, H - .78, .16, .1, .03), laca('#fff6ea', {roughness: .55, clearcoat: .3}), 0, -.27, .19), malla(placa(1.12, H - .98, .12, .08, .03), laca('#e9d3ba', {roughness: .5, clearcoat: .3}), -W / 2 + .78, -.27, .26));
  LUCES.forEach((c, i) => w.add(malla(new T.SphereGeometry(.12, 32, 20), laca(c, {emissive: c, emissiveIntensity: .25}), -W / 2 + .42 + i * .36, H / 2 - .33, .24)));
  [.78, .55, .7, .48].forEach((l, i) => w.add(malla(placa(l, .13, .06, .07, .02), laca('#7a5138', {roughness: .5}), -W / 2 + .4 + l / 2, .52 - i * .42, .33)));
  const cs = [0, 1, 2, 3, 4, 5].map(i => { const c = carpeta(); c.position.set(-.5 + (i % 3) * 1.12, i < 3 ? .32 : -.82, .34); c.scale.setScalar(.84); w.add(c); return {c, m: muelle(), y: c.position.y}; });
  // La petición de salir es una bola roja: choca y se vuelve.
  const bola = malla(new T.SphereGeometry(.42, 48, 32), laca('#d4150c')); g.add(bola); const golpe = muelle(), T0 = 1.05;
  return {g, gesto(dt, s) {
    if (s > T0 && s - dt <= T0) { golpe.v += 3.4; cs.forEach(({m}, i) => { m.v += 3 + (i % 3) * .8 + (i > 2 ? 1 : 0); }); }
    tira(golpe, 0, 80, 7, dt); w.position.z = -golpe.x * .8; w.rotation.set(-.1 - golpe.x * .2, -.3 + golpe.x * .55, golpe.x * .06);
    cs.forEach(({c, m, y}) => { tira(m, 0, 150, 9, dt); c.position.z = .34 + Math.abs(m.x) * 1.3; c.position.y = y + m.x * .25; c.rotation.x = m.x * .7; });
    const a = limita((s - .35) / (T0 - .35)), r = Math.max(0, s - T0);
    if (!r) bola.position.set(mezcla(4.6, 1.3, a), mezcla(-2.4, .1, a) + Math.sin(a * PI) * .7, mezcla(6, .85, a)); else bola.position.set(1.3 + r * 3.6, .1 + r * 2.6 - r * r * 5.2, .85 + r * 2.4);
    bola.visible = s > .35 && r < 1.6; bola.scale.setScalar(1 - (r ? Math.max(0, .12 - r) * 2 : 0));
  }};
}

function pausa() {
  const g = new T.Group(), geo = placa(1.42, 4.1, .34, 1.35, .2), mat = laca('#EBA45E', {roughness: .28});
  const bs = [-1.02, 1.02].map(x => { const m = malla(geo, mat, x); g.add(m); return {m, x, c: muelle(1)}; }); g.rotation.order = 'YXZ';
  const b = boton(); b.g.scale.setScalar(.34); b.g.rotation.x = .62; b.g.position.set(2.5, -1.55, 1.5); g.add(b.g); const tiembla = muelle();
  return {g, gesto(dt, s) {
    bs.forEach(({m, x, c}, i) => {
      if (s < 0) { c.x = 1; c.v = 0; }
      // Caída con peso: acelera, toca y rebota poco.
      if (s > .3 + i * .22) { c.v -= 26 * dt; c.x += c.v * dt; if (c.x < 0) { if (c.v < -1.2) tiembla.v += 1.8; c.x = 0; c.v *= -.2; if (Math.abs(c.v) < .5) c.v = 0; } }
      m.position.y = c.x * 1.9; m.rotation.z = c.x * (i ? -.16 : .16); m.position.x = x * (1 + c.x * .3);
    });
    tira(tiembla, 0, 190, 10, dt); g.position.y = -tiembla.x * .35; g.rotation.set(.12, -.48 + Math.max(0, tiembla.x) * .1, 0);
    // Con todo en pausa el botón se hunde, pero no enciende nada.
    b.hunde((s > 1.3 && s < 1.6) || (s > 1.85 && s < 2.15) ? 1 : 0, 0, dt);
  }};
}
export const OBJETOS = {rojo, mayus, fuera, excluida: candado, finder: archivos, pausa};

// Piezas sueltas que flotan alrededor: cada mundo, las suyas.
const cruceta = () => { const a = .14, l = .5; return saca(forma([[a, a], [l, a], [l, -a], [a, -a], [a, -l], [-a, -l], [-a, -a], [-l, -a], [-l, a], [-a, a], [-a, l], [a, l]]), .12, .05); };
const m1 = (geo, c, extra) => new T.Mesh(geo, laca(c, extra));
export const PIEZAS = {
  rojo: () => [m1(new T.SphereGeometry(.42, 40, 28), '#d4150c'), m1(cruceta(), '#2e0503'), m1(new T.SphereGeometry(.42, 40, 28), '#ffd9cf')],
  mayus: () => ['#FF5F57', '#3a2116', '#EBA45E'].map(c => m1(capuchon(perfilTecla(.5, .5).map(([s, r, y]) => [s, Math.min(r * .4, s * .5), y]), 8), c, {side: T.DoubleSide})),
  fuera: () => [m1(new T.TorusGeometry(.36, .12, 20, 48), '#FF5F57'), m1(saca(forma(PUNTERO.map(([x, y]) => [x * .24 - .2, y * .24 + .4])), .08, .04), '#FCE8CC'), m1(new T.TorusGeometry(.36, .12, 20, 48), '#e0a08c')],
  excluida: () => ['#2f1a10', '#fff0d8', '#d4150c'].map((c, i) => m1(i === 1 ? new T.TorusGeometry(.34, .13, 20, 48) : new T.CapsuleGeometry(.2, .5, 10, 28), c)),
  finder: () => [carpeta(), m1(placa(.72, .92, .1, .1, .04), '#fff6ea'), carpeta('#FF5F57')],
  pausa: () => ['#FF5F57', '#EBA45E', '#a8583a'].map(c => m1(placa(.3, .95, .1, .3, .06), c)),
};
