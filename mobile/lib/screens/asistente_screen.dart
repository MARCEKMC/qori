import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../main.dart';

class AsistenteScreen extends StatefulWidget {
  const AsistenteScreen({super.key});
  @override
  State<AsistenteScreen> createState() => _AsistenteScreenState();
}

class _AsistenteScreenState extends State<AsistenteScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  int _ultCount = -1;

  // Voz: reconocimiento (hablarle al bot).
  final SpeechToText _speech = SpeechToText();
  bool _speechDisponible = false;
  bool _escuchando = false;

  @override
  void initState() {
    super.initState();
    _initVoz();
  }

  @override
  void dispose() {
    _speech.stop();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _initVoz() async {
    try {
      _speechDisponible = await _speech.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            if (mounted) setState(() => _escuchando = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _escuchando = false);
        },
      );
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _toggleMic() async {
    final app = AppScope.of(context);
    if (_escuchando) {
      await _speech.stop();
      if (mounted) setState(() => _escuchando = false);
      return;
    }
    if (!_speechDisponible) {
      await _initVoz();
      if (!_speechDisponible) return;
    }
    await app.tts.detener(); // callamos a la asistente para escuchar
    setState(() => _escuchando = true);
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        partialResults: false,
        localeId: 'es_PE',
      ),
      onResult: (r) {
        if (r.finalResult && r.recognizedWords.trim().isNotEmpty) {
          app.enviarAlBot(r.recognizedWords, porVoz: true); // responde y habla
        }
      },
    );
  }

  void _enviarTexto() {
    final t = _ctrl.text;
    _ctrl.clear();
    AppScope.of(context).enviarAlBot(t);
  }

  void _alFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.ease);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final chat = app.chat;

    // Auto-scroll cuando llega un mensaje nuevo.
    final total = chat.length + (app.botPensando ? 1 : 0);
    if (total != _ultCount) {
      _ultCount = total;
      _alFinal();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          child: Row(
            children: [
              Text('Asistente',
                  style: Theme.of(context).textTheme.displaySmall),
              const Spacer(),
              if (app.zonaActual != null)
                Flexible(
                  child: Semantics(
                    label: 'Estás en ${app.zonaActual!.nombre}',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.place, size: 15, color: cs.primary),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(app.zonaActual!.nombre,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: cs.primary)),
                        ),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: chat.length + (app.botPensando ? 1 : 0),
            itemBuilder: (context, i) {
              if (app.botPensando && i == chat.length) {
                return const _Burbuja(
                    texto: '…', esYo: false, escribiendo: true);
              }
              final m = chat[i];
              return _Burbuja(texto: m.texto, esYo: m.esYo);
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _enviarTexto(),
                    decoration: const InputDecoration(
                      hintText: 'Escribe o habla tu pregunta…',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Botón de micrófono: háblale al bot.
                Semantics(
                  button: true,
                  label: _escuchando
                      ? 'Escuchando. Toca para detener.'
                      : 'Hablar por voz con Qori',
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: FilledButton(
                      onPressed: _toggleMic,
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: const CircleBorder(),
                        backgroundColor: _escuchando
                            ? const Color(0xFFB2552F)
                            : cs.secondary,
                      ),
                      child: Icon(_escuchando ? Icons.mic : Icons.mic_none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'Enviar pregunta',
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: FilledButton(
                      onPressed: _enviarTexto,
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: const CircleBorder(),
                      ),
                      child: const Icon(Icons.send),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Burbuja extends StatelessWidget {
  final String texto;
  final bool esYo;
  final bool escribiendo;
  const _Burbuja(
      {required this.texto, required this.esYo, this.escribiendo = false});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: esYo ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.82),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: esYo ? cs.primary : cs.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(esYo ? 18 : 4),
            bottomRight: Radius.circular(esYo ? 4 : 18),
          ),
          border: esYo
              ? null
              : Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: '${esYo ? "Tú" : "Qori"}: $texto',
              child: ExcludeSemantics(
                child: Text(
                  texto,
                  style: TextStyle(
                    height: 1.5,
                    fontSize: 16,
                    color: esYo ? cs.onPrimary : cs.onSurface,
                  ),
                ),
              ),
            ),
            if (!esYo && !escribiendo) ...[
              const SizedBox(height: 6),
              Semantics(
                button: true,
                label: 'Escuchar esta respuesta en voz',
                child: ExcludeSemantics(
                  child: InkWell(
                    onTap: () => app.tts.hablar(texto),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.volume_up, size: 18, color: cs.primary),
                        const SizedBox(width: 6),
                        Text('Escuchar',
                            style: TextStyle(
                                color: cs.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13)),
                      ]),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
