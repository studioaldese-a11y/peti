import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/cat_emotion.dart';

/// Custom painter that draws the entire Mimik Kedi character procedurally.
/// All facial features are driven by [ExpressionData] for smooth transitions.
class CatPainter extends CustomPainter {
  final ExpressionData expression;
  final double breathPhase; // 0-1 breathing cycle
  final double blinkPhase; // 0-1, >0.9 means blinking
  final double tailPhase; // 0-2π sinusoidal tail wave
  final double mood; // 0-1
  final double spinAngle; // for dizzy rotation
  final bool isSleeping;
  final double shiverPhase; // 0-2π for ear twitch oscillation
  final String? hatId;
  final String? glassesId;
  final String? costumeId;

  CatPainter({
    required this.expression,
    required this.breathPhase,
    required this.blinkPhase,
    required this.tailPhase,
    required this.mood,
    this.spinAngle = 0.0,
    this.isSleeping = false,
    this.shiverPhase = 0.0,
    this.hatId,
    this.glassesId,
    this.costumeId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final scale = math.min(size.width, size.height) / 400;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);

    // Apply spin for dizzy state
    if (spinAngle != 0) {
      canvas.rotate(spinAngle);
    }

    // Apply head tilt
    canvas.rotate(expression.headTilt);

    // Breathing effect: subtle Y-scale oscillation
    final breathScale = 1.0 + math.sin(breathPhase * 2 * math.pi) * 0.02;
    final breathOffsetY = math.sin(breathPhase * 2 * math.pi) * 3;

    canvas.translate(0, breathOffsetY);

    // Body bounce
    final bounceY = math.sin(breathPhase * 4 * math.pi) * expression.bodyBounce * 20;
    canvas.translate(0, bounceY);

    _drawShadow(canvas);
    _drawTail(canvas);
    _drawBody(canvas, breathScale);
    if (costumeId != null) _drawCostume(canvas);
    _drawHead(canvas);
    _drawEars(canvas);
    _drawFace(canvas);
    if (hatId != null) _drawHat(canvas);
    if (glassesId != null) _drawGlasses(canvas);

    if (isSleeping) {
      _drawZzz(canvas);
    }

    canvas.restore();
  }

  void _drawShadow(Canvas canvas) {
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 95), width: 160, height: 30),
      shadowPaint,
    );
  }

  void _drawTail(Canvas canvas) {
    final tailPaint = Paint()
      ..color = const Color(0xFFFF9E44)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final tailWave = math.sin(tailPhase * expression.tailSpeed) * 30;
    final tailWave2 = math.cos(tailPhase * expression.tailSpeed * 0.7) * 15;

    final path = Path();
    path.moveTo(55, 50);
    path.cubicTo(
      90 + tailWave, 30 + tailWave2,
      110 + tailWave * 0.5, -10 + tailWave2,
      95 + tailWave, -40 + tailWave2,
    );

    // Tail tip - darker
    final tipPaint = Paint()
      ..color = const Color(0xFFE8870A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;

    final tipPath = Path();
    tipPath.moveTo(95 + tailWave, -40 + tailWave2);
    tipPath.cubicTo(
      85 + tailWave * 0.8, -55 + tailWave2,
      100 + tailWave * 0.3, -65 + tailWave2,
      90 + tailWave * 0.5, -70 + tailWave2,
    );

    canvas.drawPath(path, tailPaint);
    canvas.drawPath(tipPath, tipPaint);
  }

  void _drawBody(Canvas canvas, double breathScale) {
    canvas.save();
    canvas.scale(1.0, breathScale);

    // Body gradient
    final bodyRect = Rect.fromCenter(
        center: const Offset(0, 30), width: 150, height: 130);
    final bodyGradient = RadialGradient(
      center: const Alignment(-0.2, -0.3),
      colors: [
        const Color(0xFFFFBE6F),
        const Color(0xFFFF9E44),
      ],
    );

    final bodyPaint = Paint()
      ..shader = bodyGradient.createShader(bodyRect);

    // Body shape — soft rounded
    final bodyPath = Path();
    bodyPath.addRRect(RRect.fromRectAndRadius(
      bodyRect,
      const Radius.circular(60),
    ));
    canvas.drawPath(bodyPath, bodyPaint);

    // Belly — lighter circle
    final bellyPaint = Paint()..color = const Color(0xFFFFDFA8);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 45), width: 90, height: 70),
      bellyPaint,
    );

    // Paws
    final pawPaint = Paint()..color = const Color(0xFFFF9E44);
    // Left paw
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-40, 85), width: 40, height: 25),
      pawPaint,
    );
    // Right paw
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(40, 85), width: 40, height: 25),
      pawPaint,
    );

    // Paw pads
    final padPaint = Paint()..color = const Color(0xFFFF85B0);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-40, 88), width: 18, height: 12),
      padPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(40, 88), width: 18, height: 12),
      padPaint,
    );

    canvas.restore();
  }

  void _drawHead(Canvas canvas) {
    // Head — main circle
    final headRect =
        Rect.fromCenter(center: const Offset(0, -30), width: 160, height: 150);
    final headGradient = RadialGradient(
      center: const Alignment(-0.2, -0.4),
      colors: [
        const Color(0xFFFFCB80),
        const Color(0xFFFFAA4E),
      ],
    );
    final headPaint = Paint()
      ..shader = headGradient.createShader(headRect);

    canvas.drawOval(headRect, headPaint);

    // Forehead lighter patch
    final foreheadPaint = Paint()..color = const Color(0xFFFFDFA8).withValues(alpha: 0.5);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -50), width: 70, height: 40),
      foreheadPaint,
    );
  }

  void _drawEars(Canvas canvas) {
    final earColor = const Color(0xFFFF9E44);
    final innerEarColor = const Color(0xFFFF85B0);

    // Shiver oscillation for bathroom alert effect
    final shiverOffset = expression.shiverAmount > 0
        ? math.sin(shiverPhase * 8) * expression.shiverAmount * 0.08
        : 0.0;

    // Left ear
    canvas.save();
    canvas.translate(-50, -90);
    canvas.rotate(-0.2 + expression.earAngle + shiverOffset);
    _drawSingleEar(canvas, earColor, innerEarColor);
    canvas.restore();

    // Right ear
    canvas.save();
    canvas.translate(50, -90);
    canvas.rotate(0.2 - expression.earAngle - shiverOffset);
    _drawSingleEar(canvas, earColor, innerEarColor, mirrored: true);
    canvas.restore();
  }

  void _drawSingleEar(Canvas canvas, Color outer, Color inner,
      {bool mirrored = false}) {
    final sign = mirrored ? -1.0 : 1.0;

    // Outer ear
    final outerPath = Path();
    outerPath.moveTo(-20 * sign, 20);
    outerPath.lineTo(-5 * sign, -35);
    outerPath.lineTo(25 * sign, 15);
    outerPath.close();
    canvas.drawPath(outerPath, Paint()..color = outer);

    // Inner ear
    final innerPath = Path();
    innerPath.moveTo(-12 * sign, 14);
    innerPath.lineTo(-3 * sign, -22);
    innerPath.lineTo(16 * sign, 10);
    innerPath.close();
    canvas.drawPath(innerPath, Paint()..color = inner);
  }

  void _drawFace(Canvas canvas) {
    _drawEyes(canvas);
    _drawEyebrows(canvas);
    _drawNose(canvas);
    _drawMouth(canvas);
    if (expression.tongueOut > 0) _drawTongue(canvas);
    _drawWhiskers(canvas);
    _drawBlush(canvas);

    // Crying tears
    if (expression.mouthSmile < -0.7 && expression.mouthOpenness > 0.3) {
      for (final side in [-1.0, 1.0]) {
        final tearPhase = (breathPhase * 3 + side) % 1.0;
        canvas.drawCircle(
          Offset(side * 38, -28 + tearPhase * 30),
          3,
          Paint()..color = const Color(0xFF64B5F6).withValues(alpha: 0.5),
        );
      }
    }
  }

  void _drawEyes(Canvas canvas) {
    final eyeY = -35.0;
    const eyeSpacing = 30.0;

    // Actual eye openness with blink override
    double actualOpenness = expression.eyeOpenness;
    if (blinkPhase > 0.92 && !isSleeping) {
      // Blink: close then open quickly
      final blinkT = (blinkPhase - 0.92) / 0.08;
      final blinkCurve = math.sin(blinkT * math.pi);
      actualOpenness *= (1.0 - blinkCurve * 0.95);
    }

    for (final side in [-1.0, 1.0]) {
      final eyeX = side * eyeSpacing;

      // Eye white
      final eyeHeight = 28 * actualOpenness;
      final eyeWidth = 24.0;

      if (eyeHeight > 0.5) {
        // White sclera
        final eyeRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(eyeX, eyeY),
              width: eyeWidth,
              height: eyeHeight.clamp(1, 50)),
          Radius.circular(eyeHeight.clamp(1, 15)),
        );
        canvas.drawRRect(eyeRect, Paint()..color = Colors.white);

        // Outline
        canvas.drawRRect(
          eyeRect,
          Paint()
            ..color = const Color(0xFF3A2A1A)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );

        // Pupil
        if (actualOpenness > 0.15) {
          final pupilSize = 8.0 * expression.pupilSize;
          canvas.drawCircle(
            Offset(eyeX, eyeY),
            pupilSize.clamp(2, 16),
            Paint()..color = const Color(0xFF2A1A0A),
          );

          // Pupil highlight
          canvas.drawCircle(
            Offset(eyeX - 3, eyeY - 3),
            3,
            Paint()..color = Colors.white.withValues(alpha: 0.9),
          );
          canvas.drawCircle(
            Offset(eyeX + 2, eyeY + 1),
            1.5,
            Paint()..color = Colors.white.withValues(alpha: 0.5),
          );
        }
      } else {
        // Eyes fully closed — draw a line
        canvas.drawLine(
          Offset(eyeX - 12, eyeY),
          Offset(eyeX + 12, eyeY),
          Paint()
            ..color = const Color(0xFF3A2A1A)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  void _drawEyebrows(Canvas canvas) {
    final browPaint = Paint()
      ..color = const Color(0xFFCC7722)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 30, -55);
      canvas.rotate(expression.browAngle * side);

      final browPath = Path();
      browPath.moveTo(-12 * side, 0);
      browPath.quadraticBezierTo(0, -6, 12 * side, 2);
      canvas.drawPath(browPath, browPaint);

      canvas.restore();
    }
  }

  void _drawNose(Canvas canvas) {
    final nosePaint = Paint()..color = const Color(0xFFFF7EB0);
    final nosePath = Path();
    nosePath.moveTo(0, -18);
    nosePath.lineTo(-6, -12);
    nosePath.lineTo(6, -12);
    nosePath.close();
    canvas.drawPath(nosePath, nosePaint);

    // Nose highlight
    canvas.drawCircle(
      const Offset(-1, -16),
      1.5,
      Paint()..color = Colors.white.withValues(alpha: 0.4),
    );
  }

  void _drawMouth(Canvas canvas) {
    final mouthPaint = Paint()
      ..color = const Color(0xFF3A2A1A)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final mouthY = -6.0;
    final smileAmount = expression.mouthSmile * 12;
    final openAmount = expression.mouthOpenness * 20;

    if (openAmount > 2) {
      // Open mouth — filled oval
      final mouthRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, mouthY + openAmount / 2),
          width: 24 + openAmount * 0.5,
          height: openAmount.clamp(4, 30),
        ),
        Radius.circular(openAmount.clamp(2, 15)),
      );

      // Mouth interior
      canvas.drawRRect(mouthRect, Paint()..color = const Color(0xFF8B2252));

      // Mouth outline
      canvas.drawRRect(mouthRect, mouthPaint);
    } else {
      // Closed mouth — curved line
      // Cat-style W mouth
      final path = Path();
      path.moveTo(-14, mouthY);
      path.quadraticBezierTo(-7, mouthY + smileAmount, 0, mouthY - 2);
      path.quadraticBezierTo(7, mouthY + smileAmount, 14, mouthY);
      canvas.drawPath(path, mouthPaint);
    }
  }

  void _drawTongue(Canvas canvas) {
    final tongueLen = expression.tongueOut * 16;
    final tongueWobble = math.sin(breathPhase * 4 * math.pi) * 2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-6 + tongueWobble, -4, 12, tongueLen),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFFF6B9D).withValues(alpha: 0.8),
    );
    // Tongue center line
    canvas.drawLine(
      Offset(0 + tongueWobble, -2),
      Offset(0 + tongueWobble, -4 + tongueLen - 3),
      Paint()
        ..color = const Color(0xFFE91E63).withValues(alpha: 0.3)
        ..strokeWidth = 1,
    );
  }

  void _drawWhiskers(Canvas canvas) {
    final whiskerPaint = Paint()
      ..color = const Color(0xFF3A2A1A).withValues(alpha: 0.3)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (final side in [-1.0, 1.0]) {
      // Three whiskers per side
      for (int i = 0; i < 3; i++) {
        final angle = (i - 1) * 0.15;
        final startX = side * 25;
        final startY = -14.0 + i * 5;
        final endX = side * 65;
        final endY = startY + angle * 30;

        canvas.drawLine(
          Offset(startX, startY),
          Offset(endX, endY),
          whiskerPaint,
        );
      }
    }
  }

  void _drawBlush(Canvas canvas) {
    if (expression.blush <= 0) return;

    final blushPaint = Paint()
      ..color = const Color(0xFFFF7EB0).withValues(alpha: expression.blush * 0.4);

    // Left blush
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-38, -20), width: 22, height: 14),
      blushPaint,
    );
    // Right blush
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(38, -20), width: 22, height: 14),
      blushPaint,
    );
  }

  void _drawZzz(Canvas canvas) {
    final zOffset = math.sin(tailPhase * 0.5) * 5;

    for (int i = 0; i < 3; i++) {
      final x = 60.0 + i * 18;
      final y = -80.0 - i * 22 + zOffset * (i + 1) * 0.3;
      final size = 8.0 + i * 4;

      final textPainter = TextPainter(
        text: TextSpan(
          text: 'Z',
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF6B8FD4).withValues(alpha: 0.7 - i * 0.15),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(canvas, Offset(x, y));
    }
  }

  // ── Outfit Rendering ─────────────────────────────

  void _drawHat(Canvas canvas) {
    switch (hatId) {
      case 'cat_hat_bow':
        // Cute bow on head
        final bowPaint = Paint()..color = const Color(0xFFE91E63);
        // Left loop
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(-12, -100), width: 20, height: 14),
          bowPaint,
        );
        // Right loop
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(12, -100), width: 20, height: 14),
          bowPaint,
        );
        // Center knot
        canvas.drawCircle(
          const Offset(0, -100), 5,
          Paint()..color = const Color(0xFFC2185B),
        );
        // Ribbon tails
        canvas.drawLine(
          const Offset(0, -95), const Offset(-8, -82),
          Paint()..color = const Color(0xFFE91E63)..strokeWidth = 3..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          const Offset(0, -95), const Offset(8, -82),
          Paint()..color = const Color(0xFFE91E63)..strokeWidth = 3..strokeCap = StrokeCap.round,
        );
        break;
      case 'cat_hat_tiara':
        // Princess tiara
        final tiaraPaint = Paint()..color = const Color(0xFFFFD600);
        final tiaraPath = Path();
        tiaraPath.moveTo(-30, -95);
        tiaraPath.lineTo(-20, -112);
        tiaraPath.lineTo(-10, -100);
        tiaraPath.lineTo(0, -118);
        tiaraPath.lineTo(10, -100);
        tiaraPath.lineTo(20, -112);
        tiaraPath.lineTo(30, -95);
        canvas.drawPath(tiaraPath, tiaraPaint);
        // Gems
        canvas.drawCircle(const Offset(0, -110), 3, Paint()..color = const Color(0xFFE91E63));
        canvas.drawCircle(const Offset(-15, -105), 2, Paint()..color = const Color(0xFF2196F3));
        canvas.drawCircle(const Offset(15, -105), 2, Paint()..color = const Color(0xFF2196F3));
        break;
      case 'cat_hat_beret':
        // French beret
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -100), width: 70, height: 20),
          Paint()..color = const Color(0xFFD32F2F),
        );
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -105), width: 60, height: 30),
          math.pi, math.pi, true,
          Paint()..color = const Color(0xFFE53935),
        );
        // Nub on top
        canvas.drawCircle(const Offset(0, -115), 4, Paint()..color = const Color(0xFFB71C1C));
        break;
      case 'cat_hat_witch':
        // Witch hat
        final witchPath = Path();
        witchPath.moveTo(-30, -95);
        witchPath.lineTo(0, -140);
        witchPath.lineTo(30, -95);
        witchPath.close();
        canvas.drawPath(witchPath, Paint()..color = const Color(0xFF4A148C));
        // Brim
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -95), width: 80, height: 15),
          Paint()..color = const Color(0xFF6A1B9A),
        );
        // Buckle
        canvas.drawRect(
          Rect.fromCenter(center: const Offset(0, -105), width: 12, height: 8),
          Paint()..color = const Color(0xFFFFD600),
        );
        break;
      case 'cat_hat_flower':
        // Flower crown
        final flowerColors = [
          const Color(0xFFE91E63),
          const Color(0xFFFF9800),
          const Color(0xFF9C27B0),
          const Color(0xFFFF5722),
          const Color(0xFFF44336),
        ];
        for (int i = 0; i < 5; i++) {
          final angle = -math.pi * 0.8 + i * math.pi * 0.4;
          final cx = math.cos(angle) * 35;
          final cy = -100 + math.sin(angle) * 8;
          canvas.drawCircle(Offset(cx, cy), 7, Paint()..color = flowerColors[i]);
          canvas.drawCircle(Offset(cx, cy), 3, Paint()..color = const Color(0xFFFFEB3B));
        }
        // Vine
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -95), width: 80, height: 20),
          math.pi, math.pi, false,
          Paint()..color = const Color(0xFF4CAF50)..strokeWidth = 2..style = PaintingStyle.stroke,
        );
        break;
    }
  }

  void _drawGlasses(Canvas canvas) {
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    switch (glassesId) {
      case 'cat_glass_round':
        framePaint.color = const Color(0xFF795548);
        for (final side in [-1.0, 1.0]) {
          canvas.drawCircle(
            Offset(side * 30, -35), 13, framePaint,
          );
        }
        canvas.drawLine(
          const Offset(-17, -35), const Offset(17, -35), framePaint);
        break;
      case 'cat_glass_cat_eye':
        framePaint.color = const Color(0xFFE91E63);
        for (final side in [-1.0, 1.0]) {
          final path = Path();
          final cx = side * 30;
          path.moveTo(cx - 14, -32);
          path.quadraticBezierTo(cx, -45, cx + 14 * side, -38);
          path.quadraticBezierTo(cx, -28, cx - 14, -32);
          path.close();
          canvas.drawPath(path, framePaint);
        }
        canvas.drawLine(
          const Offset(-16, -35), const Offset(16, -35), framePaint);
        break;
      case 'cat_glass_star':
        framePaint.color = const Color(0xFFFFD600);
        framePaint.strokeWidth = 2;
        _drawStarShape(canvas, const Offset(-30, -35), 14, framePaint);
        _drawStarShape(canvas, const Offset(30, -35), 14, framePaint);
        canvas.drawLine(
            const Offset(-16, -35), const Offset(16, -35), framePaint);
        break;
      case 'cat_glass_heart':
        framePaint.color = const Color(0xFFE91E63);
        for (final side in [-1.0, 1.0]) {
          final cx = side * 30;
          const cy = -35.0;
          canvas.drawCircle(Offset(cx - 5, cy - 3), 8, framePaint);
          canvas.drawCircle(Offset(cx + 5, cy - 3), 8, framePaint);
        }
        canvas.drawLine(
            const Offset(-16, -35), const Offset(16, -35), framePaint);
        break;
      case 'cat_glass_monocle':
        framePaint.color = const Color(0xFFFFD600);
        framePaint.strokeWidth = 3;
        // Single monocle on right eye
        canvas.drawCircle(const Offset(30, -35), 14, framePaint);
        // Chain
        canvas.drawLine(
          const Offset(30, -21), const Offset(25, 10),
          Paint()..color = const Color(0xFFFFD600)..strokeWidth = 1.5..style = PaintingStyle.stroke,
        );
        break;
    }
  }

  void _drawCostume(Canvas canvas) {
    switch (costumeId) {
      case 'cat_cost_princess':
        // Princess dress collar
        final dressPath = Path();
        dressPath.moveTo(-55, 30);
        dressPath.quadraticBezierTo(-60, 70, -35, 90);
        dressPath.lineTo(35, 90);
        dressPath.quadraticBezierTo(60, 70, 55, 30);
        dressPath.close();
        canvas.drawPath(
          dressPath,
          Paint()..color = const Color(0xFFE91E63).withValues(alpha: 0.3),
        );
        // Sparkles
        canvas.drawCircle(const Offset(-20, 55), 2, Paint()..color = const Color(0xFFFFD600));
        canvas.drawCircle(const Offset(15, 65), 2, Paint()..color = const Color(0xFFFFD600));
        canvas.drawCircle(const Offset(0, 50), 1.5, Paint()..color = const Color(0xFFFFD600));
        break;
      case 'cat_cost_wizard':
        // Wizard robe collar
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -10), width: 140, height: 40),
          0, math.pi, true,
          Paint()..color = const Color(0xFF283593).withValues(alpha: 0.4),
        );
        // Stars on robe
        canvas.drawCircle(const Offset(-25, 45), 3, Paint()..color = const Color(0xFFFFD600).withValues(alpha: 0.6));
        canvas.drawCircle(const Offset(20, 55), 2, Paint()..color = const Color(0xFFFFD600).withValues(alpha: 0.6));
        break;
      case 'cat_cost_sailor':
        // Sailor collar
        final collarPaint = Paint()..color = const Color(0xFF1565C0).withValues(alpha: 0.4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, -5), width: 110, height: 20),
            const Radius.circular(10),
          ),
          collarPaint,
        );
        // Anchor
        canvas.drawCircle(const Offset(0, 40), 8, Paint()..color = const Color(0xFF1565C0).withValues(alpha: 0.3));
        canvas.drawLine(
          const Offset(0, 34), const Offset(0, 46),
          Paint()..color = Colors.white.withValues(alpha: 0.5)..strokeWidth = 2,
        );
        break;
      case 'cat_cost_detective':
        // Detective coat collar
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, -8), width: 120, height: 15),
            const Radius.circular(7),
          ),
          Paint()..color = const Color(0xFF795548).withValues(alpha: 0.5),
        );
        // Magnifying glass
        canvas.drawCircle(
          const Offset(55, 20), 10,
          Paint()..color = const Color(0xFF90CAF9).withValues(alpha: 0.3),
        );
        canvas.drawCircle(
          const Offset(55, 20), 10,
          Paint()..color = const Color(0xFF795548)..style = PaintingStyle.stroke..strokeWidth = 2,
        );
        canvas.drawLine(
          const Offset(62, 28), const Offset(70, 38),
          Paint()..color = const Color(0xFF795548)..strokeWidth = 3..strokeCap = StrokeCap.round,
        );
        break;
      case 'cat_cost_fairy':
        // Fairy wings
        for (final side in [-1.0, 1.0]) {
          final wingPath = Path();
          wingPath.moveTo(side * 50, 10);
          wingPath.quadraticBezierTo(side * 85, -20, side * 70, -50);
          wingPath.quadraticBezierTo(side * 55, -30, side * 50, 10);
          wingPath.close();
          canvas.drawPath(
            wingPath,
            Paint()..color = const Color(0xFFCE93D8).withValues(alpha: 0.3),
          );
          // Lower wing
          final lowerPath = Path();
          lowerPath.moveTo(side * 50, 20);
          lowerPath.quadraticBezierTo(side * 80, 40, side * 65, 60);
          lowerPath.quadraticBezierTo(side * 55, 45, side * 50, 20);
          lowerPath.close();
          canvas.drawPath(
            lowerPath,
            Paint()..color = const Color(0xFFE1BEE7).withValues(alpha: 0.25),
          );
        }
        // Sparkle dust
        canvas.drawCircle(const Offset(-60, -10), 2, Paint()..color = const Color(0xFFFFD600).withValues(alpha: 0.6));
        canvas.drawCircle(const Offset(65, 0), 1.5, Paint()..color = const Color(0xFFFFD600).withValues(alpha: 0.5));
        canvas.drawCircle(const Offset(-55, 30), 1.5, Paint()..color = const Color(0xFFFFD600).withValues(alpha: 0.4));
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
  bool shouldRepaint(CatPainter oldDelegate) {
    return true; // Always repaint for smooth animations
  }
}
