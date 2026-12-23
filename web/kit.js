/* Escritorio simulado. La decisión sigue Preferences.rule de Sources/Policy.swift:
   pausa, app protegida o tecla modificadora dejan el cierre habitual; si no, la regla de la app o la general. */
(() => {
  const $ = id => document.getElementById(id);
  const ic = d => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
  const APPS = {
    TextEdit: {c: '#8E4A35', i: ic('<path d="M5 19l1-4L16 5l3 3L9 18z"/>')},
    'Vista Previa': {c: '#2f6b5e', i: ic('<circle cx="10" cy="10" r="6"/><path d="M15 15l5 5"/>')},
    Finder: {c: '#3b5a8c', i: ic('<path d="M3 7h7l2 2h9v10H3z"/>'), protegida: true},
  };
  const dibujo = '<svg viewBox="0 0 320 200" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><path fill="#cfe5dd" d="M0 0h320v200H0z"/><circle cx="236" cy="58" r="26" fill="#FF5F57"/><path fill="#2f6b5e" d="M0 200V130l70-54 62 60 44-34 144 76v22z"/></svg>';
  const VENTANAS = [
    {app: 'Vista Previa', t: 'montaña.png', pos: [3, 5, 37, 46], m: [2, 1.5, 60, 30], h: dibujo},
    {app: 'Finder', t: 'Documentos', pos: [62, 5, 34, 40], m: [40, 11, 58, 30], h: '<ul><li>Facturas</li><li>Fotos del viaje</li><li>Recetas</li></ul>'},
    {app: 'Vista Previa', t: 'plano de casa.pdf', pos: [8, 40, 33, 40], m: [2, 38, 58, 30], h: dibujo.replace('#cfe5dd', '#f3ece5')},
    {app: 'TextEdit', t: 'Lista de la compra', pos: [61, 34, 34, 42], m: [36, 51, 60, 28], h: null, v: 'Pan\nTomates\nPipas para Kibi'},
    {app: 'TextEdit', t: 'Ideas', pos: [29, 18, 29, 42], m: [22, 23, 62, 25], h: null, v: 'Escribe aquí algo y luego pulsa el botón rojo.'},
  ];
  const mesa = $('mesa'), dock = $('dock');
  let abiertas = [], delante = 'TextEdit', pausa = false, fijo = false, capa = 5;
  const excluidas = new Set();
  const di = t => { $('dice').textContent = t; };
  const estrecho = matchMedia('(max-width:760px)');
  const n = (k, s) => `${k} ${s}${k === 1 ? '' : 's'}`;

  function pinta() {
    $('delante').textContent = delante;
    $('aviso').hidden = !pausa;
    $('m-estado').textContent = 'PouchKit · ' + (pausa ? 'En pausa' : 'Activo');
    $('m-pausa').textContent = pausa ? 'Reanudar' : 'Pausar';
    const prot = APPS[delante].protegida, ex = excluidas.has(delante);
    $('m-app').textContent = `${delante} · ${pausa || prot || ex ? 'Cierre habitual' : 'Salir de la app'}`;
    $('m-motivo').textContent = pausa ? 'En pausa' : prot ? 'Protegida' : ex ? 'Regla propia' : 'Regla general';
    $('m-excluir').hidden = !!prot;
    $('m-excluir').textContent = ex ? 'Heredar regla general' : 'Excluir ' + delante;
    for (const b of dock.children) b.classList.toggle('on', abiertas.some(v => v.app === b.dataset.app) || b.dataset.app === 'Finder' || vivas.has(b.dataset.app));
  }
  const vivas = new Set(); // apps sin ventanas que siguen abiertas, como hace macOS

  function frente(v) { v.el.style.zIndex = ++capa; delante = v.app; pinta(); }

  function quita(v, clase) {
    abiertas = abiertas.filter(x => x !== v);
    v.el.classList.add(clase);
    v.el.inert = true;
    setTimeout(() => v.el.remove(), 400);
  }

  function sale(app) {
    const suyas = abiertas.filter(v => v.app === app), k = suyas.length;
    suyas.forEach(v => quita(v, 'sale'));
    vivas.delete(app);
    di(`${app} ha salido con ${k === 1 ? 'su ventana' : 'sus ' + n(k, 'ventana')}.`);
    if (abiertas.length) delante = abiertas.at(-1).app; else delante = 'Finder';
    pinta();
  }

  function pregunta(v, alAceptar) {
    if (v.el.querySelector('.pregunta')) return;
    const d = document.createElement('div');
    d.className = 'pregunta';
    d.innerHTML = '<p>¿Salir sin guardar «' + v.t + '»?</p><div><button type="button">Cancelar</button><button type="button">No guardar</button></div>';
    const [no, si] = d.querySelectorAll('button');
    no.onclick = () => { d.remove(); di(`Has cancelado. ${v.app} sigue abierta: PouchKit no fuerza el cierre.`); };
    si.onclick = () => { v.sucia = false; d.remove(); alAceptar(); };
    v.el.append(d);
    frente(v);
    no.focus();
    di(`PouchKit ha pedido la salida y ${v.app} pregunta antes, porque hay cambios sin guardar.`);
  }

  function rojo(v, e) {
    const tecla = fijo || e.shiftKey || e.ctrlKey || e.metaKey || e.altKey;
    const prot = APPS[v.app].protegida, ex = excluidas.has(v.app);
    if (!(tecla || pausa || prot || ex)) {
      const sucia = abiertas.find(x => x.app === v.app && x.sucia);
      return sucia ? pregunta(sucia, () => sale(v.app)) : sale(v.app);
    }
    const cierra = () => {
      quita(v, 'fuera');
      const quedan = abiertas.filter(x => x.app === v.app).length;
      if (!quedan) vivas.add(v.app);
      const por = pausa ? 'PouchKit está en pausa' : prot ? 'Finder está protegido' : ex ? `${v.app} está excluida` : 'Con Mayús';
      di(`${por}${tecla && !pausa && !prot && !ex ? ' se' : ': se'} cierra solo esa ventana. ${v.app} sigue abierta${quedan ? ' con ' + n(quedan, 'ventana') : ', sin ventanas'}.`);
      pinta();
    };
    v.sucia ? pregunta(v, cierra) : cierra();
  }

  function crea(mod) {
    const v = {...mod}, el = document.createElement('div');
    v.el = el; el.className = 'vent';
    el.innerHTML = `<div class="tit"><button class="luz" type="button" aria-label="Botón rojo de «${v.t}», ${v.app}"></button><i></i><i></i><span>${v.t}</span></div>`;
    let c;
    if (v.h === null) {
      c = document.createElement('textarea');
      c.value = v.v; c.spellcheck = false; c.setAttribute('aria-label', 'Texto de «' + v.t + '»');
      c.oninput = () => { v.sucia = true; };
    } else {
      c = document.createElement('div'); c.className = 'hoja' + (v.h[1] === 's' ? ' foto' : ''); c.innerHTML = v.h;
    }
    el.append(c);
    el.querySelector('.luz').onclick = e => { e.stopPropagation(); rojo(v, e); };
    // Control + clic en Mac llega como menú contextual
    el.querySelector('.luz').oncontextmenu = e => { if (e.ctrlKey) { e.preventDefault(); rojo(v, e); } };
    el.addEventListener('pointerdown', e => { if (!e.target.closest('.luz')) frente(v); });
    coloca(v); mesa.append(el); el.style.zIndex = ++capa; abiertas.push(v);
  }
  function coloca(v) {
    const p = estrecho.matches ? v.m : v.pos;
    ['x', 'y', 'w', 'h'].forEach((k, i) => v.el.style.setProperty('--' + k, p[i] + '%'));
  }
  function abre(app) {
    vivas.delete(app);
    VENTANAS.filter(v => (!app || v.app === app) && !abiertas.some(x => x.t === v.t)).forEach(crea);
    if (!app) VENTANAS.forEach(m => { abiertas.find(v => v.t === m.t).el.style.zIndex = ++capa; });
    const u = app ? abiertas.filter(v => v.app === app).at(-1) : abiertas.find(v => v.t === 'Ideas');
    if (u) frente(u);
  }

  for (const [app, a] of Object.entries(APPS)) {
    const b = document.createElement('button');
    b.type = 'button'; b.dataset.app = app; b.style.setProperty('--c', a.c); b.innerHTML = a.i;
    b.setAttribute('aria-label', 'Abrir ' + app); b.title = app;
    b.onclick = () => { abre(app); di(app + ' está abierta.'); };
    dock.append(b);
  }
  const menu = $('menu'), kibi = $('kibi');
  const abreMenu = s => { menu.hidden = !s; kibi.setAttribute('aria-expanded', s); };
  kibi.onclick = () => abreMenu(menu.hidden);
  $('m-pausa').onclick = () => { pausa = !pausa; pinta(); abreMenu(false); kibi.focus(); di(pausa ? 'En pausa. El botón rojo vuelve a cerrar solo la ventana.' : 'Activo. El botón rojo vuelve a salir de la app.'); };
  $('m-excluir').onclick = () => { const ex = excluidas.has(delante); ex ? excluidas.delete(delante) : excluidas.add(delante); pinta(); abreMenu(false); kibi.focus(); di(ex ? `${delante} vuelve a usar la regla general.` : `${delante} queda excluida: su botón rojo cierra solo la ventana.`); };
  addEventListener('keydown', e => { if (e.key === 'Escape' && !menu.hidden) { abreMenu(false); kibi.focus(); } });
  addEventListener('pointerdown', e => { if (!e.target.closest('#menu,#kibi')) abreMenu(false); });
  $('mayus').onclick = () => { fijo = !fijo; $('mayus').setAttribute('aria-pressed', fijo); di(fijo ? 'Mayús está pulsada. Ahora el botón rojo cierra solo la ventana.' : 'Mayús suelta. El botón rojo sale de la app.'); };
  $('otra').onclick = () => { abre(); di('Todo abierto otra vez.'); };
  estrecho.addEventListener('change', () => abiertas.forEach(coloca));
  $('copiar').onclick = async e => {
    const b = e.currentTarget;
    try { await navigator.clipboard.writeText($('orden').textContent); b.textContent = 'Copiado'; }
    catch { getSelection().selectAllChildren($('orden')); b.textContent = 'Usa ⌘C'; }
    setTimeout(() => { b.textContent = 'Copiar'; }, 1800);
  };
  abre();
})();

/* Una línea une los cuatro pasos y se dibuja al bajar. Cada número se hunde como un botón cuando la línea llega. */
(() => {
  const ol = document.querySelector('.instalar ol'), pasos = [...ol.children], quieto = matchMedia('(prefers-reduced-motion:reduce)');
  function dibuja() {
    const r = ol.getBoundingClientRect(), fin = pasos.at(-1).offsetTop + 28;
    const y = quieto.matches ? fin : Math.min(fin, Math.max(0, innerHeight * .68 - r.top));
    ol.style.setProperty('--fin', fin - 28 + 'px'); ol.style.setProperty('--k', fin > 28 ? Math.max(0, y - 28) / (fin - 28) : 1);
    pasos.forEach(p => p.classList.toggle('llega', y >= p.offsetTop + 28));
  }
  new ResizeObserver(dibuja).observe(ol); addEventListener('scroll', dibuja, {passive: true}); quieto.addEventListener('change', dibuja);
  ol.classList.add('viva');
})();
