import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';

/// Mapa real y grande de "dónde estás": tiles de OpenStreetMap, tu ubicación
/// GPS en vivo y los marcadores de los sitios y sus zonas.
///
/// Es la pieza visual para personas con baja visión o movilidad reducida (ver
/// el terreno, rampas, distancias). Las personas ciegas usan la lista accesible
/// de abajo; por eso aquí excluimos los marcadores de la semántica y damos al
/// mapa una sola etiqueta-resumen para el lector de pantalla.
class LiveMap extends StatefulWidget {
  final Sitio sitio;
  final void Function(Subparte) onLlegar;
  const LiveMap({super.key, required this.sitio, required this.onLlegar});

  @override
  State<LiveMap> createState() => _LiveMapState();
}

class _LiveMapState extends State<LiveMap> {
  final _controller = MapController();
  LatLng? _ultimoCentro;

  LatLng _centroDeseado(AppState app) {
    // Prioriza: zona actual > tu ubicación GPS > centro del sitio.
    final z = app.zonaActual;
    if (z != null && z.minor != 0) return LatLng(z.lat, z.lng);
    final p = app.posicion;
    if (p != null) return LatLng(p.latitude, p.longitude);
    return LatLng(widget.sitio.lat, widget.sitio.lng);
  }

  double _zoomDeseado(AppState app) {
    if (app.zonaActual != null && widget.sitio.tieneSubpartes) return 17;
    return 15.5;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final centro = _centroDeseado(app);
    final zoom = _zoomDeseado(app);

    // Recentra suavemente cuando cambia el sitio, la zona o tu ubicación.
    if (_ultimoCentro != centro) {
      _ultimoCentro = centro;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.move(centro, zoom);
      });
    }

    final marcadores = <Marker>[
      // Tu ubicación GPS.
      if (app.posicion != null)
        Marker(
          point: LatLng(app.posicion!.latitude, app.posicion!.longitude),
          width: 26,
          height: 26,
          child: _PuntoYo(color: cs.secondary),
        ),
      // Zonas del sitio (o el punto único del sitio).
      for (final z in widget.sitio.subpartes)
        Marker(
          point: LatLng(z.lat, z.lng),
          width: 40,
          height: 40,
          child: _PinZona(
            activo: app.zonaActual?.minor == z.minor,
            color: cs.primary,
            onTap: () => widget.onLlegar(z),
          ),
        ),
    ];

    final resumen = app.posicion != null
        ? 'Mapa de tu ubicación en ${widget.sitio.nombre}, '
            'con ${widget.sitio.subpartes.length} zonas marcadas.'
        : 'Mapa de ${widget.sitio.nombre} con '
            '${widget.sitio.subpartes.length} zonas marcadas. '
            'Activa la ubicación para verte en el mapa.';

    return Semantics(
      label: resumen,
      image: true,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          // Llena todo el espacio que le dé el padre (mapa GIGANTE en Inicio).
          child: Stack(
            fit: StackFit.expand,
            children: [
              FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: centro,
                  initialZoom: zoom,
                  minZoom: 3,
                  maxZoom: 18,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.pinchZoom |
                        InteractiveFlag.drag |
                        InteractiveFlag.doubleTapZoom,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'pe.gob.qori',
                    maxZoom: 19,
                  ),
                  MarkerLayer(markers: marcadores),
                ],
              ),
              // Botón de recenter sobre el mapa.
              Positioned(
                right: 10,
                top: 10,
                child: _BotonRecenter(
                  onTap: () => _controller.move(centro, zoom),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PuntoYo extends StatelessWidget {
  final Color color;
  const _PuntoYo({required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.5),
              blurRadius: 10,
              spreadRadius: 2),
        ],
      ),
    );
  }
}

class _PinZona extends StatelessWidget {
  final bool activo;
  final Color color;
  final VoidCallback onTap;
  const _PinZona(
      {required this.activo, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(
        activo ? Icons.location_on : Icons.location_on_outlined,
        color: activo ? color : QoriColors.terracota,
        size: activo ? 40 : 32,
        shadows: const [
          Shadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
    );
  }
}

class _BotonRecenter extends StatelessWidget {
  final VoidCallback onTap;
  const _BotonRecenter({required this.onTap});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(Icons.my_location, size: 22, color: cs.primary),
        ),
      ),
    );
  }
}
