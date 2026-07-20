/* ============================================================
   QORI — Backend (Node puro, SIN dependencias).
     1) Sirve archivos estáticos (p. ej. la web) si existe ../web.
     2) POST /api/chat: bot con RAG sobre el corpus REAL de C:\cusco
        + GPT-4o-mini (puerta ONLINE). La clave se lee de la variable
        de entorno OPENAI_API_KEY (NUNCA en el código).

   La app móvil Flutter trae su propio corpus offline; este backend
   añade la conversación libre con IA cuando hay señal.

   Uso:
     cd C:\qori\backend
     node server.js
     (online)  set OPENAI_API_KEY=sk-...  &&  node server.js
   ============================================================ */
const http = require("http");
const fs = require("fs");
const path = require("path");

const PORT = process.env.PORT || 8080;
const WEB_DIR = path.join(__dirname, "..", "web");
const CONTENT_PATH = path.join(__dirname, "..", "mobile", "assets", "data", "qori_content.json");
const CORPUS_DIR = process.env.QORI_CORPUS || "C:\\cusco";
// OpenAI (preferido). Clave de env OPENAI_API_KEY o de backend/openai.key.
let OPENAI_KEY = process.env.OPENAI_API_KEY || "";
if (!OPENAI_KEY) {
  try { OPENAI_KEY = fs.readFileSync(path.join(__dirname, "openai.key"), "utf8").trim(); } catch (e) {}
}

// Gemini (respaldo). Clave de env GEMINI_API_KEY o de backend/gemini.key.
let GEMINI_KEY = process.env.GEMINI_API_KEY || "";
if (!GEMINI_KEY) {
  try { GEMINI_KEY = fs.readFileSync(path.join(__dirname, "gemini.key"), "utf8").trim(); } catch (e) {}
}
const GEMINI_MODEL = process.env.GEMINI_MODEL || "gemini-2.5-flash";

// ---------- RAG: cargar y chunkear el corpus de C:\cusco ----------
const STOP = new Set("de la el los las un una y o en a que del al se su sus lo con por para como mas más este esta sin fue son ha han le les sobre entre desde hasta muy ya pero u e si no the".split(" "));
const tok = (s) => s.toLowerCase()
  .normalize("NFD").replace(/[̀-ͯ]/g, "")
  .replace(/[^a-z0-9ñ ]/g, " ").split(/\s+/)
  .filter((w) => w.length > 2 && !STOP.has(w));

// Solo NUESTROS sitios del prototipo (en C:\cusco hay más archivos que ignoramos).
const SITIOS_NUESTROS = new Set([
  "piedra_de_los_12_angulos",
  "santuario_historico_de_machu_picchu",
  "vinicunca",
  "catedral_de_cusco",
]);

let SENTS = [];
let IDF = {};
function cargarCorpus() {
  try {
    const files = fs.readdirSync(CORPUS_DIR)
      .filter((f) => f.endsWith(".txt"))
      .filter((f) => SITIOS_NUESTROS.has(f.replace(/\.txt$/, "")));
    const df = {};
    for (const f of files) {
      const site = f.replace(/\.txt$/, "");
      const raw = fs.readFileSync(path.join(CORPUS_DIR, f), "utf8");
      for (const para of raw.split(/\n/)) {
        for (const rawS of para.split(/(?<=[.!?])\s+/)) {
          const s = rawS.trim();
          if (s.length < 40) continue;
          const t = new Set(tok(s));
          if (!t.size) continue;
          SENTS.push({ s, site, t });
          for (const w of t) df[w] = (df[w] || 0) + 1;
        }
      }
    }
    const N = SENTS.length || 1;
    for (const k in df) IDF[k] = Math.log(1 + N / df[k]);
    console.log(`RAG: ${files.length} sitios, ${SENTS.length} oraciones indexadas desde ${CORPUS_DIR}`);
  } catch (e) {
    console.log(`RAG: no se pudo leer ${CORPUS_DIR} (${e.message}). El bot online irá sin contexto.`);
  }
}

function recuperar(pregunta, sitioId, k = 6) {
  const q = new Set(tok(pregunta));
  if (!q.size || !SENTS.length) return [];
  const scored = SENTS.map((o) => {
    let s = 0;
    for (const w of q) if (o.t.has(w)) s += IDF[w] || 1;
    s = s / (1 + o.s.length / 400);
    if (sitioId && o.site === sitioId) s *= 1.5;
    return [o, s];
  }).filter((x) => x[1] > 0).sort((a, b) => b[1] - a[1]);
  return scored.slice(0, k).map((x) => x[0].s);
}

// ---------- Servidor ----------
const MIME = {
  ".html": "text/html; charset=utf-8", ".css": "text/css; charset=utf-8",
  ".js": "text/javascript; charset=utf-8", ".json": "application/json; charset=utf-8",
  ".svg": "image/svg+xml", ".png": "image/png", ".webmanifest": "application/manifest+json",
};

const SISTEMA =
  "Eres Qori, asistente de turismo accesible del Perú, pensada principalmente para " +
  "personas ciegas. Hablas español peruano (es-PE), con calidez y claridad. Describe con " +
  "detalle sensorial (sonido, textura, escala, historia), no solo visual. Responde de forma " +
  "natural, completa y útil a CUALQUIER cosa que te pregunten: apóyate en el CONTEXTO cuando " +
  "ayude, pero complementa libremente con tu propio conocimiento; nunca te niegues ni digas " +
  "que no está en tus fuentes. Solo con datos de accesibilidad (rampas, escaleras, terreno) sé " +
  "prudente y no inventes. Sé breve si la pregunta es simple y extiéndete cuando pidan detalle.";

// ---- Proveedores de IA ----
async function llamarGemini(contexto, mensaje) {
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent?key=${encodeURIComponent(GEMINI_KEY)}`;
  const r = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      system_instruction: { parts: [{ text: SISTEMA }] },
      contents: [{ role: "user", parts: [{ text: `CONTEXTO:\n${contexto.join("\n")}\n\nPREGUNTA: ${mensaje}` }] }],
      generationConfig: {
        temperature: 0.4,
        maxOutputTokens: 600,
        // Modelos 2.5: desactiva el "pensamiento" para que los tokens vayan a la
        // respuesta (si no, puede devolver texto vacío). Inofensivo en flash.
        thinkingConfig: { thinkingBudget: 0 },
      },
    }),
  });
  const j = await r.json();
  if (j.error) throw new Error(j.error.message || "Gemini error");
  return (j.candidates?.[0]?.content?.parts || []).map((p) => p.text || "").join("").trim();
}

async function llamarOpenAI(contexto, mensaje) {
  const r = await fetch("https://api.openai.com/v1/chat/completions", {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: "Bearer " + OPENAI_KEY },
    body: JSON.stringify({
      model: "gpt-4o-mini",
      messages: [
        { role: "system", content: SISTEMA },
        { role: "user", content: `CONTEXTO:\n${contexto.join("\n")}\n\nPREGUNTA: ${mensaje}` },
      ],
      temperature: 0.4, max_tokens: 320,
    }),
  });
  const j = await r.json();
  return j.choices?.[0]?.message?.content || "";
}

function manejarChat(req, res) {
  let body = "";
  req.on("data", (c) => (body += c));
  req.on("end", async () => {
    let mensaje = "", sitio = null;
    try { const j = JSON.parse(body); mensaje = j.mensaje || ""; sitio = j.sitio || null; } catch (e) {}

    const contexto = recuperar(mensaje, sitio);
    const extractivo = () => contexto.length
      ? contexto.slice(0, 2).join(" ")
      : "Estoy sin conexión a la IA. Mientras tanto, usa el contenido descargado de la app.";

    // 1) OpenAI (preferido: GPT-4o-mini).
    if (OPENAI_KEY) {
      try {
        const respuesta = await llamarOpenAI(contexto, mensaje);
        if (respuesta) return json(res, { online: true, modelo: "gpt-4o-mini", respuesta, fuentes: contexto.length });
      } catch (e) {
        console.log("OpenAI falló:", e.message);
      }
    }
    // 2) Gemini (respaldo).
    if (GEMINI_KEY) {
      try {
        const respuesta = await llamarGemini(contexto, mensaje);
        if (respuesta) return json(res, { online: true, modelo: GEMINI_MODEL, respuesta, fuentes: contexto.length });
      } catch (e) {
        console.log("Gemini falló:", e.message);
      }
    }
    // 3) Extractivo (offline, siempre disponible).
    return json(res, { online: false, respuesta: extractivo(), fuentes: contexto.length });
  });
}

function json(res, obj) {
  res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
  res.end(JSON.stringify(obj));
}

// Única fuente de verdad del contenido: el JSON curado de la app móvil.
function servirContenido(res) {
  fs.readFile(CONTENT_PATH, (err, data) => {
    if (err) { res.writeHead(404); return res.end("Contenido no encontrado"); }
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
    res.end(data);
  });
}

function servirEstatico(req, res) {
  let urlPath = decodeURIComponent(req.url.split("?")[0]);
  if (urlPath === "/") urlPath = "/index.html";
  const filePath = path.join(WEB_DIR, path.normalize(urlPath));
  if (!filePath.startsWith(WEB_DIR)) { res.writeHead(403); return res.end("Prohibido"); }
  fs.readFile(filePath, (err, data) => {
    if (err) { res.writeHead(404); return res.end("No encontrado"); }
    res.writeHead(200, { "Content-Type": MIME[path.extname(filePath).toLowerCase()] || "application/octet-stream" });
    res.end(data);
  });
}

cargarCorpus();
http.createServer((req, res) => {
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Headers", "Content-Type");
  if (req.method === "OPTIONS") { res.writeHead(204); return res.end(); }
  if (req.method === "POST" && req.url === "/api/chat") return manejarChat(req, res);
  if (req.method === "GET" && req.url === "/api/content") return servirContenido(res);
  if (req.method === "GET") return servirEstatico(req, res);
  res.writeHead(405); res.end("Método no permitido");
}).listen(PORT, () => {
  const proveedor = OPENAI_KEY ? "GPT-4o-mini (OpenAI) ACTIVO"
    : GEMINI_KEY ? (GEMINI_MODEL + " (Gemini) ACTIVO")
    : "desactivado (modo extractivo offline)";
  console.log("\n=== QORI backend ===");
  console.log("Escuchando en:  http://localhost:" + PORT);
  console.log("Bot online:     " + proveedor);
  console.log("En el móvil, apunta AppState.backendUrl a http://IP-DE-TU-PC:" + PORT + "\n");
});
