# Qori — Turismo accesible del Perú 🟡

**Qori** (oro, en quechua) es un servicio público de **turismo accesible**, pensado
**principalmente para personas ciegas**, y también para personas con discapacidad
motriz y de escasos recursos. Prototipo: región **Cusco**, cuatro sitios.

> Diseño **offline-first** y **screen-reader-first** (TalkBack / VoiceOver).
> Estética elegante y minimalista. Hecho para la Hackatón del MINCETUR.

---

## Estructura

```
qori/
├── mobile/        → App móvil en FLUTTER (el corazón del proyecto)
│   ├── lib/
│   │   ├── main.dart            → estado global + hotbar de 3 secciones
│   │   ├── theme.dart           → sistema de diseño (Fraunces + Manrope, oro andino)
│   │   ├── models.dart
│   │   ├── services.dart        → TTS (es-PE femenina), prefs, RAG offline
│   │   ├── screens/             → inicio · asistente · perfil
│   │   └── widgets/             → mapa accesible + comunes
│   └── assets/data/
│       ├── qori_content.json    → contenido curado (4 sitios + 9 zonas de Machu Picchu)
│       └── corpus.json          → corpus chunkeado de C:\cusco para el RAG offline
├── backend/server.js  → bot con RAG sobre C:\cusco + GPT-4o-mini (Node, sin dependencias)
├── firmware/esp32_ibeacon/  → firmware iBeacon BLE para los beacons
└── docs/              → cómo probar con TalkBack y guion de demo
```

---

## Los 4 sitios del prototipo (Cusco)

| # | Sitio | Zonas | Accesibilidad |
|---|---|---|---|
| 1 | Piedra de los Doce Ángulos | 1 | Media (a pie de calle) |
| 2 | Santuario de Machu Picchu | **9** (Intihuatana, Intipunku, Mirador, Roca Sagrada, Tres Ventanas, Cóndor, Templo del Sol, Templo Principal, Terrazas) | Baja (escaleras, terreno irregular) |
| 3 | Vinicunca | 1 | Baja (altura extrema) |
| 4 | Catedral del Cusco | 1 | Alta (edificio a nivel) |

Informar con honestidad la (in)accesibilidad de cada sitio **es** parte del servicio.

---

## La app móvil (Flutter)

**Hotbar de 3 secciones**, tal como pide el brief:

1. **Inicio** — mapa del sitio por zonas + detección de llegada.
   - **Loop central (para personas ciegas):** llegada a una zona → el teléfono
     **vibra** (háptica) → se **anuncia** por el lector de pantalla → el foco va al
     botón **Escuchar descripción** → la asistente **describe** la zona con voz
     femenina es-PE y detalle sensorial (sonido, textura, escala, historia).
   - En sitio, esa llegada la dispara un **beacon BLE** (ver `firmware/`). En la
     demo, cada zona tiene un botón para **simular la llegada**.
   - El mapa muestra las zonas como nodos (también sirve a personas con
     discapacidad motriz para ubicar el recorrido).
2. **Asistente** — bot con voz femenina. **RAG sobre el corpus real** de `C:\cusco`.
   Con señal usa GPT-4o-mini (backend); sin señal, recuperación extractiva offline.
3. **Mi perfil** — preferencias de accesibilidad (alto contraste, modo oscuro,
   tamaño de texto, velocidad de voz, voz automática, vibración) + **descarga de
   paquetes sin señal** + información (incluida la línea telefónica 0800).

### Accesibilidad (WCAG 2.1 AA, screen-reader-first)
- `Semantics` en todos los controles, con etiquetas claras y orden de foco correcto.
- `SemanticsService.announce` para anunciar llegadas y vibración.
- Háptica con `HapticFeedback`; voz con `flutter_tts` (es-PE, pista de voz femenina).
- Objetivos táctiles ≥ 48 px, foco visible, alto contraste y escalado de texto.
- La accesibilidad no depende del color (insignias con texto + ícono).

### Cómo ejecutarla
```bash
cd C:\qori\mobile
flutter pub get
flutter run -d chrome        # en navegador (para verla rápido)
# o en un teléfono Android conectado:
flutter run -d android
```
Para probar **TalkBack**, ver `docs/COMO_PROBAR.md`.

### Modo online del bot (opcional)
1. Arranca el backend con tu clave:
   ```bash
   cd C:\qori\backend
   set OPENAI_API_KEY=sk-tu-clave
   node server.js
   ```
2. En `mobile/lib/main.dart`, pon `backendUrl = 'http://IP-DE-TU-PC:8080'`.
   Sin esto, el bot funciona igual en modo **offline** con el corpus descargado.

---

## Backend + RAG (`backend/server.js`)

- Node puro, **sin dependencias**.
- Al arrancar, **indexa el corpus de `C:\cusco`** (frases + idf) — el RAG que pediste.
- `POST /api/chat`: recupera las frases más relevantes (con prioridad al sitio donde
  estás) y, si hay `OPENAI_API_KEY`, se las pasa como contexto a **GPT-4o-mini**.
  Sin clave, responde en modo **extractivo** con el propio corpus.
- La clave **nunca** está en el código; se lee de la variable de entorno.

---

## Estrategia offline (cómo el bot funciona sin señal)
1. **Contenido pregenerado**: narraciones curadas por zona (`qori_content.json`),
   leídas con **TTS en el propio teléfono** (gratis, sin señal).
2. **RAG offline**: `corpus.json` (chunkeado de `C:\cusco`) permite recuperación
   extractiva en el dispositivo cuando no hay internet.
3. **Híbrido**: con señal, GPT-4o-mini + RAG en el backend; sin señal, cae a lo local
   de forma transparente.

---

## Notas honestas (hackatón)
- Beacons físicos y fotogrametría 3D dependen de permisos del **Ministerio de Cultura /
  DDC Cusco / SERNANP**. El demo funciona sin ellos (simulación) y queda listo para escalar.
- El **corpus** es de fuentes públicas (Wikipedia, MINCETUR, UNESCO, SERNANP, Wikidata).
- **Privacidad (Ley 29733):** la ubicación se procesa en el dispositivo.
- La app **complementa**, no reemplaza, a un guía o acompañante.

> **Pendiente / siguiente:** la **aplicación web** (mapa del Perú por regiones → sitio
> → visor 3D + bot) se reconstruirá con la misma estética elegante.
