# Guion de demo — Qori (3 a 4 minutos)

> **Idea fuerza:** *"Una persona ciega puede vivir y entender un sitio turístico del
> Perú, con voz y vibración, y sin depender de la señal."*

## Antes de empezar
- `cd C:\qori\backend && node server.js`
- Celular con **TalkBack activado**, app Qori abierta. Volumen alto.
- Ten lista una zona para la demo (sugerencia: **El Señor de los Temblores**, es la
  más emotiva).

## Guion

**1. El problema (30 s).**
"En el Perú, una persona ciega que visita la Catedral del Cusco depende de que
alguien le describa todo. Y en Machu Picchu o Vinicunca, donde no hay señal, ninguna
app de internet sirve. Qori resuelve las dos cosas."

**2. El loop central, con los ojos cerrados (60 s).**
- Con TalkBack, navega a la lista de zonas y activa **"Simular llegada a: El Señor de
  los Temblores"**.
- *El teléfono vibra.* "Esa vibración, en sitio, la dispara un beacon Bluetooth cuando
  la persona se acerca, incluso con la app en segundo plano y el teléfono en el
  bolsillo."
- Activa **Escuchar descripción**. Deja que la asistente describa la zona.
- Recalca: "Le describimos el **olor a cera**, el **sonido de los rezos**, la **piel
  oscurecida por el humo de siglos**. No le contamos lo que se ve: le contamos lo que
  se **vive**."

**3. Sin internet (30 s).**
- Activa **modo avión**. Repite una zona: sigue hablando.
- "Todo el contenido y la voz se generan en el propio teléfono. Offline-first. Esto
  también hace el servicio **sostenible**: casi no gasta API."

**4. El asistente (30 s).**
- Ve a **Asistente**, pregunta por voz: *"¿qué están comiendo en la última cena?"*
- Responde lo del **cuy** y la **chicha**. "Contenido curado de fuentes oficiales,
  con identidad andina."

**5. Las tres puertas + inclusión (40 s).**
- "Qori tiene tres puertas al mismo cerebro: esta **app** para personas ciegas; una
  **web 3D** para personas con discapacidad motriz, que sabrán antes de viajar si un
  sitio es transitable; y una **línea telefónica 0800** para quien no tiene
  smartphone. Nadie se queda fuera."
- Cierra: "Y para quien usa silla de ruedas, decir con honestidad que Machu Picchu
  tiene escaleras **también es accesibilidad**."

## Preguntas difíciles (respuestas)
- **"¿Y los beacons reales?"** → Firmware ESP32 listo (`firmware/`). Instalarlos en
  sitios requiere permiso del Ministerio de Cultura / DDC Cusco; el demo funciona sin
  ellos con simulación y queda listo para escalar.
- **"¿Privacidad de la ubicación?"** → Ley 29733: se procesa en el dispositivo, no se
  envía a servidores. Consentimiento explícito.
- **"¿Costo?"** → Offline-first baja el costo de API casi a cero; financiable con
  presupuesto público (Ley 29973 / CONADIS) y RSE de turismo.
- **"¿Reemplaza al guía?"** → No. Lo complementa. En terreno peligroso se advierte y
  se recomienda acompañante.
