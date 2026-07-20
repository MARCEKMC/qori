import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/live_map.dart';

/// Inicio = SOLO el mapa. Cuando un beacon (ESP32) te detecta a ~1 m, la app
/// vibra, marca el sitio y el shell te lleva al bot para hablar con Qori.
/// La píldora de abajo muestra el estado del escaneo BLE (diagnóstico en vivo).
class InicioScreen extends StatelessWidget {
  const InicioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final sitio = app.sitioActual ?? app.sitios.first;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              const _Logo(),
              const SizedBox(width: 10),
              Text('Qori', style: Theme.of(context).textTheme.displaySmall),
              const Spacer(),
              Semantics(
                label: 'Región Cusco',
                child: Text('Cusco',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Stack(
              children: [
                Positioned.fill(
                  child: LiveMap(
                    sitio: sitio,
                    onLlegar: (z) => app.llegar(sitio, z),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: const _BeaconPill(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Píldora de estado/diagnóstico del beacon, sobre el mapa.
class _BeaconPill extends StatelessWidget {
  const _BeaconPill();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final b = app.beacons;

    IconData icono;
    String titulo;
    String? detalle;
    Color color;
    VoidCallback? onTap;

    if (!b.soportado) {
      icono = Icons.touch_app;
      titulo = 'Modo demo (sin Bluetooth en este equipo)';
      detalle = 'Toca un punto del mapa para simular tu llegada.';
      color = cs.secondary;
    } else if (b.error != null) {
      icono = Icons.bluetooth_disabled;
      titulo = 'Activa Bluetooth y Ubicación, y toca para reintentar';
      detalle = b.error;
      color = const Color(0xFFB2552F);
      onTap = () => app.beacons.reintentar();
    } else if (app.posicion == null) {
      icono = Icons.location_searching;
      titulo = 'Activa la Ubicación (GPS) del teléfono';
      detalle =
          'Android necesita la Ubicación encendida para escanear beacons BLE.';
      color = const Color(0xFFB2552F);
      onTap = () => app.beacons.reintentar();
    } else if (b.escaneando) {
      icono = Icons.bluetooth_searching;
      if (b.mejorRssi != null) {
        titulo = 'Beacon Qori detectado: ${b.mejorRssi} dBm';
        detalle =
            'Acércate hasta superar el umbral (${b.umbralRssi} dBm) para activar.';
        color = cs.primary;
      } else {
        titulo = 'Buscando beacons cercanos…';
        if (b.iBeaconsVistos > 0) {
          detalle =
              'Veo ${b.iBeaconsVistos} iBeacon, pero su UUID no es el de Qori. '
              'Revísalo en Mi perfil → Beacons.';
        } else if (b.dispositivosVistos > 0) {
          detalle = '${b.dispositivosVistos} equipos BLE, pero ningún iBeacon. '
              '¿El ESP32 está encendido y con el código subido?';
        } else {
          detalle =
              'No veo equipos BLE. Revisa permisos y que la Ubicación (GPS) esté encendida.';
        }
        color = cs.secondary;
      }
    } else {
      icono = Icons.bluetooth;
      titulo = 'Preparando la detección de beacons…';
      color = cs.secondary;
    }

    return Semantics(
      liveRegion: true,
      button: onTap != null,
      label: '$titulo. ${detalle ?? ""}',
      child: Material(
        color: cs.surface,
        elevation: 4,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Icon(icono, color: color, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14)),
                      if (detalle != null) ...[
                        const SizedBox(height: 2),
                        Text(detalle,
                            style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.refresh, color: color, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(color: cs.primary, width: 2),
      ),
      child: Icon(Icons.wb_sunny_outlined, color: cs.primary, size: 20),
    );
  }
}
