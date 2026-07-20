/* ============================================================
   QORI — Web app (vanilla JS, sin framework).
   Rutas: home (mapa Perú) → cusco (sitios) → site (detalle).
   Bot femenino (GPT-4o-mini vía /api/chat) + línea MINCETUR simulada.
   ============================================================ */

const API = ""; // mismo origen (servido por backend). Ejecuta: node server.js

const state = {
  sitios: [],
  region: "Cusco",
  sitioActual: null,
  ruta: "home",
  modoLlamada: false,
};

const main = document.getElementById("main");

/* ---------- Carga de contenido (única fuente: la app móvil) ---------- */
async function cargar() {
  try {
    const r = await fetch(API + "/api/content");
    const j = await r.json();
    state.sitios = j.sitios || [];
    state.region = j.region || "Cusco";
  } catch (e) {
    state.sitios = [];
    toast("No se pudo cargar el contenido. ¿Está corriendo el backend? (node server.js)");
  }
}

/* ---------- Router ---------- */
function ir(ruta, sitioId) {
  state.ruta = ruta;
  if (sitioId) state.sitioActual = state.sitios.find((s) => s.id === sitioId) || null;
  if (ruta !== "site") state.sitioActual = ruta === "cusco" ? null : state.sitioActual;
  window.scrollTo({ top: 0, behavior: "smooth" });
  render();
  // Sincroniza el contexto del bot con el sitio abierto.
  actualizarContextoBot();
}

function render() {
  if (state.ruta === "home") return renderHome();
  if (state.ruta === "cusco") return renderCusco();
  if (state.ruta === "site") return renderSite();
}

/* ---------- HOME: hero + mapa del Perú ---------- */
function renderHome() {
  main.innerHTML = `
    <section class="hero wrap">
      <div class="hero-grid">
        <div>
          <span class="eyebrow">♿ Turismo accesible del Perú</span>
          <h1>El Perú, accesible para todos.</h1>
          <p class="lead">Qori abre los sitios turísticos a las personas con discapacidad:
            descripciones por voz para personas ciegas, datos honestos de accesibilidad
            para movilidad reducida y una asistente con la que puedes conversar.</p>
          <div class="hero-cta">
            <button class="btn" onclick="ir('cusco')">Explorar Cusco →</button>
            <a class="btn btn-ghost" href="#descargar" onclick="scrollDescarga(event)">Descargar la app</a>
          </div>
        </div>
        <div class="mapa-card">
          <div id="mapa-peru" role="img" aria-label="Mapa del Perú dividido por regiones. Selecciona una región para ver sus sitios. En este prototipo, Cusco está activa."></div>
          <div class="mapa-leyenda">
            <span class="leyenda-item"><span class="dot dot-activa"></span> Disponible ahora</span>
            <span class="leyenda-item"><span class="dot dot-pronto"></span> Próximamente</span>
          </div>
        </div>
      </div>
    </section>

    <section class="section wrap" aria-label="Regiones del Perú">
      <h2>Elige tu región</h2>
      <p class="muted">El Perú tiene 25 regiones y la Provincia Constitucional del Callao.
        En este prototipo está habilitada <strong>Cusco</strong>.</p>
      <div class="grid-sitios" id="grid-regiones"></div>
    </section>

    <section class="section wrap" id="descargar">
      ${cardDescarga()}
    </section>
  `;
  pintarRegionesGrid();
  setTimeout(initMapaPeru, 0);
}

function pintarRegionesGrid() {
  const grid = document.getElementById("grid-regiones");
  grid.innerHTML = REGIONES.map((r) => `
    <button class="sitio-card" onclick="${r.activa ? "ir('cusco')" : `toast('${r.nombre}: próximamente. El prototipo cubre Cusco.')`}">
      <div class="thumb">${r.activa ? "🏔️" : "📍"}</div>
      <div class="body">
        <h3>${r.nombre}</h3>
        <div class="meta">
          ${r.activa ? '<span class="chip alta">Disponible</span>' : '<span class="chip">Próximamente</span>'}
        </div>
      </div>
    </button>
  `).join("");
}

let mapaPeru = null;
function initMapaPeru() {
  const el = document.getElementById("mapa-peru");
  if (!el || typeof L === "undefined") return;
  if (mapaPeru) { mapaPeru.remove(); mapaPeru = null; }
  mapaPeru = L.map(el, { scrollWheelZoom: false }).setView([-9.2, -75.0], 5);
  L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
    maxZoom: 18, attribution: "© OpenStreetMap",
  }).addTo(mapaPeru);

  REGIONES.forEach((r) => {
    const icon = L.divIcon({
      className: "",
      html: `<div class="region-pin ${r.activa ? "activa" : ""}" title="${r.nombre}"></div>`,
      iconSize: r.activa ? [22, 22] : [16, 16],
      iconAnchor: r.activa ? [11, 11] : [8, 8],
    });
    const m = L.marker([r.lat, r.lng], { icon, title: r.nombre, alt: r.nombre }).addTo(mapaPeru);
    m.bindTooltip(r.nombre, { direction: "top" });
    m.on("click", () => {
      if (r.activa) ir("cusco");
      else toast(`${r.nombre}: próximamente. El prototipo cubre Cusco.`);
    });
  });
}

/* ---------- CUSCO: lista de sitios ---------- */
function renderCusco() {
  main.innerHTML = `
    <section class="section wrap">
      <div class="crumbs">
        <button onclick="ir('home')">Inicio</button> ›
        <span>Cusco</span>
      </div>
      <h1>Cusco</h1>
      <p class="lead muted">Cuatro sitios del prototipo. Cada uno con su accesibilidad real,
        descripción por voz y asistente. Machu Picchu se divide en sus nueve zonas.</p>
      <div class="grid-sitios" style="margin-top:24px">
        ${state.sitios.map(cardSitio).join("")}
      </div>
    </section>
  `;
}

const EMOJI = {
  piedra_de_los_12_angulos: "🧱",
  santuario_historico_de_machu_picchu: "🏛️",
  vinicunca: "🌈",
  catedral_de_cusco: "⛪",
};

function cardSitio(s) {
  const zonas = s.subpartes.length;
  return `
    <button class="sitio-card" onclick="ir('site','${s.id}')">
      <div class="thumb">${EMOJI[s.id] || "📍"}</div>
      <div class="body">
        <h3>${s.nombre}</h3>
        <p class="muted" style="font-size:.95rem;margin:0">${s.resumen}</p>
        <div class="meta">
          ${chipNivel(s.accesibilidadNivel)}
          ${s.altitud ? `<span class="chip">⛰ ${s.altitud}</span>` : ""}
          ${zonas > 1 ? `<span class="chip">${zonas} zonas</span>` : ""}
        </div>
      </div>
    </button>
  `;
}

function chipNivel(n) {
  const m = { alta: "Accesibilidad alta", media: "Accesibilidad media", baja: "Accesibilidad baja" };
  return `<span class="chip ${n || ""}">${m[n] || "Accesibilidad por confirmar"}</span>`;
}

/* ---------- SITE: detalle ---------- */
function renderSite() {
  const s = state.sitioActual;
  if (!s) return ir("cusco");
  const zonas = s.subpartes.length;
  main.innerHTML = `
    <section class="section wrap">
      <div class="crumbs">
        <button onclick="ir('home')">Inicio</button> ›
        <button onclick="ir('cusco')">Cusco</button> ›
        <span>${s.nombre}</span>
      </div>

      <div class="detalle-hero">
        <div>
          <h1>${s.nombre}</h1>
          <p class="lead">${s.resumen}</p>
          <div class="meta" style="margin-bottom:18px">
            ${chipNivel(s.accesibilidadNivel)}
            ${s.altitud ? `<span class="chip">⛰ ${s.altitud}</span>` : ""}
            ${zonas > 1 ? `<span class="chip">${zonas} zonas</span>` : ""}
          </div>
          ${s.riesgo ? `<div class="aviso">⚠️ Sitio de terreno exigente o de altura. Qori informa la accesibilidad con honestidad; no reemplaza a un acompañante.</div>` : ""}

          <div class="panel" style="margin-top:18px">
            <h3>♿ Accesibilidad real</h3>
            <p>${s.accesibilidad}</p>
            <div class="acceso-fila"><span class="acceso-ico">🦽</span><div><strong>Movilidad reducida.</strong> ${pistaMotriz(s)}</div></div>
            <div class="acceso-fila"><span class="acceso-ico">🦯</span><div><strong>Personas ciegas.</strong> Descripción sensorial por voz en sitio, con beacons que avisan tu llegada a cada zona.</div></div>
          </div>
        </div>

        <div>
          <div class="panel">
            <h3>🗺️ Vista 3D por zonas</h3>
            <div class="tresd">
              <div>
                <div style="font-size:2rem">🧩</div>
                <strong>Mapeo 3D en preparación</strong>
                <p class="muted" style="margin:.4em 0 0">Pronto podrás recorrer cada zona en 3D para ver rampas, escalones y terreno antes de viajar.</p>
              </div>
            </div>
          </div>
          <div class="panel">
            <h3>💬 Pregúntale a Qori</h3>
            <p class="muted">Conversa por texto o voz sobre ${s.nombre}: historia, qué se siente, cómo es el acceso.</p>
            <button class="btn btn-verde" style="width:100%" onclick="abrirBot(true)">Hablar con la asistente</button>
          </div>
        </div>
      </div>

      ${zonas > 1 ? `
      <div class="panel" style="margin-top:22px">
        <h3>Zonas de ${s.nombre}</h3>
        <div class="subpartes">
          ${s.subpartes.map((z, i) => `
            <div class="subparte">
              <div class="n">${i + 1}</div>
              <strong>${z.nombre}</strong>
              <p class="muted" style="font-size:.88rem;margin:.4em 0 0">${z.fotos} ${z.fotos === 1 ? "foto" : "fotos"} · ${nivelAcceso(z.accesibilidad)}</p>
            </div>
          `).join("")}
        </div>
      </div>` : ""}

      <div class="section" id="linea">
        ${seccionLinea()}
      </div>

      <div id="descargar">${cardDescarga()}</div>
    </section>
  `;
  initFono();
}

function pistaMotriz(s) {
  const n = s.accesibilidadNivel;
  if (n === "alta") return "Mayormente transitable y a nivel; el sitio del piloto con mejor acceso.";
  if (n === "media") return "Acceso parcial: a pie de calle pero con suelo irregular.";
  return "Terreno con escaleras y desniveles; en su mayoría no accesible en silla de ruedas. Lo decimos con honestidad.";
}
function nivelAcceso(txt) {
  const t = (txt || "").toLowerCase();
  if (t.includes("no accesible")) return "acceso difícil";
  if (t.includes("nivel") || t.includes("transitable")) return "más accesible";
  return "ver detalle";
}

/* ---------- Línea MINCETUR (simulada) ---------- */
function seccionLinea() {
  return `
    <h2>Línea telefónica MINCETUR <span class="muted" style="font-size:1rem">(simulada)</span></h2>
    <p class="lead muted" style="max-width:60ch">Para quienes no tienen smartphone: marcas un número gratuito,
      eliges con el teclado tu región y el sitio, y conversas con la asistente. Así llegamos a todos,
      incluso con teléfonos a botones.</p>
    <div class="fono-grid">
      <div class="fono" role="group" aria-label="Teléfono simulado de la línea Qori MINCETUR">
        <div class="pantalla">
          <div class="numero" id="fono-numero">0800 - QORI</div>
          <div id="fono-texto" style="margin-top:10px">Pulsa <strong>Llamar</strong> para iniciar la demostración.</div>
        </div>
        <div class="teclado" id="teclado"></div>
      </div>
      <div>
        <div class="panel">
          <h3>Cómo funciona</h3>
          <div class="acceso-fila"><span class="acceso-ico">1️⃣</span><div>Llamas al número gratuito del Estado.</div></div>
          <div class="acceso-fila"><span class="acceso-ico">2️⃣</span><div>Marcas tu región (ej. <strong>1</strong> Cusco) y el sitio.</div></div>
          <div class="acceso-fila"><span class="acceso-ico">3️⃣</span><div>Conversas con Qori, que te describe el lugar y su accesibilidad.</div></div>
          <p class="muted" style="margin-top:12px">En este prototipo simulamos la línea con voz en tu navegador.
            La asistente es la misma que en la app.</p>
        </div>
      </div>
    </div>
  `;
}

const fonoEstado = { paso: "idle", region: null };
function initFono() {
  const teclado = document.getElementById("teclado");
  if (!teclado) return;
  const teclas = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"];
  teclado.innerHTML =
    teclas.map((t) => `<button class="tecla" data-t="${t}" aria-label="Tecla ${t}">${t}</button>`).join("") +
    `<button class="tecla call" id="tecla-call">📞 Llamar</button>`;
  teclado.querySelectorAll(".tecla[data-t]").forEach((b) =>
    b.addEventListener("click", () => marcarTecla(b.dataset.t)));
  document.getElementById("tecla-call").addEventListener("click", llamarLinea);
}

function fonoDecir(texto) {
  const el = document.getElementById("fono-texto");
  if (el) el.innerHTML = texto;
  hablar(texto.replace(/<[^>]+>/g, ""));
}

function llamarLinea() {
  fonoEstado.paso = "region";
  fonoEstado.region = null;
  fonoDecir("Bienvenido a la línea Qori del MINCETUR. Marque el número de su región. Marque 1 para Cusco.");
}

function marcarTecla(t) {
  if (fonoEstado.paso === "region") {
    if (t === "1") {
      fonoEstado.paso = "sitio";
      const lista = state.sitios.map((s, i) => `${i + 1} ${s.nombre}`).join(". ");
      fonoDecir(`Región Cusco. Elija el sitio. ${lista}.`);
    } else {
      fonoDecir("Esa región aún no está disponible. Marque 1 para Cusco.");
    }
  } else if (fonoEstado.paso === "sitio") {
    const idx = parseInt(t, 10) - 1;
    const s = state.sitios[idx];
    if (s) {
      state.sitioActual = s;
      fonoDecir(`Ha elegido ${s.nombre}. Le comunico con la asistente Qori.`);
      setTimeout(() => { abrirBot(true); enviarBot(`Cuéntame sobre ${s.nombre} y su accesibilidad.`); }, 1200);
      fonoEstado.paso = "idle";
    } else {
      fonoDecir("Opción no válida. Intente de nuevo.");
    }
  } else {
    fonoDecir("Pulse Llamar para iniciar.");
  }
}

/* ---------- BOT (femenino) ---------- */
let botPanel = null;
function asegurarBot() {
  if (botPanel) return botPanel;
  botPanel = document.createElement("div");
  botPanel.className = "bot-panel";
  botPanel.innerHTML = `
    <div class="bot-head">
      <div class="qori-av" aria-hidden="true">☀</div>
      <div>
        <div style="font-weight:700">Qori</div>
        <div class="estado" id="bot-estado">Asistente de turismo accesible</div>
      </div>
      <button id="bot-cerrar" aria-label="Cerrar asistente">×</button>
    </div>
    <div class="bot-msgs" id="bot-msgs" aria-live="polite"></div>
    <div class="bot-input">
      <input id="bot-text" type="text" placeholder="Escribe tu pregunta…" aria-label="Escribe tu pregunta para Qori" />
      <button class="mic" id="bot-mic" aria-label="Hablar por micrófono" title="Hablar">🎙️</button>
      <button id="bot-send" aria-label="Enviar">➤</button>
    </div>
  `;
  document.body.appendChild(botPanel);
  document.getElementById("bot-cerrar").onclick = () => botPanel.classList.remove("open");
  document.getElementById("bot-send").onclick = () => {
    const i = document.getElementById("bot-text");
    if (i.value.trim()) { enviarBot(i.value.trim()); i.value = ""; }
  };
  document.getElementById("bot-text").addEventListener("keydown", (e) => {
    if (e.key === "Enter" && e.target.value.trim()) { enviarBot(e.target.value.trim()); e.target.value = ""; }
  });
  configurarMic();
  // Saludo inicial.
  addBurbuja("Hola, soy Qori, tu asistente de turismo accesible. Pregúntame lo que quieras sobre los sitios de Cusco.", "bot", true);
  return botPanel;
}

function abrirBot(llamada) {
  asegurarBot();
  state.modoLlamada = !!llamada;
  botPanel.classList.add("open");
  actualizarContextoBot();
  document.getElementById("bot-text").focus();
}

function actualizarContextoBot() {
  const est = document.getElementById("bot-estado");
  if (est) est.textContent = state.sitioActual ? `Hablando de ${state.sitioActual.nombre}` : "Asistente de turismo accesible";
}

function addBurbuja(texto, quien, conVoz) {
  const cont = document.getElementById("bot-msgs");
  if (!cont) return null;
  const div = document.createElement("div");
  div.className = "burbuja " + (quien === "yo" ? "yo" : "bot");
  div.textContent = texto;
  if (quien === "bot" && conVoz) {
    const b = document.createElement("button");
    b.className = "escuchar";
    b.innerHTML = "🔊 Escuchar";
    b.onclick = () => hablar(texto);
    div.appendChild(document.createElement("br"));
    div.appendChild(b);
  }
  cont.appendChild(div);
  cont.scrollTop = cont.scrollHeight;
  return div;
}

async function enviarBot(texto) {
  asegurarBot();
  botPanel.classList.add("open");
  addBurbuja(texto, "yo");
  const pensando = addBurbuja("…", "bot");
  try {
    const r = await fetch(API + "/api/chat", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ mensaje: texto, sitio: state.sitioActual ? state.sitioActual.id : null }),
    });
    const j = await r.json();
    pensando.remove();
    const resp = j.respuesta || "No pude responder ahora.";
    addBurbuja(resp, "bot", true);
    if (state.modoLlamada) hablar(resp);
  } catch (e) {
    pensando.remove();
    addBurbuja("No hay conexión con el servidor. Inicia el backend: node server.js", "bot");
  }
}

/* ---------- Voz (Web Speech) — femenina es-PE ---------- */
let vocesCache = [];
function cargarVoces() { vocesCache = window.speechSynthesis ? speechSynthesis.getVoices() : []; }
if ("speechSynthesis" in window) {
  cargarVoces();
  speechSynthesis.onvoiceschanged = cargarVoces;
}
function hablar(texto) {
  if (!("speechSynthesis" in window)) return;
  speechSynthesis.cancel();
  const u = new SpeechSynthesisUtterance(texto);
  u.lang = "es-PE";
  const voces = vocesCache.length ? vocesCache : speechSynthesis.getVoices();
  const fem = voces.find((v) => /es/i.test(v.lang) && /(female|mujer|paulina|helena|elena|laura|m[oó]nica|lucia|sabina|esperanza)/i.test(v.name))
    || voces.find((v) => /es/i.test(v.lang));
  if (fem) u.voice = fem;
  u.pitch = 1.12; u.rate = 1.0;
  speechSynthesis.speak(u);
}

/* ---------- Micrófono (reconocimiento de voz) ---------- */
function configurarMic() {
  const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
  const mic = document.getElementById("bot-mic");
  if (!SR) { mic.style.display = "none"; return; }
  const rec = new SR();
  rec.lang = "es-PE"; rec.interimResults = false; rec.maxAlternatives = 1;
  let grabando = false;
  mic.onclick = () => {
    if (grabando) { rec.stop(); return; }
    try { rec.start(); } catch (e) {}
  };
  rec.onstart = () => { grabando = true; mic.classList.add("grabando"); };
  rec.onend = () => { grabando = false; mic.classList.remove("grabando"); };
  rec.onresult = (e) => {
    const texto = e.results[0][0].transcript;
    if (texto) enviarBot(texto);
  };
}

/* ---------- Tarjeta de descarga ---------- */
function cardDescarga() {
  return `
    <div class="descarga-card">
      <div>
        <h2 style="margin-bottom:.2em">Lleva Qori contigo</h2>
        <p class="muted" style="margin:0">Descarga la app móvil: detección por beacons, descripción por voz
          y contenido descargable para usarlo <strong>sin señal</strong>.</p>
        <div class="hero-cta">
          <button class="btn" onclick="toast('Demo: el APK se entrega en el stand del hackathon.')">⬇ Descargar APK (Android)</button>
          <button class="btn btn-ghost" onclick="abrirBot(false)">Probar la asistente</button>
        </div>
      </div>
      <div style="font-size:5rem;text-align:center" aria-hidden="true">📱</div>
    </div>
  `;
}
function scrollDescarga(e) {
  e.preventDefault();
  document.getElementById("descargar")?.scrollIntoView({ behavior: "smooth" });
}

/* ---------- Toast ---------- */
let toastT = null;
function toast(msg) {
  let t = document.querySelector(".toast");
  if (!t) { t = document.createElement("div"); t.className = "toast"; document.body.appendChild(t); }
  t.textContent = msg;
  t.classList.add("show");
  clearTimeout(toastT);
  toastT = setTimeout(() => t.classList.remove("show"), 3200);
}

/* ---------- Navegación global ---------- */
document.getElementById("brand").onclick = () => ir("home");
document.querySelectorAll(".navlink[data-route]").forEach((b) =>
  b.addEventListener("click", () => ir(b.dataset.route)));
document.getElementById("nav-llamar").onclick = () => {
  if (state.ruta === "site") { document.getElementById("linea")?.scrollIntoView({ behavior: "smooth" }); }
  else { ir("cusco"); toast("Abre un sitio para usar la línea MINCETUR simulada."); }
};
document.getElementById("nav-descargar").onclick = scrollDescarga;
document.getElementById("bot-fab").onclick = () => abrirBot(false);

/* ---------- Arranque ---------- */
(async function () {
  await cargar();
  render();
})();
