// Las piezas del botón rojo y las ventanas. Las usan la portada, el viaje y el despiece.
import * as T from 'three';
import {textura} from './base.js';

const V = (x, y) => new T.Vector2(x, y);
const torno = (puntos, mat, seg = 128) => { const m = new T.Mesh(new T.LatheGeometry(puntos.map(p => V(...p)), seg), mat); m.castShadow = m.receiveShadow = true; return m; };
// Canto redondeado de un perfil de torno.
const arco = (cx, cy, r, a0, a1, n = 8) => Array.from({length: n + 1}, (_, i) => { const a = a0 + (a1 - a0) * i / n; return [cx + Math.cos(a) * r, cy + Math.sin(a) * r]; });
const PI = Math.PI;

// Cepillado concéntrico: la rugosidad cambia por anillos.
function cepillado() {
  const t = textura(T, 4, 512, (g, w, h) => { let s = 7; for (let y = 0; y < h; y++) { s = s * 16807 % 2147483647; const v = 150 + s % 105; g.fillStyle = `rgb(${v},${v},${v})`; g.fillRect(0, y, w, 1); } });
  t.colorSpace = T.NoColorSpace; return t;
}
let grano; export const metal = (color, roughness = .34, extra) => new T.MeshPhysicalMaterial({color, metalness: 1, roughness, roughnessMap: grano ||= cepillado(), ...extra});

// Aro de aluminio anodizado, biselado.
export function aro() {
  return torno([[1.69, -.3], [2.18, -.3], ...arco(2.1, .2, .08, 0, PI / 2), ...arco(1.82, .2, .08, PI / 2, PI), [1.69, .12], [1.69, -.3]], metal('#b4948a', .27, {clearcoat: .6, clearcoatRoughness: .2}));
}
// La luz que asoma por la ranura, entre el aro y la tecla.
export function ranura() {
  const m = new T.Mesh(new T.TorusGeometry(1.615, .055, 12, 128), new T.MeshBasicMaterial({color: '#ff8a70', toneMapped: false}));
  m.rotation.x = PI / 2; return m;
}
function cruz() {
  const a = .1, l = .6, s = new T.Shape();
  s.moveTo(a, a); s.lineTo(l, a); s.absarc(l, 0, a, PI / 2, -PI / 2, true); s.lineTo(a, -a); s.lineTo(a, -l); s.absarc(0, -l, a, 0, PI, true); s.lineTo(-a, -a); s.lineTo(-l, -a); s.absarc(-l, 0, a, -PI / 2, PI / 2, true); s.lineTo(-a, a); s.lineTo(-a, l); s.absarc(0, l, a, PI, 0, true); s.lineTo(a, a);
  const g = new T.ExtrudeGeometry(s, {depth: .012, bevelThickness: .022, bevelSize: .022, bevelSegments: 3, curveSegments: 16}); g.rotateX(-PI / 2); return g;
}
// La tecla: laca roja sobre un cuerpo que se enciende por dentro (emisivo en degradado).
export function tecla() {
  const g = new T.Group();
  const brillo = textura(T, 4, 256, (c, w, h) => { const d = c.createLinearGradient(0, h, 0, 0); d.addColorStop(0, '#ff3a20'); d.addColorStop(.45, '#ff6a40'); d.addColorStop(.62, '#8a1206'); d.addColorStop(1, '#3a0502'); c.fillStyle = d; c.fillRect(0, 0, w, h); });
  const laca = new T.MeshPhysicalMaterial({color: '#d4150c', roughness: .3, clearcoat: 1, clearcoatRoughness: .07, envMapIntensity: .7, emissive: '#ffffff', emissiveMap: brillo, emissiveIntensity: .12});
  const lado = Array.from({length: 7}, (_, i) => [1.54, -.42 + i * .13]);
  const tapa = Array.from({length: 9}, (_, i) => { const r = 1.3 * (1 - i / 8); return [r, .66 + .14 * (1 - (r / 1.3) ** 2)]; });
  g.add(torno([[0, -.42], ...lado, ...arco(1.3, .42, .24, 0, PI / 2, 14), ...tapa.slice(1)], laca));
  const x = new T.Mesh(cruz(), new T.MeshPhysicalMaterial({color: '#2e0503', roughness: .42, clearcoat: .5, envMapIntensity: .28}));
  x.position.y = .776; x.rotation.y = PI / 4; x.castShadow = true; g.add(x);
  return {g, laca, x};
}
// Los cinco programas protegidos: un pasador por cada uno.
export function protegidas() {
  const g = new T.Group(); g.add(torno([[0, -.09], [1.62, -.09], ...arco(1.62, 0, .09, -PI / 2, PI / 2), [0, .09]], metal('#d8b7a6', .38)));
  for (let i = 0; i < 5; i++) { const a = i / 5 * PI * 2; const p = new T.Mesh(new T.CylinderGeometry(.2, .2, .2, 32), metal('#2b1a10', .25)); p.position.set(Math.cos(a) * 1.15, .16, Math.sin(a) * 1.15); p.castShadow = true; g.add(p); }
  return g;
}
// El dial de la regla: tres muescas, una por regla; la aguja marca «Salir de la app».
export function dial() {
  const g = new T.Group(); g.add(torno([[0, -.13], [1.8, -.13], ...arco(1.8, -.05, .08, -PI / 2, 0), ...arco(1.8, .05, .08, 0, PI / 2), [0, .13]], metal('#8c6a5e', .3)));
  const t = textura(T, 1024, 1024, (c, w) => {
    c.translate(w / 2, w / 2); c.textAlign = 'center'; c.textBaseline = 'middle'; c.font = '700 104px Bricolage, sans-serif';
    ['Habitual', 'Salir', 'Última'].forEach((n, i) => { c.save(); c.rotate((1 - i) * 1.15); c.fillStyle = i === 1 ? '#ffffff' : '#FCE8CC'; c.fillText(n, 0, w * .33); c.fillRect(-5, w * .22, 10, 46); c.restore(); });
    c.strokeStyle = '#FF5F57'; c.lineWidth = 26; c.lineCap = 'round'; c.beginPath(); c.moveTo(0, 0); c.lineTo(0, w * .17); c.stroke(); c.fillStyle = '#FF5F57'; c.beginPath(); c.arc(0, 0, 44, 0, 7); c.fill();
  });
  const cara = new T.Mesh(new T.CircleGeometry(1.72, 96), new T.MeshStandardMaterial({map: t, transparent: true, roughness: .5, emissive: '#fff', emissiveMap: t, emissiveIntensity: .5}));
  cara.rotation.x = -PI / 2; cara.position.y = .133; g.add(cara);
  return g;
}
// Base con el muelle que devuelve la tecla.
export function base() {
  const g = new T.Group(); g.add(torno([[0, -.42], [2.05, -.42], ...arco(2.12, -.36, .06, -PI / 2, 0), ...arco(2.12, -.2, .06, 0, PI / 2), [1.5, -.14], [1.42, -.26], [0, -.26]], metal('#4a302a', .34)));
  class Helice extends T.Curve { getPoint(u, p = new T.Vector3()) { const a = u * PI * 2 * 4.5; return p.set(Math.cos(a) * .85, -.2 + u * .72, Math.sin(a) * .85); } }
  const m = new T.Mesh(new T.TubeGeometry(new Helice(), 320, .075, 12), metal('#f1ddd2', .2)); m.castShadow = true; g.add(m);
  return g;
}

// ---------- Ventanas ----------
export const ANCHO = 2.4, ALTO = 1.65;
export function redondo(w, h, r) {
  const s = new T.Shape(), a = w / 2, b = h / 2;
  s.moveTo(-a + r, -b); s.lineTo(a - r, -b); s.quadraticCurveTo(a, -b, a, -b + r); s.lineTo(a, b - r); s.quadraticCurveTo(a, b, a - r, b); s.lineTo(-a + r, b); s.quadraticCurveTo(-a, b, -a, b - r); s.lineTo(-a, -b + r); s.quadraticCurveTo(-a, -b, -a + r, -b);
  return s;
}
const letra = (g, px, peso = 400, color = '#2B1A10') => { g.font = `${peso} ${px}px Bricolage, sans-serif`; g.fillStyle = color; };
const caja = (g, x, y, w, h, r, c) => { g.fillStyle = c; g.beginPath(); g.roundRect(x, y, w, h, r); g.fill(); };
const PINTA = {
  ideas(g) {
    letra(g, 54, 700); g.fillText('Ideas', 56, 176);
    letra(g, 42); ['Cerrar la ventana no', 'siempre cierra la app.'].forEach((l, i) => g.fillText(l, 56, 280 + i * 66));
    letra(g, 34, 400, '#6b5a50'); ['Probar PouchKit con', 'documentos vacíos.'].forEach((l, i) => g.fillText(l, 56, 470 + i * 52));
    g.fillStyle = '#FF5F57'; g.fillRect(445, 498, 5, 46);
  },
  lista(g) {
    ['Pan', 'Tomates', 'Aceite', 'Pipas para Kibi'].forEach((l, i) => { const y = 168 + i * 116; g.strokeStyle = '#cdbcae'; g.lineWidth = 4; g.beginPath(); g.arc(82, y, 24, 0, 7); g.stroke(); if (i < 2) { g.fillStyle = '#FF5F57'; g.beginPath(); g.arc(82, y, 14, 0, 7); g.fill(); } letra(g, 44, 400, i < 2 ? '#8a776b' : '#2B1A10'); g.fillText(l, 134, y + 2); g.fillStyle = '#eee3d8'; g.fillRect(134, y + 56, 780, 2); });
  },
  foto(g, w, h) {
    const d = g.createLinearGradient(0, 96, 0, h); d.addColorStop(0, '#f6b48c'); d.addColorStop(.55, '#f7dcc0'); d.addColorStop(1, '#e9e2d2'); g.fillStyle = d; g.fillRect(0, 96, w, h - 96);
    g.fillStyle = '#fff3e0'; g.beginPath(); g.arc(690, 270, 66, 0, 7); g.fill();
    const monte = (c, p) => { g.fillStyle = c; g.beginPath(); g.moveTo(0, h); p.forEach(q => g.lineTo(...q)); g.lineTo(w, h); g.fill(); };
    monte('#b98d8f', [[0, 450], [170, 340], [300, 400], [520, 250], [700, 420], [830, 360], [960, 430]]);
    monte('#6f6a78', [[0, 540], [240, 370], [360, 470], [470, 430], [660, 560], [820, 450], [960, 540]]);
    monte('#2f4a48', [[0, 560], [150, 510], [380, 600], [640, 540], [960, 610]]);
    g.fillStyle = '#fff6ee'; g.beginPath(); g.moveTo(520, 250); g.lineTo(567, 297); g.lineTo(535, 290); g.lineTo(515, 312); g.lineTo(497, 285); g.lineTo(470, 289); g.fill();
  },
  plano(g, w, h) {
    g.fillStyle = '#e9e4de'; g.fillRect(0, 96, w, h - 96); caja(g, 110, 130, 740, 500, 4, '#fff');
    g.strokeStyle = '#2B1A10'; g.lineWidth = 12; g.strokeRect(180, 190, 600, 360); g.lineWidth = 6;
    g.beginPath(); [[480, 190, 480, 340], [480, 420, 480, 550], [180, 380, 300, 380], [380, 380, 480, 380], [620, 190, 620, 300], [620, 300, 780, 300]].forEach(([a, b, c, d]) => { g.moveTo(a, b); g.lineTo(c, d); }); g.stroke();
    g.lineWidth = 2; g.beginPath(); g.arc(300, 380, 80, 0, PI / 2); g.moveTo(300, 380); g.lineTo(300, 460); g.stroke();
    letra(g, 30, 700, '#6b5a50'); g.textAlign = 'center'; [['Salón', 330, 285], ['Cocina', 330, 480], ['Baño', 700, 245], ['Dormitorio', 630, 440]].forEach(([t, x, y]) => g.fillText(t, x, y)); g.textAlign = 'left';
  },
  finder(g, w, h) {
    g.fillStyle = '#f1ebe6'; g.fillRect(0, 96, 250, h - 96);
    ['Recientes', 'Escritorio', 'Documentos', 'Descargas'].forEach((l, i) => { if (i === 2) caja(g, 18, 128 + i * 70, 214, 56, 12, '#e0d5cc'); letra(g, 32, i === 2 ? 700 : 400); g.fillText(l, 34, 157 + i * 70); });
    [['Facturas', 400, 180], ['Fotos', 620, 180], ['Recetas', 840, 180], ['Viaje', 400, 400]].forEach(([t, x, y]) => { caja(g, x - 70, y - 4, 64, 36, 8, '#5b86b5'); caja(g, x - 70, y + 14, 140, 100, 12, '#7ba6d4'); letra(g, 32); g.textAlign = 'center'; g.fillText(t, x, y + 146); g.textAlign = 'left'; });
  },
};
export const LUCES = ['#FF5F57', '#FEBC2E', '#28C840'];
export function ventana(v) {
  const g = new T.Group(), w = ANCHO, h = ALTO, E = .035;
  const geo = new T.ExtrudeGeometry(redondo(w - 2 * E, h - 2 * E, .1), {depth: .06, bevelThickness: E, bevelSize: E, bevelSegments: 4, curveSegments: 10});
  geo.translate(0, 0, -.06 - E);
  const cuerpo = new T.Mesh(geo, metal('#e9ddd5', .26)); cuerpo.castShadow = true; g.add(cuerpo);
  const plano = new T.ShapeGeometry(redondo(w - .05, h - .05, .1), 10), uv = plano.attributes.uv, pos = plano.attributes.position;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, pos.getX(i) / w + .5, pos.getY(i) / h + .5);
  const map = textura(T, 960, 660, (c, W, H) => {
    c.textBaseline = 'middle'; c.fillStyle = '#fff'; c.fillRect(0, 0, W, H);
    PINTA[v.dibujo](c, W, H);
    const d = c.createLinearGradient(0, 0, 0, 96); d.addColorStop(0, '#f8f2ed'); d.addColorStop(1, '#eee5de'); c.fillStyle = d; c.fillRect(0, 0, W, 96); c.fillStyle = '#d9ccc2'; c.fillRect(0, 95, W, 2);
    LUCES.forEach((col, i) => { c.fillStyle = col; c.beginPath(); c.arc(52 + i * 58, 48, 20, 0, 7); c.fill(); });
    letra(c, 36, 700); c.textAlign = 'center'; c.fillText(v.t, W / 2 + 60, 50); c.textAlign = 'left';
  });
  const cara = new T.Mesh(plano, new T.MeshBasicMaterial({map, toneMapped: false})); cara.position.z = .002; g.add(cara);
  // Un vidrio que solo suma reflejos: el texto conserva su contraste.
  const vidrio = new T.Mesh(plano, new T.MeshPhysicalMaterial({color: '#000', roughness: .1, envMapIntensity: .12, blending: T.AdditiveBlending, transparent: true, depthWrite: false})); vidrio.position.z = .004; g.add(vidrio);
  const luces = LUCES.map((col, i) => { const m = new T.Mesh(new T.SphereGeometry(.052, 24, 16), new T.MeshPhysicalMaterial({color: col, roughness: .2, clearcoat: 1, emissive: col, emissiveIntensity: .35})); m.position.set(-w / 2 + (52 + i * 58) / 400, h / 2 - 48 / 400, .002); m.scale.z = .45; g.add(m); return m; });
  return {g, rojo: luces[0]};
}
