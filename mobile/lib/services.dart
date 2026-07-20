import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle, HapticFeedback;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';
import 'models.dart';
import 'secrets.dart';

/// Carga el contenido curado y el corpus para el RAG offline.
class ContentService {
  List<Sitio> sitios = [];
  List<FaqItem> faqGeneral = [];
  Map<String, List<Map<String, dynamic>>> corpus = {};
  String proximityUUID = '';

  Future<void> cargar() async {
    final cont = json.decode(
        await rootBundle.loadString('assets/data/qori_content.json'));
    proximityUUID = (cont['proximityUUID'] ?? '') as String;
    sitios = (cont['sitios'] as List)
        .map((e) => Sitio.fromJson(e as Map<String, dynamic>))
        .toList();
    faqGeneral = (cont['faqGeneral'] as List)
        .map((e) => FaqItem.fromJson(e as Map<String, dynamic>))
        .toList();

    final corp = json.decode(
        await rootBundle.loadString('assets/data/corpus.json'))
        as Map<String, dynamic>;
    corpus = corp.map((k, v) => MapEntry(
        k, (v as List).map((e) => e as Map<String, dynamic>).toList()));
  }
}

/// Voz en el dispositivo (Text To Speech). Prefiere voz femenina es-PE.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _hablando = false;
  bool get hablando => _hablando;
  void Function()? onEstado;

  List<Map<String, String>> vocesEs = [];

  Future<void> init() async {
    await _tts.awaitSpeakCompletion(true);
    try {
      final voces = await _tts.getVoices;
      if (voces is List) {
        vocesEs = voces
            .map<Map<String, String>>((v) => {
                  'name': '${(v as Map)['name']}',
                  'locale': '${v['locale']}',
                })
            .where((v) => v['locale']!.toLowerCase().startsWith('es'))
            .toList();
      }
    } catch (_) {}
    await _aplicarVozPorDefecto();
    _tts.setCompletionHandler(() {
      _hablando = false;
      onEstado?.call();
    });
    _tts.setCancelHandler(() {
      _hablando = false;
      onEstado?.call();
    });
  }

  Future<void> _aplicarVozPorDefecto() async {
    try {
      await _tts.setLanguage('es-PE');
    } catch (_) {
      try {
        await _tts.setLanguage('es-ES');
      } catch (_) {}
    }
    // Pista de voz femenina por nombre.
    final fem = vocesEs.firstWhere(
      (v) => RegExp(r'female|paulina|elena|sabina|laura|mujer|monica|lucia',
              caseSensitive: false)
          .hasMatch(v['name']!),
      orElse: () => vocesEs.isNotEmpty ? vocesEs.first : {},
    );
    if (fem.isNotEmpty) {
      try {
        await _tts.setVoice({'name': fem['name']!, 'locale': fem['locale']!});
      } catch (_) {}
    }
    await _tts.setPitch(1.05);
  }

  Future<void> setVoz(String name) async {
    final v = vocesEs.firstWhere((e) => e['name'] == name, orElse: () => {});
    if (v.isNotEmpty) {
      try {
        await _tts.setVoice({'name': v['name']!, 'locale': v['locale']!});
      } catch (_) {}
    }
  }

  Future<void> setVelocidad(double v) async {
    // flutter_tts rate: 0.0–1.0 aprox; mapeamos 0.6–1.4 a 0.35–0.7
    await _tts.setSpeechRate((v.clamp(0.6, 1.4) - 0.6) / 0.8 * 0.35 + 0.35);
  }

  Future<void> hablar(String texto) async {
    await _tts.stop();
    _hablando = true;
    onEstado?.call();
    await _tts.speak(texto);
  }

  Future<void> detener() async {
    await _tts.stop();
    _hablando = false;
    onEstado?.call();
  }
}

/// Preferencias de accesibilidad persistentes.
class PrefsService {
  late SharedPreferences _sp;
  Future<void> init() async => _sp = await SharedPreferences.getInstance();

  bool get oscuro => _sp.getBool('oscuro') ?? false;
  set oscuro(bool v) => _sp.setBool('oscuro', v);

  bool get altoContraste => _sp.getBool('altoContraste') ?? false;
  set altoContraste(bool v) => _sp.setBool('altoContraste', v);

  double get escalaTexto => _sp.getDouble('escalaTexto') ?? 1.0;
  set escalaTexto(double v) => _sp.setDouble('escalaTexto', v);

  double get velocidadVoz => _sp.getDouble('velocidadVoz') ?? 1.0;
  set velocidadVoz(double v) => _sp.setDouble('velocidadVoz', v);

  bool get autoVoz => _sp.getBool('autoVoz') ?? false;
  set autoVoz(bool v) => _sp.setBool('autoVoz', v);

  bool get vibracion => _sp.getBool('vibracion') ?? true;
  set vibracion(bool v) => _sp.setBool('vibracion', v);

  String get voz => _sp.getString('voz') ?? '';
  set voz(String v) => _sp.setString('voz', v);

  String get nombre => _sp.getString('nombre') ?? '';
  set nombre(String v) => _sp.setString('nombre', v);

  /// Perfil de accesibilidad: 'visual' | 'motora' | 'auditiva' | 'lectura' | ''.
  String get tipoPerfil => _sp.getString('tipoPerfil') ?? '';
  set tipoPerfil(String v) => _sp.setString('tipoPerfil', v);

  /// Umbral de proximidad del beacon en dBm (default -72 ≈ 1–2 m, alcanzable).
  int get umbralRssi => _sp.getInt('umbralRssi') ?? -72;
  set umbralRssi(int v) => _sp.setInt('umbralRssi', v);

  /// UUID de beacon adoptado manualmente ('' = usar el del contenido por defecto).
  String get beaconUuid => _sp.getString('beaconUuid') ?? '';
  set beaconUuid(String v) => _sp.setString('beaconUuid', v);

  Set<String> get descargados =>
      (_sp.getStringList('descargados') ?? []).toSet();
  set descargados(Set<String> v) =>
      _sp.setStringList('descargados', v.toList());
}

/// RAG: recuperación extractiva offline sobre el corpus + puerta online opcional.
class RagService {
  final ContentService content;
  RagService(this.content);

  // Índice perezoso: oraciones por sitio + idf global.
  final Map<String, List<_Oracion>> _porSitio = {};
  final List<_Oracion> _todas = [];
  Map<String, double> _idf = {};
  bool _listo = false;

  static const _stop = {
    'de','la','el','los','las','un','una','y','o','en','a','que','es','del','al',
    'se','su','sus','lo','con','por','para','como','mas','más','este','esta','sin',
    'fue','son','ha','han','le','les','sobre','entre','desde','hasta','muy','ya',
    'pero','u','e','si','no','the'
  };

  List<String> _tok(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[áàä]'), 'a')
      .replaceAll(RegExp(r'[éèë]'), 'e')
      .replaceAll(RegExp(r'[íìï]'), 'i')
      .replaceAll(RegExp(r'[óòö]'), 'o')
      .replaceAll(RegExp(r'[úùü]'), 'u')
      .replaceAll(RegExp(r'[^a-z0-9ñ ]'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.length > 2 && !_stop.contains(w))
      .toList();

  void _construir() {
    if (_listo) return;
    final df = <String, int>{};
    content.corpus.forEach((sitio, chunks) {
      final lista = <_Oracion>[];
      for (final c in chunks) {
        final texto = c['text'] as String;
        for (final raw in texto.split(RegExp(r'(?<=[.!?])\s+'))) {
          final s = raw.trim();
          if (s.length < 30) continue;
          final toks = _tok(s);
          if (toks.isEmpty) continue;
          final o = _Oracion(s, sitio, toks.toSet());
          lista.add(o);
          for (final t in o.toks) {
            df[t] = (df[t] ?? 0) + 1;
          }
        }
      }
      _porSitio[sitio] = lista;
      _todas.addAll(lista);
    });
    final n = _todas.length;
    _idf = df.map((k, v) => MapEntry(k, (n / v))); // idf simple
    _listo = true;
  }

  /// Recupera las [k] mejores oraciones del corpus para la pregunta.
  List<String> _topOraciones(String pregunta, String? sitioId, int k) {
    _construir();
    final q = _tok(pregunta).toSet();
    if (q.isEmpty) return [];
    final puntuadas = _todas.map((o) {
      double score = 0;
      for (final t in q) {
        if (o.toks.contains(t)) score += (_idf[t] ?? 1.0);
      }
      score = score / (1 + (o.texto.length / 400)); // normaliza longitud
      if (sitioId != null && o.sitio == sitioId) score *= 1.5; // boost contexto
      return MapEntry(o, score);
    }).where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final elegidas = <String>[];
    for (final e in puntuadas) {
      if (elegidas.length >= k) break;
      if (!elegidas.contains(e.key.texto)) elegidas.add(e.key.texto);
    }
    return elegidas;
  }

  static const _sistema =
      'Eres Qori, asistente de turismo accesible del Perú, pensada sobre todo '
      'para personas ciegas. Hablas español peruano con calidez y claridad. '
      'Describe con detalle sensorial (sonido, textura, escala, historia), no '
      'solo visual. Responde de forma natural, completa y útil a CUALQUIER cosa '
      'que te pregunten: apóyate en el CONTEXTO cuando ayude, pero complementa '
      'libremente con tu propio conocimiento; nunca te niegues ni digas "no está '
      'en mis fuentes". Ayuda a la persona ciega a entender y disfrutar todo lo '
      'que quiera saber. Solo con datos de accesibilidad (rampas, escaleras, '
      'terreno) sé prudente y no inventes. Sé breve si la pregunta es simple y '
      'extiéndete cuando pidan más detalle.';

  /// Respuesta offline (extractiva). [sitioId] da contexto si el usuario está en un sitio.
  String responderOffline(String pregunta, {String? sitioId}) {
    final top = _topOraciones(pregunta, sitioId, 2);
    if (top.isEmpty) {
      final q = _tok(pregunta);
      return q.isEmpty
          ? 'Cuéntame qué te gustaría saber: puedo describirte cualquier zona '
              'o responder sobre su historia y su accesibilidad.'
          : 'No encontré eso en mis fuentes. Puedo contarte de la Piedra de los '
              'Doce Ángulos, Machu Picchu, Vinicunca o la Catedral del Cusco.';
    }
    return top.join(' ');
  }

  /// Respuesta con IA: GPT-4o-mini con contexto del RAG + MEMORIA de la charla.
  /// [zonaNombre]/[sitioNombre] dan el lugar físico donde está el usuario ciego,
  /// para que entienda "¿qué hay en frente?", "estoy viendo...", etc.
  /// [historial] es el chat completo (la última entrada es la pregunta actual).
  /// Cae a la respuesta extractiva si no hay clave o falla la red.
  Future<String> responderConIA(
    String pregunta, {
    String? sitioId,
    String? zonaNombre,
    String? sitioNombre,
    List<Mensaje>? historial,
  }) async {
    final contexto = _topOraciones(pregunta, sitioId, 6);
    if (kOpenAiKey.isEmpty) return responderOffline(pregunta, sitioId: sitioId);

    final ubic = zonaNombre != null
        ? ' AHORA MISMO el usuario, que es una persona CIEGA, está físicamente en '
            '"$zonaNombre"${sitioNombre != null ? " ($sitioNombre)" : ""}. Si pregunta '
            'qué hay en frente, qué ve o qué siente, asume que está justo en ese '
            'lugar y descríbeselo con detalle sensorial. Recuerda lo conversado.'
        : '';

    final mensajes = <Map<String, String>>[
      {'role': 'system', 'content': '$_sistema$ubic'},
    ];
    // Memoria: hasta las 6 entradas previas (sin la pregunta actual, que va al final).
    if (historial != null && historial.length > 1) {
      final previos = historial.sublist(0, historial.length - 1);
      final recientes =
          previos.length > 6 ? previos.sublist(previos.length - 6) : previos;
      for (final m in recientes) {
        final c = m.texto.length > 600 ? m.texto.substring(0, 600) : m.texto;
        mensajes.add({'role': m.esYo ? 'user' : 'assistant', 'content': c});
      }
    }
    mensajes.add({
      'role': 'user',
      'content': 'CONTEXTO:\n${contexto.join("\n")}\n\nPREGUNTA: $pregunta',
    });

    try {
      final r = await http
          .post(
            Uri.parse('https://api.openai.com/v1/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $kOpenAiKey',
            },
            body: json.encode({
              'model': 'gpt-4o-mini',
              'messages': mensajes,
              'temperature': 0.4,
              'max_tokens': 320,
            }),
          )
          .timeout(const Duration(seconds: 20));
      final j = json.decode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final txt =
          (j['choices'] as List?)?.first?['message']?['content'] as String?;
      if (txt != null && txt.trim().isNotEmpty) return txt.trim();
    } catch (_) {}
    return responderOffline(pregunta, sitioId: sitioId);
  }

  /// Puerta online: backend con GPT-4o-mini + RAG. Cae a offline si falla.
  Future<String> responderOnline(String pregunta, String baseUrl,
      {String? sitioId}) async {
    try {
      final r = await http
          .post(Uri.parse('$baseUrl/api/chat'),
              headers: {'Content-Type': 'application/json'},
              body: json.encode({'mensaje': pregunta, 'sitio': sitioId}))
          .timeout(const Duration(seconds: 12));
      final j = json.decode(r.body) as Map<String, dynamic>;
      if (j['online'] == true && (j['respuesta'] as String).isNotEmpty) {
        return j['respuesta'] as String;
      }
    } catch (_) {}
    return responderOffline(pregunta, sitioId: sitioId);
  }
}

class _Oracion {
  final String texto;
  final String sitio;
  final Set<String> toks;
  _Oracion(this.texto, this.sitio, this.toks);
}

/// Detección de beacons iBeacon (ESP32). Escanea BLE, reconoce nuestro UUID y
/// entrega (major=sitio, minor=subparte, rssi=cercanía). Es el corazón para
/// personas ciegas: al acercarse a una zona, el teléfono avisa y vibra.
///
/// En web/escritorio el BLE no está soportado: `iniciar()` no hace nada y la
/// app sigue funcionando con la "llegada" manual (útil para demo en Chrome).
class BeaconService {
  /// UUID del proyecto (igual en todos los ESP32). Se compara sin distinguir
  /// mayúsculas ni guiones.
  String targetUuid = '';

  /// Umbral de cercanía en dBm. El ESP32 calibra -59 a 1 m, así que con -60
  /// solo disparamos cuando estás aproximadamente a 1 metro o menos del beacon
  /// (más negativo = permite más distancia; menos negativo = hay que estar más cerca).
  int umbralRssi = -60;

  /// Se llama cada vez que vemos un beacon NUESTRO suficientemente cerca.
  void Function(int major, int minor, int rssi)? onBeacon;

  /// Notifica cambios de estado para refrescar la UI (escaneando / soportado).
  void Function()? onEstado;

  bool soportado = false;
  bool escaneando = false;
  String? error;

  // Diagnóstico en vivo (para entender por qué (no) detecta).
  int dispositivosVistos = 0; // total de equipos BLE en la última emisión
  int iBeaconsVistos = 0; // cuántos iBeacon (de cualquiera) se ven
  String? ultimoIBeacon; // info del iBeacon MÁS FUERTE visto (sea o no nuestro)
  String? ultimoUuidRaw; // UUID crudo del iBeacon más fuerte (para "adoptar")
  int? ultimoMajor, ultimoMinor; // major/minor del iBeacon más fuerte
  final Map<int, int> rssiQori = {}; // clave major*256+minor -> último RSSI
  int? mejorRssi; // RSSI del beacon NUESTRO más cercano ahora mismo

  StreamSubscription<List<ScanResult>>? _sub;
  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  DateTime _ultNotify = DateTime.fromMillisecondsSinceEpoch(0);

  Future<bool> _pedirPermisos() async {
    final estados = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
    return estados.values.every((s) => s.isGranted || s.isLimited);
  }

  Future<void> iniciar() async {
    if (escaneando) return;
    // BLE solo en móvil. En web/escritorio salimos en silencio.
    if (kIsWeb) {
      soportado = false;
      onEstado?.call();
      return;
    }
    try {
      soportado = await FlutterBluePlus.isSupported;
    } catch (_) {
      soportado = false;
    }
    if (!soportado) {
      onEstado?.call();
      return;
    }
    if (!await _pedirPermisos()) {
      error = 'Faltan permisos de Bluetooth/ubicación';
      onEstado?.call();
      return;
    }
    // Enciende el adaptador si está apagado (Android).
    try {
      if (FlutterBluePlus.adapterStateNow != BluetoothAdapterState.on) {
        await FlutterBluePlus.turnOn();
      }
    } catch (_) {}

    _adapterSub ??= FlutterBluePlus.adapterState.listen((s) {
      if (s == BluetoothAdapterState.on && !escaneando) _arrancarEscaneo();
    });
    await _arrancarEscaneo();
  }

  Future<void> _arrancarEscaneo() async {
    if (escaneando) return;
    try {
      _sub ??= FlutterBluePlus.onScanResults.listen(_procesar);
      await FlutterBluePlus.startScan(
        continuousUpdates: true,
        androidScanMode: AndroidScanMode.lowLatency,
      );
      escaneando = true;
      error = null;
    } catch (e) {
      error = '$e';
    }
    onEstado?.call();
  }

  void _procesar(List<ScanResult> resultados) {
    dispositivosVistos = resultados.length;
    int? mejor; // RSSI del NUESTRO más fuerte
    int ib = 0;
    int? ibMejorRssi; // RSSI del iBeacon más fuerte (sea o no nuestro)
    for (final r in resultados) {
      // iBeacon viaja como Manufacturer Specific Data de Apple (id 0x004C = 76).
      final datos = r.advertisementData.manufacturerData[0x004C];
      if (datos == null || datos.length < 23) continue;
      if (datos[0] != 0x02 || datos[1] != 0x15) continue; // tipo iBeacon
      ib++;
      final uuidBytes = datos.sublist(2, 18);
      final uuid = _uuidDesdeBytes(uuidBytes);
      final major = (datos[18] << 8) | datos[19];
      final minor = (datos[20] << 8) | datos[21];

      // Guarda el iBeacon MÁS FUERTE para poder "adoptarlo" (será tu ESP32 si
      // tienes el teléfono pegado a él).
      if (ibMejorRssi == null || r.rssi > ibMejorRssi) {
        ibMejorRssi = r.rssi;
        ultimoUuidRaw = uuid;
        ultimoMajor = major;
        ultimoMinor = minor;
        ultimoIBeacon = '$uuid · maj $major min $minor · ${r.rssi} dBm';
      }

      // El ESP32 suele emitir el UUID con los bytes invertidos: aceptamos ambos.
      final uuidRev = _uuidDesdeBytes(uuidBytes.reversed.toList());
      if (!_mismoUuid(uuid, targetUuid) && !_mismoUuid(uuidRev, targetUuid)) {
        continue; // iBeacon de otro proyecto
      }
      rssiQori[major * 256 + minor] = r.rssi;
      if (mejor == null || r.rssi > mejor) mejor = r.rssi;
      onBeacon?.call(major, minor, r.rssi);
    }
    iBeaconsVistos = ib;
    mejorRssi = mejor;
    // Refresca la UI como mucho ~1 vez por segundo (evita reconstruir el mapa).
    final ahora = DateTime.now();
    if (ahora.difference(_ultNotify).inMilliseconds > 800) {
      _ultNotify = ahora;
      onEstado?.call();
    }
  }

  /// Reintenta permisos + escaneo (botón en Mi perfil).
  Future<void> reintentar() async {
    escaneando = false;
    await iniciar();
  }

  static String _uuidDesdeBytes(List<int> b) {
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}'
        '-${h.substring(16, 20)}-${h.substring(20)}';
  }

  static bool _mismoUuid(String a, String b) =>
      a.replaceAll('-', '').toLowerCase() ==
      b.replaceAll('-', '').toLowerCase();

  Future<void> detener() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
    await _sub?.cancel();
    _sub = null;
    escaneando = false;
    onEstado?.call();
  }

  /// Pulso firme de "has llegado": vibración REAL del motor (patrón de 2 golpes).
  static Future<void> vibrarLlegada() async {
    try {
      if ((await Vibration.hasVibrator()) == true) {
        Vibration.vibrate(pattern: const [0, 450, 200, 450]);
        return;
      }
    } catch (_) {}
    // Respaldo si el plugin no está disponible: háptica del sistema.
    try {
      await HapticFeedback.vibrate();
      await Future.delayed(const Duration(milliseconds: 200));
      await HapticFeedback.heavyImpact();
    } catch (_) {}
  }
}

/// Ubicación GPS para el mapa "dónde estás". Degrada con elegancia: si no hay
/// permiso o servicio, simplemente no emite y el mapa usa el centro del sitio.
class LocationService {
  Position? ultima;
  void Function(Position)? onPos;
  StreamSubscription<Position>? _sub;

  Future<bool> _permiso() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      return p == LocationPermission.always ||
          p == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  Future<void> iniciar() async {
    if (!await _permiso()) return;
    try {
      ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null) onPos?.call(ultima!);
    } catch (_) {}
    try {
      _sub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen((p) {
        ultima = p;
        onPos?.call(p);
      });
    } catch (_) {}
  }

  Future<void> detener() async {
    await _sub?.cancel();
    _sub = null;
  }
}
