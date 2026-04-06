// Mimik Köpek painter — procedural 2D dog character.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/dog_emotion.dart';

/// Draws the dog character with full expression and outfit support.
class DogPainter extends CustomPainter {
  final DogExpressionData expression;
  final double breathPhase;   // 0-1
  final double blinkPhase;    // 0-1, >0.9 = blinking
  final double tailPhase;     // 0-2π
  final double mood;          // 0-1
  final double spinAngle;     // dizzy rotation
  final bool isSleeping;
  final String? hatId;
  final String? glassesId;
  final String? costumeId;

  DogPainter({
    required this.expression,
    required this.breathPhase,
    required this.blinkPhase,
    required this.tailPhase,
    required this.mood,
    this.spinAngle = 0.0,
    this.isSleeping = false,
    this.hatId,
    this.glassesId,
    this.costumeId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height * 0.55);

    // Global scale
    final scale = size.width / 300;
    canvas.scale(scale);

    // Spin for dizzy
    if (spinAngle != 0) {
      canvas.rotate(spinAngle);
    }

    // Breathing
    final breathScale = 1.0 + math.sin(breathPhase * 2 * math.pi) * 0.015;
    final breathY = math.sin(breathPhase * 2 * math.pi) * 2;

    // Body bounce
    final bounce = math.sin(breathPhase * 4 * math.pi) * expression.bodyBounce * 20;

    canvas.translate(0, breathY + bounce);

    _drawShadow(canvas);
    _drawTail(canvas);
    _drawBody(canvas, breathScale);
    _drawLegs(canvas);
    if (costumeId != null) _drawCostume(canvas);
    _drawHead(canvas, breathScale);
    _drawEars(canvas);
    _drawFace(canvas);
    if (hatId != null) _drawHat(canvas);
    if (glassesId != null) _drawGlasses(canvas);
    if (isSleeping) _drawZzz(canvas);

    canvas.restore();
  }

  void _drawShadow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 75), width: 120, height: 20),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  void _drawTail(Canvas canvas) {
    final tailPaint = Paint()
      ..color = const Color(0xFFC68642)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    final wag = math.sin(tailPhase * expression.tailSpeed) * 25;
    final path = Path();
    path.moveTo(-45, 15);
    path.quadraticBezierTo(-75, -20 + wag, -65, -55 + wag * 0.5);

    canvas.drawPath(path, tailPaint);

    // Tail tip
    canvas.drawCircle(
      Offset(-65 + wag * 0.3, -55 + wag * 0.5),
      8,
      Paint()..color = const Color(0xFFDEA469),
    );
  }

  void _drawBody(Canvas canvas, double breathScale) {
    canvas.save();
    canvas.scale(breathScale, breathScale);

    // Main body
    final bodyPaint = Paint()..color = const Color(0xFFC68642);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 20), width: 120, height: 100),
      bodyPaint,
    );

    // Belly lighter patch
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 30), width: 80, height: 65),
      Paint()..color = const Color(0xFFDEA469),
    );

    canvas.restore();
  }

  void _drawLegs(Canvas canvas) {
    final legPaint = Paint()..color = const Color(0xFFC68642);
    final pawPaint = Paint()..color = const Color(0xFFDEA469);

    // Front left
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-38, 55, 22, 30),
        const Radius.circular(10),
      ),
      legPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-27, 82), width: 26, height: 14),
      pawPaint,
    );

    // Front right
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(16, 55, 22, 30),
        const Radius.circular(10),
      ),
      legPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(27, 82), width: 26, height: 14),
      pawPaint,
    );
  }

  void _drawHead(Canvas canvas, double breathScale) {
    canvas.save();
    canvas.rotate(expression.headTilt * 0.3);

    // Head
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -45), width: 105, height: 95),
      Paint()..color = const Color(0xFFC68642),
    );

    // Snout area (lighter)
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -28), width: 65, height: 50),
      Paint()..color = const Color(0xFFDEA469),
    );

    canvas.restore();
  }

  void _drawEars(Canvas canvas) {
    final earColor = const Color(0xFFA0652B);
    final innerColor = const Color(0xFFE8A87C);

    // Left ear (floppy)
    canvas.save();
    canvas.translate(-42, -82);
    canvas.rotate(-0.35 + expression.earAngle * 0.3);
    _drawFlopEar(canvas, earColor, innerColor);
    canvas.restore();

    // Right ear (floppy)
    canvas.save();
    canvas.translate(42, -82);
    canvas.rotate(0.35 - expression.earAngle * 0.3);
    _drawFlopEar(canvas, earColor, innerColor, mirrored: true);
    canvas.restore();
  }

  void _drawFlopEar(Canvas canvas, Color outer, Color inner,
      {bool mirrored = false}) {
    final flip = mirrored ? -1.0 : 1.0;
    final path = Path();
    path.moveTo(0, 0);
    path.quadraticBezierTo(flip * -25, -15, flip * -20, 30);
    path.quadraticBezierTo(flip * -15, 45, 0, 35);
    path.close();
    canvas.drawPath(path, Paint()..color = outer);

    // Inner ear
    final inner2 = Path();
    inner2.moveTo(flip * -3, 5);
    inner2.quadraticBezierTo(flip * -18, -5, flip * -15, 25);
    inner2.quadraticBezierTo(flip * -12, 35, flip * -3, 28);
    inner2.close();
    canvas.drawPath(inner2, Paint()..color = inner);
  }

  void _drawFace(Canvas canvas) {
    canvas.save();
    canvas.rotate(expression.headTilt * 0.3);

    _drawEyes(canvas);
    _drawEyebrows(canvas);
    _drawNose(canvas);
    _drawMouth(canvas);
    _drawBlush(canvas);
    if (expression.tongueOut > 0) _drawTongue(canvas);

    canvas.restore();
  }

  void _drawEyes(Canvas canvas) {
    final blink = blinkPhase > 0.92 ? 0.05 : 1.0;
    final openness = expression.eyeOpenness * blink;

    for (final side in [-1.0, 1.0]) {
      final cx = side * 22;
      const cy = -55.0;

      // White
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: 22,
          height: 22 * openness.clamp(0.05, 1.5),
        ),
        Paint()..color = Colors.white,
      );

      // Pupil
      if (openness > 0.1) {
        final pupilR = 6.0 * expression.pupilSize;
        canvas.drawCircle(
          Offset(cx, cy),
          pupilR,
          Paint()..color = const Color(0xFF3E2723),
        );
        // Glint
        canvas.drawCircle(
          Offset(cx + 2, cy - 2),
          2,
          Paint()..color = Colors.white,
        );
      }

      // Eye outline
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: 22,
          height: 22 * openness.clamp(0.05, 1.5),
        ),
        Paint()
          ..color = const Color(0xFF5D4037).withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Crying tears
    if (expression.mouthSmile < -0.7 && expression.mouthOpen > 0.3) {
      for (final side in [-1.0, 1.0]) {
        final tearPhase = (breathPhase * 3 + side) % 1.0;
        canvas.drawCircle(
          Offset(side * 28, -48 + tearPhase * 30),
          3,
          Paint()..color = const Color(0xFF64B5F6).withValues(alpha: 0.5),
        );
      }
    }
  }

  void _drawEyebrows(Canvas canvas) {
    final browPaint = Paint()
      ..color = const Color(0xFF5D4037)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final side in [-1.0, 1.0]) {
      final cx = side * 22;
      const cy = -68.0;
      canvas.drawLine(
        Offset(cx - side * 10, cy + expression.browAngle * 8),
        Offset(cx + side * 10, cy - expression.browAngle * 4),
        browPaint,
      );
    }
  }

  void _drawNose(Canvas canvas) {
    // Big round dog nose
    final nosePath = Path();
    nosePath.moveTo(0, -35);
    nosePath.quadraticBezierTo(-10, -30, -8, -26);
    nosePath.quadraticBezierTo(0, -22, 8, -26);
    nosePath.quadraticBezierTo(10, -30, 0, -35);
    nosePath.close();
    canvas.drawPath(nosePath, Paint()..color = const Color(0xFF3E2723));

    // Nose shine
    canvas.drawCircle(
      const Offset(-2, -32),
      2,
      Paint()..color = Colors.white.withValues(alpha: 0.3),
    );
  }

  void _drawMouth(Canvas canvas) {
    final mouthPaint = Paint()
      ..color = const Color(0xFF5D4037)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final openAmount = expression.mouthOpen;
    final smile = expression.mouthSmile;

    if (openAmount > 0.3) {
      // Open mouth
      final mouthPath = Path();
      mouthPath.moveTo(-15, -22);
      mouthPath.quadraticBezierTo(0, -22 + openAmount * 20 + smile * 5, 15, -22);
      mouthPath.quadraticBezierTo(0, -22 + openAmount * 10, -15, -22);
      mouthPath.close();

      canvas.drawPath(
        mouthPath,
        Paint()..color = const Color(0xFFD32F2F).withValues(alpha: 0.6),
      );
      canvas.drawPath(mouthPath, mouthPaint);
    } else {
      // Closed mouth line
      final mouthPath = Path();
      mouthPath.moveTo(-12, -22);
      mouthPath.quadraticBezierTo(0, -22 + smile * 10, 12, -22);
      canvas.drawPath(mouthPath, mouthPaint);
    }
  }

  void _drawTongue(Canvas canvas) {
    final tongueLen = expression.tongueOut * 18;
    final tongueWobble = math.sin(breathPhase * 4 * math.pi) * 2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-7 + tongueWobble, -18, 14, tongueLen),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFFEF5350).withValues(alpha: 0.8),
    );
    // Tongue center line
    canvas.drawLine(
      Offset(0 + tongueWobble, -16),
      Offset(0 + tongueWobble, -18 + tongueLen - 4),
      Paint()
        ..color = const Color(0xFFD32F2F).withValues(alpha: 0.3)
        ..strokeWidth = 1,
    );
  }

  void _drawBlush(Canvas canvas) {
    if (expression.blush <= 0) return;
    final blushPaint = Paint()
      ..color = Color(0xFFFF8A80).withValues(alpha: expression.blush * 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawCircle(const Offset(-32, -42), 10, blushPaint);
    canvas.drawCircle(const Offset(32, -42), 10, blushPaint);
  }

  void _drawZzz(Canvas canvas) {
    final phase = breathPhase;
    final style = TextStyle(
      fontSize: 14 + phase * 4,
      fontWeight: FontWeight.bold,
      color: const Color(0xFF5C6BC0).withValues(alpha: 0.4 - phase * 0.2),
    );
    final tp = TextPainter(
      text: TextSpan(text: 'Z', style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(35 + phase * 15, -90 - phase * 25));

    final tp2 = TextPainter(
      text: TextSpan(text: 'z', style: style.copyWith(fontSize: 11 + phase * 3)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp2.paint(canvas, Offset(45 + phase * 10, -75 - phase * 20));
  }

  // ── Outfit Rendering ─────────────────────────────

  void _drawHat(Canvas canvas) {
    canvas.save();
    canvas.rotate(expression.headTilt * 0.3);

    switch (hatId) {
      case 'hat_cap':
        // Baseball cap
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -92), width: 70, height: 30),
          math.pi, math.pi, true,
          Paint()..color = const Color(0xFF1565C0),
        );
        // Visor
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(15, -85), width: 50, height: 15),
          -0.3, math.pi * 0.6, true,
          Paint()..color = const Color(0xFF0D47A1),
        );
        break;
      case 'hat_crown':
        final crownPaint = Paint()..color = const Color(0xFFFFD600);
        final crownPath = Path();
        crownPath.moveTo(-28, -85);
        crownPath.lineTo(-28, -105);
        crownPath.lineTo(-14, -95);
        crownPath.lineTo(0, -112);
        crownPath.lineTo(14, -95);
        crownPath.lineTo(28, -105);
        crownPath.lineTo(28, -85);
        crownPath.close();
        canvas.drawPath(crownPath, crownPaint);
        // Gems
        canvas.drawCircle(const Offset(0, -95), 3, Paint()..color = const Color(0xFFE53935));
        break;
      case 'hat_cowboy':
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -85), width: 90, height: 18),
          Paint()..color = const Color(0xFF795548),
        );
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -92), width: 55, height: 30),
          math.pi, math.pi, true,
          Paint()..color = const Color(0xFF8D6E63),
        );
        break;
      case 'hat_party':
        final partyPath = Path();
        partyPath.moveTo(-20, -85);
        partyPath.lineTo(0, -118);
        partyPath.lineTo(20, -85);
        partyPath.close();
        canvas.drawPath(partyPath, Paint()..color = const Color(0xFFE91E63));
        canvas.drawCircle(const Offset(0, -118), 4, Paint()..color = const Color(0xFFFFEB3B));
        break;
      case 'hat_pirate':
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -90), width: 80, height: 35),
          math.pi, math.pi, true,
          Paint()..color = const Color(0xFF212121),
        );
        // Skull
        canvas.drawCircle(const Offset(0, -96), 6, Paint()..color = Colors.white);
        break;
    }
    canvas.restore();
  }

  void _drawGlasses(Canvas canvas) {
    canvas.save();
    canvas.rotate(expression.headTilt * 0.3);

    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    switch (glassesId) {
      case 'glass_sun':
        framePaint.color = const Color(0xFF212121);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(-22, -55), width: 26, height: 22),
          framePaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(22, -55), width: 26, height: 22),
          framePaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(-22, -55), width: 26, height: 22),
          Paint()..color = const Color(0xFF37474F).withValues(alpha: 0.5),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(22, -55), width: 26, height: 22),
          Paint()..color = const Color(0xFF37474F).withValues(alpha: 0.5),
        );
        canvas.drawLine(
          const Offset(-9, -55), const Offset(9, -55), framePaint);
        break;
      case 'glass_nerd':
        framePaint.color = const Color(0xFF212121);
        canvas.drawRect(
          Rect.fromCenter(center: const Offset(-22, -55), width: 24, height: 20),
          framePaint,
        );
        canvas.drawRect(
          Rect.fromCenter(center: const Offset(22, -55), width: 24, height: 20),
          framePaint,
        );
        canvas.drawLine(
          const Offset(-10, -55), const Offset(10, -55), framePaint);
        break;
      case 'glass_star':
        framePaint.color = const Color(0xFFFFD600);
        framePaint.strokeWidth = 2;
        _drawStarShape(canvas, const Offset(-22, -55), 12, framePaint);
        _drawStarShape(canvas, const Offset(22, -55), 12, framePaint);
        canvas.drawLine(
            const Offset(-10, -55), const Offset(10, -55), framePaint);
        break;
      case 'glass_heart':
        framePaint.color = const Color(0xFFE91E63);
        for (final side in [-1.0, 1.0]) {
          final cx = side * 22;
          const cy = -55.0;
          canvas.drawCircle(Offset(cx - 5, cy - 3), 8, framePaint);
          canvas.drawCircle(Offset(cx + 5, cy - 3), 8, framePaint);
        }
        canvas.drawLine(
            const Offset(-10, -55), const Offset(10, -55), framePaint);
        break;
      case 'glass_pilot':
        framePaint.color = const Color(0xFF795548);
        for (final side in [-1.0, 1.0]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(side * 22, -55),
              width: 28,
              height: 24,
            ),
            framePaint,
          );
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(side * 22, -55),
              width: 28,
              height: 24,
            ),
            Paint()..color = const Color(0xFF4FC3F7).withValues(alpha: 0.25),
          );
        }
        canvas.drawLine(
            const Offset(-8, -55), const Offset(8, -55), framePaint);
        break;
    }
    canvas.restore();
  }

  void _drawCostume(Canvas canvas) {
    switch (costumeId) {
      case 'cost_astro':
        // Space suit collar
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -10), width: 130, height: 40),
          0, math.pi, true,
          Paint()..color = Colors.white.withValues(alpha: 0.5),
        );
        // Helmet visor
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -50), width: 90, height: 80),
          Paint()
            ..color = const Color(0xFF90CAF9).withValues(alpha: 0.15)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        break;
      case 'cost_hero':
        // Cape
        final capePath = Path();
        capePath.moveTo(-50, -5);
        capePath.quadraticBezierTo(-60, 40, -40, 70);
        capePath.lineTo(40, 70);
        capePath.quadraticBezierTo(60, 40, 50, -5);
        capePath.close();
        canvas.drawPath(
          capePath,
          Paint()..color = const Color(0xFFD32F2F).withValues(alpha: 0.4),
        );
        break;
      case 'cost_ninja':
        // Headband
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, -62), width: 100, height: 10),
            const Radius.circular(5),
          ),
          Paint()..color = const Color(0xFF212121).withValues(alpha: 0.6),
        );
        // Band tail
        canvas.drawLine(
          const Offset(50, -62),
          const Offset(65, -55),
          Paint()
            ..color = const Color(0xFF212121).withValues(alpha: 0.5)
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round,
        );
        break;
      case 'cost_pirate':
        // Eye patch
        canvas.drawCircle(
          const Offset(-22, -55),
          12,
          Paint()..color = const Color(0xFF212121).withValues(alpha: 0.7),
        );
        canvas.drawLine(
          const Offset(-22, -68), const Offset(22, -68),
          Paint()
            ..color = const Color(0xFF212121).withValues(alpha: 0.5)
            ..strokeWidth = 2,
        );
        break;
      case 'cost_robot':
        // Antenna
        canvas.drawLine(
          const Offset(0, -92), const Offset(0, -108),
          Paint()
            ..color = const Color(0xFF78909C)
            ..strokeWidth = 3,
        );
        canvas.drawCircle(
          const Offset(0, -110),
          5,
          Paint()..color = const Color(0xFFFF5252),
        );
        // Visor
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, -55), width: 55, height: 18),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFF00BCD4).withValues(alpha: 0.3),
        );
        break;
    }
  }

  void _drawStarShape(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + i * 4 * math.pi / 5;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(DogPainter oldDelegate) => true;
}
