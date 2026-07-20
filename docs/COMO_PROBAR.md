# Cómo probar Qori (app Flutter) con TalkBack

Pruébala con la pantalla apagada o los ojos cerrados y el lector de pantalla
activo: así compruebas lo que de verdad importa para una persona ciega.

## 1. Ejecutar

En el PC, con un teléfono Android conectado (Depuración USB activada):
```bash
cd C:\qori\mobile
flutter pub get
flutter run -d android
```
O para verla rápido en el navegador del PC: `flutter run -d chrome`.

## 2. Activar TalkBack (Android)
- Ajustes → Accesibilidad → TalkBack → Activar (atajo: mantén los dos botones de
  volumen 3 segundos).
- Gestos: **deslizar** derecha/izquierda para moverte entre elementos; **doble
  toque** para activar; arrastrar el dedo para explorar.

## 3. Recorrido (qué deberías oír)
1. **Inicio**: "Qori… Cusco". Arriba verás un **banner de estado del beacon**
   ("Buscando beacons cercanos…") y un **mapa real grande** con tu ubicación GPS y
   las zonas del sitio. Baja a "Elige un sitio" y elige uno (por defecto, la
   Piedra de los Doce Ángulos). Para 9 zonas, elige "Santuario de Machu Picchu".
2. En **Detección de llegada**, cada zona se anuncia: *"Simular llegada a zona 7:
   Templo del Sol, botón"*. **Doble toque** →
   - el teléfono **vibra**,
   - oyes *"Has llegado a Templo del Sol. Pulsa Escuchar descripción"*,
   - el foco salta al botón **Escuchar descripción**.
3. **Doble toque** en *Escuchar descripción* → la asistente describe la zona en voz.
4. Pestaña **Asistente**: escribe una pregunta (p. ej. *"¿por qué Vinicunca tiene
   colores?"*). La respuesta se muestra y puedes pulsar **Escuchar**. Funciona sin
   internet con el corpus descargado.
5. Pestaña **Mi perfil**: escribe **tu nombre** (aparecerá "Hola, <nombre>") y elige
   tu **perfil de accesibilidad** (Ceguera/baja visión activa voz y vibración).
   Luego activa *Alto contraste*, *Modo oscuro*, *Tamaño del texto* y *Velocidad de
   la voz*, y pulsa *Descargar* un paquete sin señal.

## 3b. Probar el BEACON real (ESP32) — el corazón para personas ciegas
1. **Carga el firmware** en el ESP32: abre `firmware/esp32_ibeacon/esp32_ibeacon.ino`
   en el Arduino IDE (Board: *ESP32 Dev Module*), elige el `SITE_MAJOR` y
   `SUBPART_MINOR` de la zona que quieras simular (tabla en el propio `.ino`;
   ej. `2` y `7` = Machu Picchu / Templo del Sol) y súbelo.
2. En el teléfono, al abrir la app **acepta los permisos** de Bluetooth y Ubicación.
   El banner pasará a *"Buscando beacons cercanos…"*.
3. **Acércate al ESP32** (a ~1–3 m). Cuando el RSSI supera el umbral, la app:
   - **vibra** sola, sin tocar nada,
   - anuncia *"Beacon detectado: Templo del Sol"*,
   - abre esa zona y (si el perfil lo activó) la describe en voz.
4. Ajuste fino: por defecto **−60 dBm ≈ 1 metro** (solo vibra cuando estás a ~1 m
   o menos, como pediste). Si en tu hardware dispara muy lejos o muy cerca, cambia
   `beacons.umbralRssi` en `lib/services.dart`: **menos** negativo (ej. −55) = hay
   que estar más cerca; **más** negativo (ej. −68) = permite algo más de distancia.
   Además exige 2 lecturas cercanas seguidas (anti-ruido).

> Nota honesta: el escaneo BLE corre con la app **abierta o en segundo plano
> reciente**. El escaneo con la app totalmente cerrada exige un *foreground
> service* nativo (trabajo aparte); para la demo del hackathon esto basta.

## 4. Checklist de accesibilidad
- [ ] Todo se usa **sin ver la pantalla**, solo con el lector.
- [ ] Cada control **dice qué hace** al enfocarlo.
- [ ] Al llegar a una zona hay **vibración** + **anuncio** de voz.
- [ ] El **foco** va al botón Escuchar tras la llegada.
- [ ] Alto contraste, modo oscuro y tamaño de texto **cambian** la interfaz.
- [ ] El bot responde **sin internet**.

## 5. iOS (VoiceOver)
Activa VoiceOver (Ajustes → Accesibilidad). Los gestos equivalen a TalkBack
(deslizar para navegar, doble toque para activar). La voz, el foco, las etiquetas
y el modo offline funcionan igual; la háptica es algo más limitada en iOS.

## 6. La aplicación WEB
La web vive en `C:\qori\web` y la sirve el backend.
```bash
cd C:\qori\backend
node server.js   # ya usa Gemini: la clave está en backend/gemini.key (fuera de git)
```
El bot usa **Gemini 2.5 Flash** (modelo `gemini-2.5-flash`). La clave se lee de
`backend/gemini.key` o de la variable `GEMINI_API_KEY`. Para cambiar de modelo:
`set GEMINI_MODEL=gemini-flash-latest`. Si no hay clave/cuota, cae a OpenAI (si
configuras `OPENAI_API_KEY`) y, en último caso, a respuestas extractivas offline.
Abre **http://localhost:8080**:
- **Inicio**: mapa real del Perú por regiones (las 25 + Callao). Solo **Cusco** está
  activa; el resto avisa "Próximamente". Click en Cusco → 4 sitios.
- **Sitio**: accesibilidad real (movilidad reducida + ciegos), zonas de Machu Picchu,
  un recuadro **"Vista 3D — en preparación"** (aún no se hace el 3D), el bot femenino
  y la **Línea MINCETUR simulada** (teclado: marcas región y sitio, y habla por voz).
- **Bot** (botón 💬 abajo a la derecha): conversa por **texto o micrófono**; responde
  con **voz femenina** (Web Speech). Usa el RAG del corpus de `C:\cusco` + **Gemini
  2.5 Flash** (clave en `backend/gemini.key`).

> Para probar la web desde el teléfono en la misma red Wi-Fi: usa la IP de tu PC
> (ej. `http://192.168.x.x:8080`). Esa misma IP es la que pones en
> `AppState.backendUrl` (en `lib/main.dart`) para activar el bot online en el móvil.
