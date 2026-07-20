import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:geolocator/geolocator.dart';
import 'models.dart';
import 'services.dart';
import 'theme.dart';
import 'screens/inicio_screen.dart';
import 'screens/asistente_screen.dart';
import 'screens/perfil_screen.dart';

void main() {
  runApp(const QoriBootstrap());
}

/// Estado global de la app (servicios + preferencias + ubicación actual).
class AppState extends ChangeNotifier {
  final content = ContentService();
  final tts = TtsService();
  final prefs = PrefsService();
  final beacons = BeaconService();
  final ubicacion = LocationService();
  late final RagService rag;

  // Cambia esto a la URL del backend para activar el bot online (GPT-4o-mini).
  String backendUrl = '';

  Sitio? sitioActual;
  Subparte? zonaActual;
  Position? posicion;
  bool cargado = false;
  bool llegadaPorBeacon = false;
  int arribos = 0; // sube en cada llegada; el shell lo usa para abrir el bot

  // Chat persistente (vive aquí, no en la pantalla: NO se reinicia al cambiar
  // de pestaña, al llegar a una zona, ni por cada mensaje enviado).
  final List<Mensaje> chat = [];
  bool botPensando = false;

  Future<void> iniciar() async {
    await prefs.init();
    await content.cargar();
    rag = RagService(content);
    if (content.faqGeneral.isNotEmpty) {
      chat.add(Mensaje(content.faqGeneral.first.r, false));
    }
    await tts.init();
    await tts.setVelocidad(prefs.velocidadVoz);
    if (prefs.voz.isNotEmpty) await tts.setVoz(prefs.voz);
    tts.onEstado = notifyListeners;
    cargado = true;
    notifyListeners();

    // Servicios de campo (no bloquean el arranque de la UI).
    // Si el usuario adoptó el UUID real de su ESP32, se usa ese; si no, el del contenido.
    beacons.targetUuid =
        prefs.beaconUuid.isNotEmpty ? prefs.beaconUuid : content.proximityUUID;
    beacons.umbralRssi = prefs.umbralRssi;
    beacons.onEstado = notifyListeners;
    beacons.onBeacon = _alDetectarBeacon;
    beacons.iniciar();

    ubicacion.onPos = (p) {
      posicion = p;
      notifyListeners();
    };
    ubicacion.iniciar();
  }

  List<Sitio> get sitios => content.sitios;

  /// Mapea un beacon (major=sitio, minor=subparte) a nuestro contenido.
  (Sitio, Subparte)? _resolverBeacon(int major, int minor) {
    // Coincidencia exacta major + minor.
    for (final s in content.sitios) {
      if (s.major != major) continue;
      for (final z in s.subpartes) {
        if (z.minor == minor) return (s, z);
      }
    }
    // Si el major coincide pero el minor no, usa la primera zona de ese sitio.
    for (final s in content.sitios) {
      if (s.major == major && s.subpartes.isNotEmpty) return (s, s.subpartes.first);
    }
    return null;
  }

  // Anti-rebote: exige 2 lecturas cercanas seguidas de la MISMA zona antes de
  // disparar, para no activarse por un pico de señal ruidoso a más de 1 metro.
  int? _candidatoClave;
  int _lecturasCercanas = 0;

  /// Llamado por el BeaconService al ver un ESP32 nuestro lo bastante cerca.
  void _alDetectarBeacon(int major, int minor, int rssi) {
    if (rssi < beacons.umbralRssi) return; // todavía a más de ~1 metro
    final res = _resolverBeacon(major, minor);
    if (res == null) return;
    final (sitio, zona) = res;
    // Evita re-disparar la misma zona mientras sigues en ella.
    if (sitioActual?.major == sitio.major && zonaActual?.minor == zona.minor) {
      return;
    }
    final clave = major * 256 + minor;
    if (_candidatoClave == clave) {
      _lecturasCercanas++;
    } else {
      _candidatoClave = clave;
      _lecturasCercanas = 1;
    }
    if (_lecturasCercanas >= 2) {
      _candidatoClave = null;
      _lecturasCercanas = 0;
      llegar(sitio, zona, porBeacon: true);
    }
  }

  /// EL LOOP CENTRAL: llegada a una zona -> vibración -> anuncio -> (voz).
  /// [porBeacon] = true cuando la disparó un beacon físico (no un toque manual).
  Future<void> llegar(Sitio sitio, Subparte zona, {bool porBeacon = false}) async {
    final mismaZona =
        sitioActual?.major == sitio.major && zonaActual?.minor == zona.minor;
    sitioActual = sitio;
    zonaActual = zona;
    llegadaPorBeacon = porBeacon;
    arribos++; // señal para que el shell abra el bot

    // Mensaje de llegada que SE GUARDA en el chat (no reinicia la conversación).
    final saludo = 'Llegaste a ${zona.nombre}. ${zona.narracion}';
    if (!mismaZona) chat.add(Mensaje(saludo, false));
    notifyListeners();

    if (prefs.vibracion) {
      await BeaconService.vibrarLlegada(); // vibración real del motor
    }
    SemanticsService.announce(
      'Has llegado a ${zona.nombre}.',
      TextDirection.ltr,
      assertiveness: Assertiveness.assertive,
    );
    // La app es para personas ciegas: el bot EMPIEZA A HABLAR solo al llegar.
    if (!mismaZona) await tts.hablar(saludo);
  }

  /// Envía un mensaje al bot. El chat persiste en el estado global.
  Future<void> enviarAlBot(String texto, {bool porVoz = false}) async {
    texto = texto.trim();
    if (texto.isEmpty) return;
    chat.add(Mensaje(texto, true));
    botPensando = true;
    notifyListeners();

    // Saludo/FAQ instantánea (sin gastar tokens).
    String? rapida;
    final q = texto.toLowerCase();
    for (final f in content.faqGeneral) {
      if (q.contains(f.p)) { rapida = f.r; break; }
    }
    final respuesta = rapida ??
        await rag.responderConIA(
          texto,
          sitioId: sitioActual?.id,
          zonaNombre: zonaActual?.nombre,
          sitioNombre: sitioActual?.nombre,
          historial: chat,
        );

    botPensando = false;
    chat.add(Mensaje(respuesta, false));
    notifyListeners();
    if (porVoz || prefs.autoVoz) await tts.hablar(respuesta);
  }

  Future<void> escucharZona() async {
    final z = zonaActual;
    if (z == null) return;
    if (tts.hablando) {
      await tts.detener();
    } else {
      await tts.hablar(z.narracion);
    }
  }

  void seleccionarSitio(Sitio s) {
    sitioActual = s;
    zonaActual = s.subpartes.length == 1 ? s.subpartes.first : null;
    notifyListeners();
  }

  // Setters de preferencias que notifican para reconstruir el tema/UI.
  void setOscuro(bool v) { prefs.oscuro = v; notifyListeners(); }
  void setAltoContraste(bool v) { prefs.altoContraste = v; notifyListeners(); }
  void setEscalaTexto(double v) { prefs.escalaTexto = v; notifyListeners(); }
  void setAutoVoz(bool v) { prefs.autoVoz = v; notifyListeners(); }
  void setVibracion(bool v) { prefs.vibracion = v; notifyListeners(); }
  Future<void> setVelocidadVoz(double v) async {
    prefs.velocidadVoz = v; await tts.setVelocidad(v); notifyListeners();
  }
  Future<void> setVoz(String v) async {
    prefs.voz = v; await tts.setVoz(v); notifyListeners();
  }
  void marcarDescargado(String id) {
    final s = prefs.descargados..add(id);
    prefs.descargados = s;
    notifyListeners();
  }

  void setNombre(String v) {
    prefs.nombre = v.trim();
    notifyListeners();
  }

  void setUmbralRssi(int v) {
    prefs.umbralRssi = v;
    beacons.umbralRssi = v;
    notifyListeners();
  }

  /// Adopta el UUID del iBeacon más fuerte detectado como el de Qori.
  /// Útil cuando tu ESP32 emite un UUID distinto (o invertido) al esperado.
  void adoptarUuidDetectado() {
    final u = beacons.ultimoUuidRaw;
    if (u == null) return;
    prefs.beaconUuid = u;
    beacons.targetUuid = u;
    notifyListeners();
  }

  /// Vuelve al UUID por defecto del proyecto.
  void restablecerUuid() {
    prefs.beaconUuid = '';
    beacons.targetUuid = content.proximityUUID;
    notifyListeners();
  }

  bool get usandoUuidPropio => prefs.beaconUuid.isNotEmpty;

  /// Al elegir un perfil de accesibilidad, aplicamos ajustes sensatos por
  /// defecto (el usuario siempre los puede cambiar después).
  Future<void> setTipoPerfil(String tipo) async {
    prefs.tipoPerfil = tipo;
    switch (tipo) {
      case 'visual': // ceguera o baja visión
        prefs.autoVoz = true;
        prefs.vibracion = true;
        break;
      case 'lectura': // lectura fácil
        prefs.autoVoz = true;
        if (prefs.escalaTexto < 1.2) prefs.escalaTexto = 1.3;
        break;
      case 'motora':
      case 'auditiva':
        break;
    }
    notifyListeners();
  }
}

/// Provee el AppState a todo el árbol.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope(
      {super.key, required AppState super.notifier, required super.child});
  static AppState of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

class QoriBootstrap extends StatefulWidget {
  const QoriBootstrap({super.key});
  @override
  State<QoriBootstrap> createState() => _QoriBootstrapState();
}

class _QoriBootstrapState extends State<QoriBootstrap> {
  final app = AppState();

  @override
  void initState() {
    super.initState();
    app.iniciar();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: app,
      child: AnimatedBuilder(
        animation: app,
        builder: (context, _) {
          final oscuro = app.cargado ? app.prefs.oscuro : false;
          final contraste = app.cargado ? app.prefs.altoContraste : false;
          return MaterialApp(
            title: 'Qori',
            debugShowCheckedModeBanner: false,
            // Declara español: TalkBack/VoiceOver leen con voz en español.
            locale: const Locale('es'),
            supportedLocales: const [Locale('es'), Locale('es', 'PE')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: QoriTheme.build(oscuro: oscuro, altoContraste: contraste),
            builder: (context, child) {
              final escala = app.cargado ? app.prefs.escalaTexto : 1.0;
              return MediaQuery.withClampedTextScaling(
                minScaleFactor: escala,
                maxScaleFactor: escala,
                child: child!,
              );
            },
            home: app.cargado ? const HomeShell() : const _Cargando(),
          );
        },
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(
          label: 'Cargando Qori',
          child: const CircularProgressIndicator(),
        ),
      ),
    );
  }
}

/// Shell con la barra inferior de 3 secciones (hotbar).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _idx = 0;
  AppState? _app;
  int _ultArribos = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = AppScope.of(context);
    if (!identical(_app, a)) {
      _app?.removeListener(_onApp);
      _app = a;
      _ultArribos = a.arribos;
      _app!.addListener(_onApp);
    }
  }

  // Al LLEGAR a una zona (beacon o toque en el mapa), abre el bot para hablar.
  void _onApp() {
    final a = _app;
    if (a == null) return;
    if (a.arribos != _ultArribos) {
      _ultArribos = a.arribos;
      if (_idx != 1) setState(() => _idx = 1);
    }
  }

  @override
  void dispose() {
    _app?.removeListener(_onApp);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const pantallas = [InicioScreen(), AsistenteScreen(), PerfilScreen()];
    return Scaffold(
      body: SafeArea(bottom: false, child: pantallas[_idx]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _idx,
        onDestinationSelected: (i) => setState(() => _idx = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Inicio',
            tooltip: 'Inicio: dónde estás y detección de llegada',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum),
            label: 'Asistente',
            tooltip: 'Asistente de voz Qori',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Mi perfil',
            tooltip: 'Mi perfil y descargas sin señal',
          ),
        ],
      ),
    );
  }
}
