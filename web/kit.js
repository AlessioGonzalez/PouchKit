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

/* Galería «Qué hace cada clic». Sale de la tabla: cada fila es un mundo con su fondo, su palabra, su texto y su objeto 3D.
   Aquí van el carrusel (un muelle), los gestos y el teclado; galeria.js solo dibuja los objetos y llega cuando hace falta. */
(() => {
  const sec = document.getElementById('reglas'), quieto = matchMedia('(prefers-reduced-motion:reduce)');
  if (!sec.classList.contains('galeria')) return;
  const prueba = document.createElement('canvas').getContext('webgl2');
  if (!prueba) return sec.classList.remove('galeria'); // sin WebGL se queda la tabla
  prueba.getExtension('WEBGL_lose_context')?.loseContext();
  const filas = [...sec.querySelectorAll('tr[data-mundo]')], K = filas.length, CLARO = ['fuera', 'finder', 'pausa'];
  const crea = (t, c, d) => { const e = document.createElement(t); if (c) e.className = c; Object.entries(d || {}).forEach(([k, v]) => e.setAttribute(k, v)); return e; };
  const pase = crea('div', 'pase', {role: 'group', 'aria-roledescription': 'carrusel', 'aria-labelledby': 'reglas-t'}), objeto = crea('div', 'objeto', {'data-3d': '', 'aria-hidden': 'true'});
  const textos = crea('div', 'textos'), pie = crea('div', 'sabores'), lista = crea('div', '', {role: 'tablist', 'aria-labelledby': 'reglas-t'});
  const mundos = [], reglas = [], tabs = [];
  filas.forEach((f, i) => {
    const m = f.dataset.mundo, [th, td] = f.children;
    const mundo = crea('div', 'mundo', {'data-m': m, 'aria-hidden': 'true'}), palabra = crea('span'); palabra.textContent = f.dataset.palabra; palabra.style.setProperty('--n', f.dataset.palabra.length); mundo.append(palabra);
    const regla = crea('div', 'regla', {'data-m': m, role: 'tabpanel', id: 'regla-' + m, 'aria-labelledby': 'sabor-' + m}); regla.innerHTML = `<h3>${th.innerHTML}</h3><p>${td.innerHTML}</p>`;
    const tab = crea('button', '', {type: 'button', role: 'tab', id: 'sabor-' + m, 'data-m': m, 'aria-controls': 'regla-' + m, 'aria-label': th.textContent, title: th.textContent}); tab.append(crea('canvas', '', {width: 1, height: 1, 'aria-hidden': 'true'}));
    tab.onclick = () => i === en(N) ? repite() : elige(i);
    mundos.push(mundo); reglas.push(regla); tabs.push(tab); lista.append(tab);
  });
  const flecha = (h, n, d) => { const b = crea('button', 'va', {type: 'button', 'aria-label': n}); b.style.setProperty('--h', h); b.innerHTML = `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${d}"/></svg>`; b.onclick = () => { textos.setAttribute('aria-live', 'polite'); elige(mod(en(N) + h), h); }; return b; };
  textos.append(...reglas); pie.append(flecha(-1, 'Regla anterior', 'M15 5l-7 7 7 7'), lista, flecha(1, 'Regla siguiente', 'M9 5l7 7-7 7'));
  pase.append(...mundos, objeto, textos, pie); sec.querySelector('h2').after(pase);

  // Abre por la fila con data-primero: el botón rojo ya sale en la portada y en el despiece.
  // La posición corre por huecos enteros sin fin; `mapa` dice qué regla ocupa cada hueco y así un salto largo es un solo paso.
  const mod = n => (n % K + K) % K, mapa = new Map([[0, Math.max(0, filas.findIndex(f => 'primero' in f.dataset))]]), lim = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
  let N = 0, raf = 0, antes = 0, arrastre = null;
  const en = n => mapa.get(n) ?? mod(mapa.get(N) + n - N);
  const estado = {pos: 0, v: 0, vez: 0, en, mundos: filas.map(f => f.dataset.mundo)};
  const repite = () => { estado.vez++; };
  function salta(n, j) { const a = en(N); mapa.set(N, a); mapa.set(n, j); N = n; marca(); pide(); }
  function elige(j, h) {
    const a = en(N); if (j === a) return;
    h ??= mod(j - a) <= K / 2 ? 1 : -1;
    // Si por ese lado aún se ve el mundo que se marcha, se entra por el otro.
    if (Math.abs(estado.pos - N - h) < .9 && en(N + h) !== j) h = -h;
    salta(N + h, j);
  }
  function marca() {
    const a = en(N);
    tabs.forEach((t, i) => { t.setAttribute('aria-selected', i === a); t.tabIndex = i === a ? 0 : -1; });
    reglas.forEach((r, i) => i === a ? r.removeAttribute('aria-hidden') : r.setAttribute('aria-hidden', 'true'));
  }
  function pinta() {
    const n0 = Math.floor(estado.pos + 1e-4), p = lim(estado.pos - n0), a = en(n0), b = en(n0 + 1), W = pase.clientWidth, H = pase.clientHeight, movil = W <= 760 || W <= H;
    const cx = W * ((movil ? .5 : .615) + (1 - p) * .72), cy = H * (movil ? .36 : .5), R = Math.hypot(W * 1.15, H) * Math.min(1, p / .74) ** 1.55;
    mundos.forEach((m, i) => {
      const es = i === a ? 0 : i === b && p > .002 ? 1 : -1; m.style.visibility = es < 0 ? '' : 'visible'; if (es < 0) return;
      m.style.zIndex = es; m.style.clipPath = es ? `circle(${R}px at ${cx}px ${cy}px)` : ''; m.firstChild.style.setProperty('--x', ((es ? 1 - p : -p) * 46).toFixed(2));
    });
    reglas.forEach((r, i) => {
      const o = i === a ? 1 - lim(p / .3) : i === b ? lim((p - .66) / .26) : 0; r.style.visibility = o ? 'visible' : ''; r.style.opacity = o;
      r.style.transform = `translate(${(i === a ? -p : 1 - p) * (movil ? 90 : 170)}px,-${movil ? 0 : 50}%)`;
    });
    pase.classList.toggle('claro', CLARO.includes(estado.mundos[p > .5 ? b : a]));
  }
  function cuadro(ahora) {
    raf = 0; const dt = Math.min(.04, (ahora - antes) / 1000 || .016); antes = ahora;
    if (!arrastre?.va) {
      for (let i = 0; i < 4; i++) { estado.v += ((N - estado.pos) * 40 - estado.v * 9.6) * dt / 4; estado.pos += estado.v * dt / 4; }
      if (Math.abs(N - estado.pos) < .0012 && Math.abs(estado.v) < .01) { estado.pos = N; estado.v = 0; const a = en(N); mapa.clear(); mapa.set(N, a); antes = 0; return pinta(); }
    }
    pinta(); if (!arrastre?.va) pide();
  }
  const pide = () => { if (!raf) raf = requestAnimationFrame(cuadro); };

  // Arrastre: el objeto va pegado al dedo y al soltar conserva la velocidad.
  pase.addEventListener('pointerdown', e => {
    if (e.button || e.target.closest('button') || e.pointerType === 'mouse' && e.target.closest('.regla h3,.regla p')) return;
    arrastre = {x: e.clientX, y: e.clientY, p0: estado.pos, id: e.pointerId, t: e.timeStamp, ux: e.clientX, v: 0};
  });
  pase.addEventListener('pointermove', e => {
    const d = arrastre; if (!d || e.pointerId !== d.id) return; const dx = e.clientX - d.x, paso = Math.min(pase.clientWidth * .62, 760);
    if (!d.va) { if (Math.abs(dx) < 8 || Math.abs(dx) < Math.abs(e.clientY - d.y)) return; d.va = true; d.x = e.clientX; d.ux = e.clientX; d.p0 = estado.pos; pase.setPointerCapture(d.id); pase.classList.add('tira'); textos.setAttribute('aria-live', 'polite'); return; }
    const dt = Math.max(1, e.timeStamp - d.t) / 1000; d.v = d.v * .6 - (e.clientX - d.ux) / paso / dt * .4; d.ux = e.clientX; d.t = e.timeStamp;
    estado.pos = lim(d.p0 - dx / paso, N - 1, N + 1); estado.v = lim(d.v, -6, 6); pide();
  });
  const suelta = e => {
    const d = arrastre; if (!d || e.pointerId !== d.id) return; arrastre = null; pase.classList.remove('tira');
    if (d.va) { if (e.timeStamp - d.t > 90) estado.v = 0; const f = estado.pos + estado.v * .16 - N, n = f > .28 ? 1 : f < -.28 ? -1 : 0; antes = 0; n ? salta(N + n, en(N + n)) : pide(); }
    else if (e.type === 'pointerup' && !e.target.closest('.regla h3,.regla p')) repite(); // un toque repite el gesto del objeto
  };
  pase.addEventListener('pointerup', suelta); pase.addEventListener('pointercancel', suelta);
  // Dos dedos en horizontal sobre el trackpad: un paso por gesto.
  let rueda = 0, ultima = 0, usada = false;
  pase.addEventListener('wheel', e => {
    if (Math.abs(e.deltaX) < Math.abs(e.deltaY) * 1.4 || e.shiftKey) return; e.preventDefault();
    if (e.timeStamp - ultima > 140) { rueda = 0; usada = false; } ultima = e.timeStamp; rueda += e.deltaX;
    if (!usada && Math.abs(rueda) > 50) { usada = true; textos.setAttribute('aria-live', 'polite'); elige(mod(en(N) + Math.sign(rueda)), Math.sign(rueda)); }
  }, {passive: false});
  pase.addEventListener('keydown', e => {
    const h = {ArrowRight: 1, ArrowLeft: -1}[e.key], j = h ? mod(en(N) + h) : e.key === 'Home' ? 0 : e.key === 'End' ? K - 1 : -1;
    if (j < 0 || e.metaKey || e.ctrlKey || e.altKey) return; e.preventDefault();
    const lector = lista.contains(e.target); textos.setAttribute('aria-live', lector ? 'off' : 'polite'); elige(j, h); if (lector) tabs[j].focus();
  });
  lista.addEventListener('pointerdown', () => textos.setAttribute('aria-live', 'off'));

  new ResizeObserver(pinta).observe(pase); marca(); pinta();
  // La escena llega al acercarse y suelta su contexto lejos. Si falla, vuelve la tabla.
  let escena = null, pidiendo = false, cerca = false;
  const tabla = () => { sec.classList.remove('galeria'); pase.remove(); io.disconnect(); lejos.disconnect(); escena?.quita(); escena = null; };
  const trae = async () => {
    if (!cerca || escena || pidiendo) return; pidiendo = true;
    try { const m = await import('./galeria.js'), e = await m.monta(sec, estado); if (!e) tabla(); else if (cerca) escena = e; else e.quita(); } catch (e) { console.warn('Galería: se queda la tabla', e); tabla(); }
    pidiendo = false;
  };
  const io = new IntersectionObserver(([x]) => { cerca = x.isIntersecting; trae(); }, {rootMargin: '70% 0px'}), lejos = new IntersectionObserver(([x]) => { if (!x.isIntersecting && escena) { escena.quita(); escena = null; } }, {rootMargin: '150% 0px'});
  io.observe(pase); lejos.observe(pase);
  quieto.addEventListener('change', () => quieto.matches && pase.isConnected && tabla());
})();
