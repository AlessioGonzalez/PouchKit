"""Generate the public download page beside the supplied, verified ZIP."""
import base64
import hashlib
import html
from pathlib import Path
import sys
import zipfile

root = Path(__file__).resolve().parents[1]
file = Path(sys.argv[1]).resolve()
if file.name != 'PouchKit-0.2.0-Mac.zip':
    sys.exit('Se esperaba PouchKit-0.2.0-Mac.zip')
with zipfile.ZipFile(file) as z:
    assert z.testzip() is None and 'PouchKit.app/Contents/MacOS/PouchKit' in z.namelist()
binary = file.read_bytes()
digest = hashlib.sha256(binary).hexdigest()
page = (root/'docs/index.html').read_text()
license_text = html.escape((root/'LICENSE').read_text())
style = """
.hero{padding-top:3rem}
.hero .download{display:inline-flex;align-items:center;gap:.7em;padding:1em 1.4em;background:#a5ece0;color:#09262a;border-radius:12px;font:700 1.05rem var(--sans);text-decoration:none}
.hero .download:hover{background:#d7fff7}
.hero .download:focus-visible{outline:3px solid white;outline-offset:5px}
.hero .package{font: .92rem/1.6 var(--sans)!important}
.package code{overflow-wrap:anywhere}
.hero .install{max-width:39rem;margin:1.2rem auto;font:1rem/1.6 var(--sans);text-align:left;background:#ffffff09;border:1px solid #ffffff24;padding:1rem 1.5rem;border-radius:12px}
.install summary,footer summary{cursor:pointer;font-weight:650}
footer pre{max-width:48rem;white-space:pre-wrap;text-align:left;margin:1rem auto}
@media print{.download,.package,.film{display:none!important}}
.hero .film{max-width:52rem;margin:2.4rem auto 0}
.hero .film video{width:100%;height:auto;display:block;border-radius:16px;background:#000;box-shadow:0 30px 80px rgba(0,0,0,.55),0 0 0 1px rgba(255,255,255,.08)}
.hero .film .install{max-width:52rem}
"""
intro = f'''
<p>Sal de una aplicación con el botón rojo. Mantén Mayús al hacer clic para cerrar solo la ventana.</p>
<p><a class="download" href="./{file.name}" download="{file.name}"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M12 2v13m-6-6 6 6 6-6M3 16v5h18v-5"/></svg>Descargar PouchKit para Mac</a></p>
<p class="package">Versión 0.2.0 beta · Apple Silicon · macOS 13 o posterior · ZIP de {len(binary)/1024:.1f} KiB<br>Firma local sin notarización de Apple. El cierre real sigue pendiente de validación.</p>
<details class="install" open><summary>Cómo instalar PouchKit</summary>
<ol><li>Descomprime el ZIP y arrastra <b>PouchKit.app</b> a <b>Aplicaciones</b>. Ábrela desde allí.</li>
<li>En <b>Ajustes del Sistema → Privacidad y seguridad → Accesibilidad</b>, añade PouchKit con el botón + y actívala solo si confías en la descarga.</li>
<li>Pulsa <b>PK ! → Reintentar</b> en la barra superior. Si el aviso continúa, sal de PouchKit y vuelve a abrirla.</li></ol>
Prueba con dos ventanas vacías de TextEdit. El clic normal solicita salir de toda la app. Finder queda excluido.
</details>
<details class="package"><summary>Verificar la descarga · SHA-256</summary><code>{digest}</code></details>
'''
video = file.parent/'PouchKit-video.mp4'
film = ''
if video.exists():
    poster = 'data:image/jpeg;base64,'+base64.b64encode((root/'video/poster.jpg').read_bytes()).decode()
    film = f'''
<section class="film" aria-labelledby="film-title">
<p class="kicker" id="film-title">Cómo funciona · vídeo con música</p>
<video controls preload="metadata" playsinline width="1920" height="1080" poster="{poster}" aria-describedby="film-transcript">
<source src="./{video.name}" type="video/mp4">
<a href="./{video.name}">Descargar el vídeo en MP4</a>
</video>
<details class="install" id="film-transcript"><summary>Descripción del vídeo</summary>
<ol><li>Cerrar una ventana no cierra la app: la otra ventana y la app siguen abiertas.</li><li>Clic en el rojo: PouchKit pide a la app que salga con todas sus ventanas.</li><li>Mayús + clic: se cierra solo esa ventana.</li><li>Nunca fuerza el cierre: si hay cambios sin guardar, la app pregunta.</li><li>Desde PK, en la barra de menús, puedes pausar PouchKit o salir.</li><li>Para empezar, actívala en Privacidad y seguridad → Accesibilidad.</li></ol>
</details>
</section>
'''
page = page.replace('</style>',style+'</style>').replace('<h1>','<h1>PouchKit</h1><p>',1).replace('</h1><p class="meta">','</p><p class="meta">',1)
page = page.replace('<p>PouchKit. Evaluación de la salida de aplicaciones mediante el botón de cierre de macOS</p>','')
page = page.replace('<figure>',intro+film+'<figure>',1).replace('</footer>',f'<details><summary>Licencia MIT</summary><pre>{license_text}</pre></details></footer>')
page = page.replace('La guía de instalación incluida en el repositorio','La guía de instalación descargable en el material suplementario')
page = page.replace('Si el sistema bloquea la apertura, revisa y compila el código en el Mac de destino.', 'Si el sistema bloquea la apertura, mantén activadas sus protecciones. La compilación requiere el paquete de fuentes, distribuido por separado.')
page = page.replace('En un Mac con Apple Silicon instala', 'Para replicar el ensayo se necesita el paquete de fuentes. Para usar la aplicación basta con la descarga de la cabecera. En un Mac con Apple Silicon instala')
(file.parent/'index.html').write_text(page)
if len(sys.argv)>2:
    embedded='data:application/zip;base64,'+base64.b64encode(binary).decode()
    Path(sys.argv[2]).write_text(page.replace('./'+file.name,embedded))
