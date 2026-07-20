// Modelos de datos de Qori.

class Subparte {
  final int minor;
  final String nombre;
  final int fotos;
  final double lat;
  final double lng;
  final String narracion;
  final String accesibilidad;

  Subparte({
    required this.minor,
    required this.nombre,
    required this.fotos,
    required this.lat,
    required this.lng,
    required this.narracion,
    required this.accesibilidad,
  });

  factory Subparte.fromJson(Map<String, dynamic> j) => Subparte(
        minor: j['minor'] as int,
        nombre: j['nombre'] as String,
        fotos: (j['fotos'] ?? 1) as int,
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        narracion: j['narracion'] as String,
        accesibilidad: j['accesibilidad'] as String,
      );
}

enum NivelAccesibilidad { alta, media, baja, desconocida }

NivelAccesibilidad nivelFrom(String? s) {
  switch (s) {
    case 'alta':
      return NivelAccesibilidad.alta;
    case 'media':
      return NivelAccesibilidad.media;
    case 'baja':
      return NivelAccesibilidad.baja;
    default:
      return NivelAccesibilidad.desconocida;
  }
}

class Sitio {
  final String id;
  final int major;
  final String nombre;
  final String resumen;
  final String altitud;
  final bool riesgo;
  final double lat;
  final double lng;
  final NivelAccesibilidad nivel;
  final String accesibilidad;
  final List<Subparte> subpartes;

  Sitio({
    required this.id,
    required this.major,
    required this.nombre,
    required this.resumen,
    required this.altitud,
    required this.riesgo,
    required this.lat,
    required this.lng,
    required this.nivel,
    required this.accesibilidad,
    required this.subpartes,
  });

  bool get tieneSubpartes => subpartes.length > 1;

  factory Sitio.fromJson(Map<String, dynamic> j) => Sitio(
        id: j['id'] as String,
        major: j['major'] as int,
        nombre: j['nombre'] as String,
        resumen: j['resumen'] as String,
        altitud: (j['altitud'] ?? '') as String,
        riesgo: (j['riesgo'] ?? false) as bool,
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        nivel: nivelFrom(j['accesibilidadNivel'] as String?),
        accesibilidad: j['accesibilidad'] as String,
        subpartes: (j['subpartes'] as List)
            .map((e) => Subparte.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class FaqItem {
  final String p;
  final String r;
  FaqItem(this.p, this.r);
  factory FaqItem.fromJson(Map<String, dynamic> j) =>
      FaqItem(j['p'] as String, j['r'] as String);
}

class Mensaje {
  final String texto;
  final bool esYo;
  Mensaje(this.texto, this.esYo);
}
