import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/cat_room.dart';

/// Procedural room background painter — draws subtle environment elements.
class RoomBackgroundPainter extends CustomPainter {
  final CatRoom room;
  final double animPhase; // 0-2π for gentle ambient animations

  RoomBackgroundPainter({required this.room, this.animPhase = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    switch (room) {
      case CatRoom.livingRoom:
        _drawLivingRoom(canvas, size);
        break;
      case CatRoom.kitchen:
        _drawKitchen(canvas, size);
        break;
      case CatRoom.bedroom:
        _drawBedroom(canvas, size);
        break;
      case CatRoom.bathroom:
        _drawBathroom(canvas, size);
        break;
    }
  }

  void _drawLivingRoom(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Floor line
    final floorPaint = Paint()
      ..color = const Color(0xFFD7A86E).withValues(alpha: 0.2)
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(0, h * 0.75),
      Offset(w, h * 0.75),
      floorPaint,
    );

    // Window
    final windowPaint = Paint()
      ..color = const Color(0xFFFFF9C4).withValues(alpha: 0.3);
    final windowRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.15, h * 0.08, w * 0.28, h * 0.25),
      const Radius.circular(8),
    );
    canvas.drawRRect(windowRect, windowPaint);

    // Window frame
    final framePaint = Paint()
      ..color = const Color(0xFF8D6E63).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(windowRect, framePaint);

    // Window cross
    final windowCenter = windowRect.outerRect.center;
    canvas.drawLine(
      Offset(windowCenter.dx, windowRect.top),
      Offset(windowCenter.dx, windowRect.bottom),
      framePaint,
    );
    canvas.drawLine(
      Offset(windowRect.left, windowCenter.dy),
      Offset(windowRect.right, windowCenter.dy),
      framePaint,
    );

    // Curtains
    final curtainPaint = Paint()
      ..color = const Color(0xFFFF8A65).withValues(alpha: 0.15);
    // Left curtain
    final leftCurtain = Path();
    leftCurtain.moveTo(windowRect.left - 8, windowRect.top - 5);
    leftCurtain.quadraticBezierTo(
      windowRect.left + 10, windowCenter.dy,
      windowRect.left - 5, windowRect.bottom + 10,
    );
    leftCurtain.lineTo(windowRect.left - 15, windowRect.bottom + 10);
    leftCurtain.close();
    canvas.drawPath(leftCurtain, curtainPaint);

    // Right curtain
    final rightCurtain = Path();
    rightCurtain.moveTo(windowRect.right + 8, windowRect.top - 5);
    rightCurtain.quadraticBezierTo(
      windowRect.right - 10, windowCenter.dy,
      windowRect.right + 5, windowRect.bottom + 10,
    );
    rightCurtain.lineTo(windowRect.right + 15, windowRect.bottom + 10);
    rightCurtain.close();
    canvas.drawPath(rightCurtain, curtainPaint);

    // Lamp (right side)
    final lampBase = Offset(w * 0.8, h * 0.75);
    final lampPaint = Paint()
      ..color = const Color(0xFF8D6E63).withValues(alpha: 0.2);
    // Lamp pole
    canvas.drawLine(
      lampBase,
      Offset(lampBase.dx, h * 0.35),
      lampPaint..strokeWidth = 4,
    );
    // Lamp shade
    final shadePath = Path();
    shadePath.moveTo(lampBase.dx - 25, h * 0.35);
    shadePath.lineTo(lampBase.dx + 25, h * 0.35);
    shadePath.lineTo(lampBase.dx + 15, h * 0.28);
    shadePath.lineTo(lampBase.dx - 15, h * 0.28);
    shadePath.close();
    canvas.drawPath(shadePath, Paint()..color = const Color(0xFFFFCC80).withValues(alpha: 0.25));

    // Lamp glow
    final glowPaint = Paint()
      ..color = const Color(0xFFFFE082).withValues(alpha: 0.08 + math.sin(animPhase) * 0.03)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);
    canvas.drawCircle(Offset(lampBase.dx, h * 0.32), 40, glowPaint);

    // Sofa silhouette
    final sofaPaint = Paint()
      ..color = const Color(0xFF8D6E63).withValues(alpha: 0.12);
    final sofaRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.55, h * 0.62, w * 0.35, h * 0.13),
      const Radius.circular(12),
    );
    canvas.drawRRect(sofaRect, sofaPaint);
    // Sofa back
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.55, h * 0.55, w * 0.35, h * 0.1),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF8D6E63).withValues(alpha: 0.08),
    );
  }

  void _drawKitchen(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Floor tiles
    final tilePaint = Paint()
      ..color = const Color(0xFF81C784).withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (double x = 0; x < w; x += 40) {
      for (double y = h * 0.7; y < h; y += 40) {
        canvas.drawRect(Rect.fromLTWH(x, y, 40, 40), tilePaint);
      }
    }

    // Counter (back wall)
    final counterPaint = Paint()
      ..color = const Color(0xFF5D4037).withValues(alpha: 0.12);
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.6, w, h * 0.04),
      counterPaint,
    );

    // Cabinet outlines
    final cabinetPaint = Paint()
      ..color = const Color(0xFF795548).withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (int i = 0; i < 3; i++) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08 + i * w * 0.28, h * 0.08, w * 0.23, h * 0.18),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, cabinetPaint);
      // Cabinet handle
      canvas.drawCircle(
        Offset(rect.outerRect.center.dx, rect.outerRect.bottom - 12),
        3,
        Paint()..color = const Color(0xFF795548).withValues(alpha: 0.15),
      );
    }

    // Food bowl
    final bowlCenter = Offset(w * 0.25, h * 0.72);
    final bowlPaint = Paint()
      ..color = const Color(0xFFE57373).withValues(alpha: 0.2);
    canvas.drawOval(
      Rect.fromCenter(center: bowlCenter, width: 50, height: 20),
      bowlPaint,
    );
    // Bowl rim
    canvas.drawOval(
      Rect.fromCenter(center: bowlCenter, width: 50, height: 20),
      Paint()
        ..color = const Color(0xFFE57373).withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Food in bowl
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(bowlCenter.dx, bowlCenter.dy - 3),
        width: 38,
        height: 12,
      ),
      Paint()..color = const Color(0xFF8D6E63).withValues(alpha: 0.15),
    );

    // Water bowl
    final waterCenter = Offset(w * 0.42, h * 0.73);
    canvas.drawOval(
      Rect.fromCenter(center: waterCenter, width: 40, height: 16),
      Paint()..color = const Color(0xFF64B5F6).withValues(alpha: 0.2),
    );
    canvas.drawOval(
      Rect.fromCenter(center: waterCenter, width: 40, height: 16),
      Paint()
        ..color = const Color(0xFF64B5F6).withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawBedroom(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Dark tint for night atmosphere
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF1A237E).withValues(alpha: 0.03),
    );

    // Moon through window
    final moonX = w * 0.78;
    final moonY = h * 0.12;
    // Moon glow
    canvas.drawCircle(
      Offset(moonX, moonY),
      35,
      Paint()
        ..color = const Color(0xFFFFF9C4).withValues(alpha: 0.08 + math.sin(animPhase * 0.5) * 0.02)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 25),
    );
    // Moon
    canvas.drawCircle(
      Offset(moonX, moonY),
      16,
      Paint()..color = const Color(0xFFFFF9C4).withValues(alpha: 0.4),
    );

    // Stars
    final starPaint = Paint()..color = const Color(0xFFFFF9C4).withValues(alpha: 0.2);
    final starPositions = [
      Offset(w * 0.65, h * 0.06),
      Offset(w * 0.85, h * 0.08),
      Offset(w * 0.72, h * 0.18),
      Offset(w * 0.9, h * 0.15),
      Offset(w * 0.15, h * 0.1),
    ];
    for (int i = 0; i < starPositions.length; i++) {
      final twinkle = math.sin(animPhase + i * 1.5) * 0.5 + 0.5;
      canvas.drawCircle(
        starPositions[i],
        2 + twinkle,
        starPaint..color = Color(0xFFFFF9C4).withValues(alpha: 0.15 + twinkle * 0.15),
      );
    }

    // Bed silhouette (bottom right)
    final bedPaint = Paint()
      ..color = const Color(0xFF5C6BC0).withValues(alpha: 0.1);
    final bedRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.5, h * 0.65, w * 0.42, h * 0.12),
      const Radius.circular(10),
    );
    canvas.drawRRect(bedRect, bedPaint);
    // Headboard
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.85, h * 0.55, w * 0.07, h * 0.22),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF5C6BC0).withValues(alpha: 0.12),
    );

    // Pillow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.78, h * 0.67),
        width: 35,
        height: 18,
      ),
      Paint()..color = const Color(0xFFC5CAE9).withValues(alpha: 0.2),
    );

    // Blanket folds
    final blanketPaint = Paint()
      ..color = const Color(0xFF7986CB).withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final blanketPath = Path();
    blanketPath.moveTo(w * 0.5, h * 0.7);
    blanketPath.quadraticBezierTo(w * 0.6, h * 0.68, w * 0.7, h * 0.71);
    canvas.drawPath(blanketPath, blanketPaint);
  }

  void _drawBathroom(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Tile pattern
    final tilePaint = Paint()
      ..color = const Color(0xFF4DD0E1).withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (double x = 0; x < w; x += 30) {
      for (double y = 0; y < h * 0.6; y += 30) {
        canvas.drawRect(Rect.fromLTWH(x, y, 30, 30), tilePaint);
      }
    }

    // Shower head (top right)
    final showerX = w * 0.75;
    final showerY = h * 0.1;
    // Pipe
    canvas.drawLine(
      Offset(showerX, 0),
      Offset(showerX, showerY),
      Paint()
        ..color = const Color(0xFF78909C).withValues(alpha: 0.2)
        ..strokeWidth = 4,
    );
    // Shower head
    canvas.drawOval(
      Rect.fromCenter(center: Offset(showerX, showerY + 5), width: 30, height: 10),
      Paint()..color = const Color(0xFF78909C).withValues(alpha: 0.2),
    );
    // Water drops (animated)
    final dropPaint = Paint()
      ..color = const Color(0xFF4FC3F7).withValues(alpha: 0.12);
    for (int i = 0; i < 5; i++) {
      final dropPhase = (animPhase + i * 1.2) % (2 * math.pi);
      final progress = (math.sin(dropPhase) + 1) / 2;
      final dropY = showerY + 15 + progress * h * 0.4;
      final dropX = showerX - 10 + i * 5;
      canvas.drawCircle(Offset(dropX, dropY), 2, dropPaint);
    }

    // Rubber duck
    final duckX = w * 0.28;
    final duckY = h * 0.7;
    final duckBob = math.sin(animPhase * 2) * 3;
    // Duck body
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(duckX, duckY + duckBob),
        width: 28,
        height: 20,
      ),
      Paint()..color = const Color(0xFFFFF176).withValues(alpha: 0.3),
    );
    // Duck head
    canvas.drawCircle(
      Offset(duckX + 10, duckY - 8 + duckBob),
      8,
      Paint()..color = const Color(0xFFFFF176).withValues(alpha: 0.35),
    );
    // Duck beak
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(duckX + 17, duckY - 7 + duckBob),
        width: 8,
        height: 5,
      ),
      Paint()..color = const Color(0xFFFF8F00).withValues(alpha: 0.3),
    );
    // Duck eye
    canvas.drawCircle(
      Offset(duckX + 12, duckY - 10 + duckBob),
      1.5,
      Paint()..color = const Color(0xFF37474F).withValues(alpha: 0.3),
    );

    // Floor line
    canvas.drawLine(
      Offset(0, h * 0.75),
      Offset(w, h * 0.75),
      Paint()
        ..color = const Color(0xFF4DD0E1).withValues(alpha: 0.15)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(RoomBackgroundPainter oldDelegate) {
    return oldDelegate.room != room || oldDelegate.animPhase != animPhase;
  }
}
