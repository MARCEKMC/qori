import 'package:flutter/material.dart';
import '../main.dart';
import '../models.dart';
import '../widgets/common.dart';

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
      children: [
        Text('Mi perfil', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 6),
        Text('Ajusta la app a tu medida y descarga el contenido para usarlo sin señal.',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 20),

        // Identidad: nombre + perfil de accesibilidad.
        const _PerfilHeader(),
        const SizedBox(height: 24),

        // Preferencias de accesibilidad.
        const SectionHeader('Accesibilidad'),
        const SizedBox(height: 12),
        _Tarjeta(children: [
          _SwitchPref(
            titulo: 'Leer la descripción al llegar',
            subtitulo: 'La asistente habla automáticamente al llegar a una zona',
            valor: app.prefs.autoVoz,
            onChanged: app.setAutoVoz,
          ),
          const Divider(),
          _SwitchPref(
            titulo: 'Vibrar al llegar',
            subtitulo: 'Aviso háptico cuando entras a una zona',
            valor: app.prefs.vibracion,
            onChanged: app.setVibracion,
          ),
          const Divider(),
          _SwitchPref(
            titulo: 'Alto contraste',
            subtitulo: 'Colores extremos para baja visión',
            valor: app.prefs.altoContraste,
            onChanged: app.setAltoContraste,
          ),
          const Divider(),
          _SwitchPref(
            titulo: 'Modo oscuro',
            subtitulo: 'Fondo oscuro, menos brillo',
            valor: app.prefs.oscuro,
            onChanged: app.setOscuro,
          ),
        ]),
        const SizedBox(height: 16),

        // Texto y voz.
        _Tarjeta(children: [
          _SliderPref(
            titulo: 'Tamaño del texto',
            valor: app.prefs.escalaTexto,
            min: 1.0,
            max: 1.6,
            divisiones: 6,
            etiqueta: (v) => v <= 1.05
                ? 'Normal'
                : v <= 1.3
                    ? 'Grande'
                    : 'Muy grande',
            onChanged: app.setEscalaTexto,
          ),
          const Divider(),
          _SliderPref(
            titulo: 'Velocidad de la voz',
            valor: app.prefs.velocidadVoz,
            min: 0.6,
            max: 1.4,
            divisiones: 8,
            etiqueta: (v) =>
                v < 0.85 ? 'Lenta' : (v > 1.15 ? 'Rápida' : 'Normal'),
            onChanged: (v) => app.setVelocidadVoz(v),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Probar la voz de la asistente',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
                OutlinedButton.icon(
                  onPressed: () => app.tts.hablar(
                      'Hola, soy Qori. Así sonará tu asistente en los sitios de Cusco.'),
                  icon: const Icon(Icons.volume_up, size: 18),
                  label: const Text('Probar'),
                ),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 24),

        // Paquetes sin señal.
        const SectionHeader('Paquetes sin señal',
            subtitulo:
                'Descarga descripciones y datos para usarlos sin internet. '
                'La voz se genera en tu propio teléfono.'),
        const SizedBox(height: 12),
        _Tarjeta(
          children: [
            for (var i = 0; i < app.sitios.length; i++) ...[
              if (i > 0) const Divider(),
              _PaqueteTile(sitio: app.sitios[i]),
            ],
          ],
        ),
        const SizedBox(height: 24),

        // Diagnóstico y calibración del beacon.
        const SectionHeader('Beacons (detección por proximidad)',
            subtitulo:
                'Estado del escaneo Bluetooth y distancia a la que se activa.'),
        const SizedBox(height: 12),
        const _BeaconDiag(),
        const SizedBox(height: 24),

        // Acerca de + línea telefónica.
        const SectionHeader('Acerca de Qori'),
        const SizedBox(height: 12),
        _Tarjeta(children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Qori es un servicio público de turismo accesible para el Perú, '
              'pensado principalmente para personas ciegas. Diseño offline-first '
              'y compatible con TalkBack y VoiceOver.',
              style: TextStyle(height: 1.5),
            ),
          ),
          const Divider(),
          _InfoLinea(
            icono: Icons.phone_in_talk,
            titulo: 'Línea telefónica gratuita',
            texto:
                'Para quienes no tienen smartphone, Qori propone una línea 0800 '
                'operada por el Estado: marcas el departamento y el sitio con el '
                'teclado y conversas con la asistente.',
          ),
          const Divider(),
          _InfoLinea(
            icono: Icons.bluetooth_searching,
            titulo: 'Beacons en sitio',
            texto:
                'En cada zona se instala un beacon Bluetooth que avisa tu llegada '
                'y hace vibrar el teléfono, incluso con la app en segundo plano.',
          ),
        ]),
        const SizedBox(height: 16),
        const AvisoSeguridad(),
      ],
    );
  }
}

class _PaqueteTile extends StatelessWidget {
  final Sitio sitio;
  const _PaqueteTile({required this.sitio});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final descargado = app.prefs.descargados.contains(sitio.id);
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sitio.nombre,
                    style: Theme.of(context).textTheme.titleMedium),
                Text(
                    descargado
                        ? 'Descargado · disponible sin señal'
                        : '${sitio.subpartes.length} '
                            '${sitio.subpartes.length == 1 ? "zona" : "zonas"} · texto y voz',
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (descargado)
            Semantics(
              label: '${sitio.nombre} descargado',
              child: Icon(Icons.check_circle, color: cs.primary),
            )
          else
            Semantics(
              button: true,
              label: 'Descargar paquete de ${sitio.nombre}',
              child: ExcludeSemantics(
                child: OutlinedButton.icon(
                  onPressed: () {
                    app.marcarDescargado(sitio.id);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content:
                          Text('Paquete de ${sitio.nombre} descargado. '
                              'Disponible sin señal.'),
                    ));
                  },
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text('Descargar'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Opciones de perfil de accesibilidad.
const _perfiles = [
  ('visual', 'Ceguera o baja visión', Icons.visibility_off),
  ('motora', 'Discapacidad motriz', Icons.accessible),
  ('auditiva', 'Discapacidad auditiva', Icons.hearing_disabled),
  ('lectura', 'Lectura fácil', Icons.menu_book),
];

class _PerfilHeader extends StatefulWidget {
  const _PerfilHeader();
  @override
  State<_PerfilHeader> createState() => _PerfilHeaderState();
}

class _PerfilHeaderState extends State<_PerfilHeader> {
  final TextEditingController _nombre = TextEditingController();
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_init) {
      _nombre.text = AppScope.of(context).prefs.nombre;
      _init = true;
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  String _iniciales(String n) {
    final partes = n.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (partes.isEmpty) return '';
    final i = partes.map((p) => p[0].toUpperCase()).take(2).join();
    return i;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final nombre = app.prefs.nombre;
    final iniciales = _iniciales(nombre);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Avatar con iniciales.
                Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: cs.primary, width: 2),
                  ),
                  child: iniciales.isEmpty
                      ? Icon(Icons.person, color: cs.primary, size: 28)
                      : Text(iniciales,
                          style: TextStyle(
                              color: cs.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 22)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre.isEmpty ? 'Hola, viajero' : 'Hola, $nombre',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nombre.isEmpty
                            ? 'Escribe tu nombre para personalizar Qori'
                            : 'Bienvenido a tu turismo accesible',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Campo de nombre.
            TextField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Tu nombre',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              onChanged: app.setNombre,
            ),
            const SizedBox(height: 18),
            Text('¿Cómo prefieres usar Qori?',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
                'Elige tu perfil y ajustamos la app por ti '
                '(puedes cambiar todo abajo).',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (id, etiqueta, icono) in _perfiles)
                  _PerfilChip(
                    id: id,
                    etiqueta: etiqueta,
                    icono: icono,
                    seleccionado: app.prefs.tipoPerfil == id,
                    onTap: () => app.setTipoPerfil(id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PerfilChip extends StatelessWidget {
  final String id;
  final String etiqueta;
  final IconData icono;
  final bool seleccionado;
  final VoidCallback onTap;
  const _PerfilChip(
      {required this.id,
      required this.etiqueta,
      required this.icono,
      required this.seleccionado,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: seleccionado,
      label: '$etiqueta. ${seleccionado ? "Seleccionado." : ""}',
      child: ExcludeSemantics(
        child: Material(
          color: seleccionado
              ? cs.primary
              : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icono,
                      size: 18,
                      color: seleccionado ? cs.onPrimary : cs.primary),
                  const SizedBox(width: 8),
                  Text(etiqueta,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color:
                              seleccionado ? cs.onPrimary : cs.onSurface)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Panel de diagnóstico/calibración del beacon: dice si escanea, cuántos
/// equipos ve, el RSSI de NUESTRO beacon, y permite ajustar la distancia.
class _BeaconDiag extends StatelessWidget {
  const _BeaconDiag();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final b = app.beacons;

    String estado;
    if (!b.soportado) {
      estado = 'Bluetooth no disponible en este equipo (modo demo).';
    } else if (b.error != null) {
      estado = 'Error: ${b.error}. Toca "Reintentar".';
    } else if (b.escaneando) {
      estado = 'Escaneando…';
    } else {
      estado = 'Inactivo.';
    }

    final umbral = app.prefs.umbralRssi.toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _filaDiag('Estado', estado),
            const Divider(),
            _filaDiag('Equipos BLE vistos', '${b.dispositivosVistos}'),
            const Divider(),
            _filaDiag('iBeacons vistos', '${b.iBeaconsVistos}'),
            const Divider(),
            _filaDiag('Último iBeacon visto', b.ultimoIBeacon ?? '—'),
            const Divider(),
            _filaDiag(
                'Tu beacon Qori',
                b.mejorRssi != null
                    ? '${b.mejorRssi} dBm (detectado)'
                    : 'no detectado aún'),
            const Divider(),

            // Gestión del UUID: adoptar el del ESP32 si emite uno distinto.
            const Text('UUID objetivo',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
                '${b.targetUuid}\n'
                '${app.usandoUuidPropio ? "(adoptado de tu ESP32)" : "(por defecto del proyecto)"}',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
                'Si el "Último iBeacon visto" muestra maj 2 / min 7, es tu ESP32. '
                'Pega el teléfono al ESP32 y pulsa este botón para que la app use '
                'su UUID:',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: b.ultimoUuidRaw == null
                        ? null
                        : () {
                            app.adoptarUuidDetectado();
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'UUID adoptado. La app ya reconoce tu beacon.')));
                          },
                    icon: const Icon(Icons.check_circle, size: 18),
                    label: const Text('Usar el UUID detectado'),
                  ),
                ),
                if (app.usandoUuidPropio) ...[
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () => app.restablecerUuid(),
                    child: const Text('Restablecer'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text('Distancia de activación',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
                Text('${app.prefs.umbralRssi} dBm',
                    style: TextStyle(
                        color: cs.primary, fontWeight: FontWeight.w800)),
              ],
            ),
            Text(
                'Más a la derecha = hay que estar más cerca (~1 m). '
                'Ajusta mientras miras el RSSI de arriba: pon el umbral un poco '
                'por debajo del valor que ves al estar a 1 metro.',
                style: Theme.of(context).textTheme.bodyMedium),
            Slider(
              value: umbral.clamp(-90, -45),
              min: -90,
              max: -45,
              divisions: 45,
              label: '${umbral.round()} dBm',
              onChanged: (v) => app.setUmbralRssi(v.round()),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => app.beacons.reintentar(),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reintentar permisos y escaneo'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filaDiag(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(k, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(v)),
        ],
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  final List<Widget> children;
  const _Tarjeta({required this.children});
  @override
  Widget build(BuildContext context) {
    return Card(child: Column(children: children));
  }
}

class _SwitchPref extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final bool valor;
  final ValueChanged<bool> onChanged;
  const _SwitchPref(
      {required this.titulo,
      required this.subtitulo,
      required this.valor,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      value: valor,
      onChanged: onChanged,
      title: Text(titulo,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitulo,
          style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

class _SliderPref extends StatelessWidget {
  final String titulo;
  final double valor, min, max;
  final int divisiones;
  final String Function(double) etiqueta;
  final ValueChanged<double> onChanged;
  const _SliderPref(
      {required this.titulo,
      required this.valor,
      required this.min,
      required this.max,
      required this.divisiones,
      required this.etiqueta,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(titulo,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              Text(etiqueta(valor),
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          Slider(
            value: valor,
            min: min,
            max: max,
            divisions: divisiones,
            label: etiqueta(valor),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _InfoLinea extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String texto;
  const _InfoLinea(
      {required this.icono, required this.titulo, required this.texto});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: cs.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(texto, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
