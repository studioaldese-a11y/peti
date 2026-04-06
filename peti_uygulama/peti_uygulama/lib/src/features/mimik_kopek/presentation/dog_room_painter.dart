// Mimik Köpek room backgrounds — procedural art for 4 rooms.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/dog_room.dart';

/// Draws room-specific background elements behind the dog.
class DogRoomPainter extends CustomPainter {
  final DogRoom room;
  final double animPhase;

  DogRoomPainter({required this.room, this.animPhase = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    switch (room) {
      case DogRoom.livingRoom:
        _drawLivingRoom(canvas, size);
        break;
      case DogRoom.kitchen:
        _drawKitchen(canvas, size);
        break;
      case DogRoom.bedroom:
        _drawBedroom(canvas, size);
        break;
      case DogRoom.garden:
        _drawGarden(canvas, size);
        break;
    }
  }

  void _drawLivingRoom(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Floor
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.72, w, h * 0.28),
      Paint()..color = const Color(0xFFD7CCC8).withValues(alpha: 0.15),
    );
    canvas.drawLine(
      Offset(0, h * 0.72), Offset(w, h * 0.72),
      Paint()..color = const Color(0xFF8D6E63).withValues(alpha: 0.12)..strokeWidth = 1.5,
    );

    // TV
    final tvRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.1, w * 0.3, h * 0.18),
      const Radius.circular(6),
    );
    canvas.drawRRect(tvRect, Paint()..color = const Color(0xFF37474F).withValues(alpha: 0.12));
    canvas.drawRRect(tvRect, Paint()
      ..color = const Color(0xFF37474F).withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke..strokeWidth = 2);
    // TV glow
    canvas.drawRRect(
      tvRect,
      Paint()
        ..color = const Color(0xFF90CAF9).withValues(alpha: 0.04 + math.sin(animPhase) * 0.02)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // Sofa
    final sofaPaint = Paint()..color = const Color(0xFF8D6E63).withValues(alpha: 0.1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.55, h * 0.58, w * 0.38, h * 0.14),
        const Radius.circular(12),
      ),
      sofaPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.55, h * 0.52, w * 0.38, h * 0.1),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF8D6E63).withValues(alpha: 0.07),
    );

    // Plant
    _drawPlant(canvas, Offset(w * 0.88, h * 0.48));

    // Carpet
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.45, h * 0.78), width: w * 0.5, height: h * 0.08),
      Paint()..color = const Color(0xFFFF8A65).withValues(alpha: 0.08),
    );
  }

  void _drawKitchen(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Tiles
    final tilePaint = Paint()
      ..color = const Color(0xFF81C784).withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke..strokeWidth = 1;
    for (double x = 0; x < w; x += 35) {
      for (double y = 0; y < h * 0.55; y += 35) {
        canvas.drawRect(Rect.fromLTWH(x, y, 35, 35), tilePaint);
      }
    }

    // Counter
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.55, w, h * 0.04),
      Paint()..color = const Color(0xFF5D4037).withValues(alpha: 0.1),
    );

    // Cabinets
    final cabPaint = Paint()
      ..color = const Color(0xFF795548).withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke..strokeWidth = 2;
    for (int i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.05 + i * w * 0.3, h * 0.06, w * 0.25, h * 0.16),
          const Radius.circular(5),
        ),
        cabPaint,
      );
    }

    // Dog bowl
    final bowlCenter = Offset(w * 0.25, h * 0.72);
    canvas.drawOval(
      Rect.fromCenter(center: bowlCenter, width: 55, height: 22),
      Paint()..color = const Color(0xFFE57373).withValues(alpha: 0.2),
    );
    canvas.drawOval(
      Rect.fromCenter(center: bowlCenter, width: 55, height: 22),
      Paint()..color = const Color(0xFFE57373).withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke..strokeWidth = 2,
    );
    // Bone shape in bowl
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(bowlCenter.dx, bowlCenter.dy - 3), width: 20, height: 6),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFBCAAA4).withValues(alpha: 0.3),
    );

    // Water bowl
    final waterCenter = Offset(w * 0.43, h * 0.73);
    canvas.drawOval(
      Rect.fromCenter(center: waterCenter, width: 42, height: 17),
      Paint()..color = const Color(0xFF64B5F6).withValues(alpha: 0.2),
    );

    // Fridge outline
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.78, h * 0.25, w * 0.15, h * 0.42),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF90A4AE).withValues(alpha: 0.1)
        ..style = PaintingStyle.stroke..strokeWidth = 2,
    );
  }

  void _drawBedroom(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Night tint
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF1A237E).withValues(alpha: 0.03),
    );

    // Moon
    final moonX = w * 0.8;
    final moonY = h * 0.1;
    canvas.drawCircle(
      Offset(moonX, moonY), 35,
      Paint()
        ..color = const Color(0xFFFFF9C4).withValues(alpha: 0.06 + math.sin(animPhase * 0.5) * 0.02)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );
    canvas.drawCircle(
      Offset(moonX, moonY), 14,
      Paint()..color = const Color(0xFFFFF9C4).withValues(alpha: 0.35),
    );

    // Stars
    final starPositions = [
      Offset(w * 0.1, h * 0.06), Offset(w * 0.3, h * 0.03),
      Offset(w * 0.65, h * 0.08), Offset(w * 0.9, h * 0.14),
      Offset(w * 0.5, h * 0.12),
    ];
    for (int i = 0; i < starPositions.length; i++) {
      final twinkle = math.sin(animPhase + i * 1.3) * 0.5 + 0.5;
      canvas.drawCircle(
        starPositions[i], 1.5 + twinkle,
        Paint()..color = Color(0xFFFFF9C4).withValues(alpha: 0.12 + twinkle * 0.12),
      );
    }

    // Dog bed (bottom)
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.7, h * 0.75), width: w * 0.4, height: h * 0.1),
      Paint()..color = const Color(0xFF7986CB).withValues(alpha: 0.1),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.7, h * 0.75), width: w * 0.4, height: h * 0.1),
      Paint()..color = const Color(0xFF5C6BC0).withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke..strokeWidth = 2,
    );

    // Nightstand
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.55, w * 0.12, h * 0.18),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF5C6BC0).withValues(alpha: 0.07),
    );

    // Lamp on nightstand
    canvas.drawLine(
      Offset(w * 0.14, h * 0.55), Offset(w * 0.14, h * 0.45),
      Paint()..color = const Color(0xFF78909C).withValues(alpha: 0.12)..strokeWidth = 3,
    );
    canvas.drawCircle(
      Offset(w * 0.14, h * 0.44), 12,
      Paint()
        ..color = const Color(0xFFFFF176).withValues(alpha: 0.08 + math.sin(animPhase) * 0.03)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
    );
  }

  void _drawGarden(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Sky
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.5),
      Paint()..color = const Color(0xFF81D4FA).withValues(alpha: 0.06),
    );

    // Sun
    final sunX = w * 0.85;
    final sunY = h * 0.1;
    canvas.drawCircle(
      Offset(sunX, sunY), 30,
      Paint()
        ..color = const Color(0xFFFFEB3B).withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );
    canvas.drawCircle(
      Offset(sunX, sunY), 15,
      Paint()..color = const Color(0xFFFFEB3B).withValues(alpha: 0.2),
    );

    // Clouds
    _drawCloud(canvas, Offset(w * 0.2, h * 0.08), 0.8 + math.sin(animPhase * 0.3) * 0.05);
    _drawCloud(canvas, Offset(w * 0.55, h * 0.12), 0.6);

    // Grass
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.65, w, h * 0.35),
      Paint()..color = const Color(0xFF66BB6A).withValues(alpha: 0.08),
    );
    // Grass line
    canvas.drawLine(
      Offset(0, h * 0.65), Offset(w, h * 0.65),
      Paint()..color = const Color(0xFF4CAF50).withValues(alpha: 0.12)..strokeWidth = 2,
    );

    // Fence
    for (double x = 0; x < w; x += 25) {
      canvas.drawLine(
        Offset(x, h * 0.5), Offset(x, h * 0.65),
        Paint()..color = const Color(0xFF795548).withValues(alpha: 0.08)..strokeWidth = 3,
      );
    }
    canvas.drawLine(
      Offset(0, h * 0.55), Offset(w, h * 0.55),
      Paint()..color = const Color(0xFF795548).withValues(alpha: 0.08)..strokeWidth = 2,
    );
    canvas.drawLine(
      Offset(0, h * 0.62), Offset(w, h * 0.62),
      Paint()..color = const Color(0xFF795548).withValues(alpha: 0.08)..strokeWidth = 2,
    );

    // Tree
    _drawTree(canvas, Offset(w * 0.12, h * 0.5));

    // Flowers
    for (int i = 0; i < 5; i++) {
      final fx = w * 0.25 + i * w * 0.13;
      final fy = h * 0.72 + math.sin(i * 1.5) * 10;
      _drawFlower(canvas, Offset(fx, fy), i);
    }

    // Butterfly
    final bx = w * 0.6 + math.sin(animPhase) * 20;
    final by = h * 0.35 + math.cos(animPhase * 1.5) * 10;
    final wingFlap = math.sin(animPhase * 6) * 0.4;
    canvas.save();
    canvas.translate(bx, by);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-6, wingFlap * 5), width: 8, height: 5),
      Paint()..color = const Color(0xFFE040FB).withValues(alpha: 0.25),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(6, wingFlap * 5), width: 8, height: 5),
      Paint()..color = const Color(0xFFE040FB).withValues(alpha: 0.25),
    );
    canvas.drawCircle(Offset.zero, 2, Paint()..color = const Color(0xFF4A148C).withValues(alpha: 0.2));
    canvas.restore();
  }

  void _drawPlant(Canvas canvas, Offset base) {
    // Pot
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: base, width: 22, height: 26),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF8D6E63).withValues(alpha: 0.15),
    );
    // Leaves
    for (int i = 0; i < 3; i++) {
      final angle = -0.5 + i * 0.5;
      canvas.save();
      canvas.translate(base.dx, base.dy - 15);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -12), width: 10, height: 18),
        Paint()..color = const Color(0xFF66BB6A).withValues(alpha: 0.15),
      );
      canvas.restore();
    }
  }

  void _drawCloud(Canvas canvas, Offset pos, double scale) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.12);
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.scale(scale);
    canvas.drawCircle(Offset.zero, 15, paint);
    canvas.drawCircle(const Offset(15, -5), 12, paint);
    canvas.drawCircle(const Offset(-15, -3), 11, paint);
    canvas.drawCircle(const Offset(8, 5), 10, paint);
    canvas.restore();
  }

  void _drawTree(Canvas canvas, Offset base) {
    // Trunk
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(base.dx, base.dy - 15), width: 12, height: 40),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF795548).withValues(alpha: 0.12),
    );
    // Canopy
    canvas.drawCircle(
      Offset(base.dx, base.dy - 40), 25,
      Paint()..color = const Color(0xFF388E3C).withValues(alpha: 0.1),
    );
    canvas.drawCircle(
      Offset(base.dx - 12, base.dy - 32), 18,
      Paint()..color = const Color(0xFF43A047).withValues(alpha: 0.08),
    );
    canvas.drawCircle(
      Offset(base.dx + 12, base.dy - 32), 18,
      Paint()..color = const Color(0xFF43A047).withValues(alpha: 0.08),
    );
  }

  void _drawFlower(Canvas canvas, Offset pos, int seed) {
    final colors = [
      const Color(0xFFE91E63), const Color(0xFFFF9800),
      const Color(0xFF9C27B0), const Color(0xFFF44336),
      const Color(0xFFFFEB3B),
    ];
    final color = colors[seed % colors.length];

    // Stem
    canvas.drawLine(
      pos, Offset(pos.dx, pos.dy + 15),
      Paint()..color = const Color(0xFF4CAF50).withValues(alpha: 0.15)..strokeWidth = 2,
    );
    // Petals
    for (int p = 0; p < 5; p++) {
      final angle = p * math.pi * 2 / 5;
      canvas.drawCircle(
        Offset(pos.dx + math.cos(angle) * 4, pos.dy + math.sin(angle) * 4),
        3.5,
        Paint()..color = color.withValues(alpha: 0.15),
      );
    }
    // Center
    canvas.drawCircle(pos, 2.5, Paint()..color = const Color(0xFFFFEB3B).withValues(alpha: 0.2));
  }

  @override
  bool shouldRepaint(DogRoomPainter oldDelegate) =>
      oldDelegate.room != room || oldDelegate.animPhase != animPhase;
}
