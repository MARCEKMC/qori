import 'package:flutter/material.dart';
import '../models.dart';

/// Encabezado de sección con un sutil acento.
class SectionHeader extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  const SectionHeader(this.titulo, {super.key, this.subtitulo});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: Theme.of(context).textTheme.headlineMedium),
        if (subtitulo != null) ...[
          const SizedBox(height: 4),
          Text(subtitulo!, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ],
    );
  }
}

/// Insignia de accesibilidad con texto (no solo color), accesible.
class AccesibilidadBadge extends StatelessWidget {
  final NivelAccesibilidad nivel;
  const AccesibilidadBadge(this.nivel, {super.key});

  @override
  Widget build(BuildContext context) {
    late final String txt;
    late final IconData icono;
    late final Color color;
    switch (nivel) {
      case NivelAccesibilidad.alta:
        txt = 'Accesibilidad alta';
        icono = Icons.accessible;
        color = const Color(0xFF2F7D32);
        break;
      case NivelAccesibilidad.media:
        txt = 'Accesibilidad media';
        icono = Icons.directions_walk;
        color = const Color(0xFFB07A1E);
        break;
      case NivelAccesibilidad.baja:
        txt = 'Accesibilidad baja';
        icono = Icons.terrain;
        color = const Color(0xFFB2552F);
        break;
      case NivelAccesibilidad.desconocida:
        txt = 'Accesibilidad por confirmar';
        icono = Icons.help_outline;
        color = Colors.grey;
    }
    return Semantics(
      label: txt,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 18, color: color),
            const SizedBox(width: 6),
            Text(txt,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

/// Aviso de seguridad para sitios de riesgo.
class AvisoSeguridad extends StatelessWidget {
  const AvisoSeguridad({super.key});
  @override
  Widget build(BuildContext context) {
    const color = Color(0xFFB2552F);
    return Semantics(
      label: 'Aviso de seguridad. La app complementa, no reemplaza, a un guía o '
          'acompañante. En terreno difícil, ve siempre acompañado.',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16),
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: color),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'La app complementa, no reemplaza, a un guía o acompañante. '
                'En terreno difícil, ve siempre acompañado.',
                style: TextStyle(height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
