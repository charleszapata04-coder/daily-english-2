import 'dart:math';

import 'package:flutter/material.dart';

/// Lluvia de confeti ligera (sin dependencias). Se coloca en un Stack
/// encima del contenido; ignora los toques.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..forward();
  final _rnd = Random(7);
  late final List<_Piece> _pieces = List.generate(70, (_) => _Piece(_rnd));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_pieces, _c.value),
        ),
      ),
    );
  }
}

class _Piece {
  final double x, speed, drift, size, spin, phase;
  final Color color;
  _Piece(Random r)
      : x = r.nextDouble(),
        speed = 0.55 + r.nextDouble() * 0.7,
        drift = (r.nextDouble() - 0.5) * 0.25,
        size = 6 + r.nextDouble() * 7,
        spin = r.nextDouble() * 6,
        phase = r.nextDouble() * 0.25,
        color = const [
          Color(0xFF1B8A5A),
          Color(0xFFE0A52B),
          Color(0xFF3B74D1),
          Color(0xFFD1453B),
          Color(0xFF2FB5A0),
          Color(0xFFB06AE0),
        ][r.nextInt(6)];
}

class _ConfettiPainter extends CustomPainter {
  final List<_Piece> pieces;
  final double t;
  _ConfettiPainter(this.pieces, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final local = ((t - p.phase) / (1 - p.phase)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = -20 + local * p.speed * (size.height + 40);
      final x = p.x * size.width + sin(local * 6 + p.spin) * 24 + p.drift * local * size.width;
      final paint = Paint()..color = p.color.withOpacity((1 - local * 0.6).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(local * 8 + p.spin);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
