// Mimik Kedi V2 painter — redesigned 2D mascot cat character.
// Grey fur, lighter belly, big rounded green eyes, pink nose,
// oversized head, chubby body, short paws, friendly expression.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/cat_emotion.dart';

/// V2 Cat painter: a cute grey mascot cat with big green eyes.
/// All facial features driven by [ExpressionData] for smooth transitions.
class CatPainterV2 extends CustomPainter {
  final ExpressionData expression;
  final double breathPhase;       // 0-1 breathing cycle
  final double blinkPhase;        // 0-1, >0.9 means blinking
  final double tailPhase;         // 0-2π sinusoidal tail wave
  final double mood;              // 0-1
  final double spinAngle;         // for dizzy rotation
  final bool isSleeping;
  final double shiverPhase;       // 0-2π for ear twitch
  final String? hatId;
  final String? glassesId;
  final String? costumeId;

  // ── V2 Color Palette ──────────────────────────────
  static const _greyFur       = Color(0xFF8E9AAF);  // Main grey
  static const _greyFurDark   = Color(0xFF7A8598);  // Darker grey
  static const _greyFurLight  = Color(0xFFB8C4D8);  // Lighter grey (belly / inner)
  static const _bellyColor    = Color(0xFFD6DEEB);  // Very light belly
  static const _earInner      = Color(0xFFF5B7C5);  // Soft pink inner ear
  static const _noseColor     = Color(0xFFF48FB1);  // Pink nose
  static const _eyeColor      = Color(0xFF4CAF50);  // Green eyes
  static const _eyeColorDark  = Color(0xFF2E7D32);  // Dark green iris ring
  static const _pupilColor    = Color(0xFF1B2631);  // Near-black pupil
  static const _mouthInterior = Color(0xFF8B2252);
  static const _outlineColor  = Color(0xFF3A3A50);
  static const _pawPadColor   = Color(0xFFF8BBD0);  // Paw pads pink
  static const _whiskerColor  = Color(0xFF9E9E9E);
  static const _tongueColor   = Color(0xFFEF9A9A);

  CatPainterV2({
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

    // Spin for dizzy state
    if (spinAngle != 0) canvas.rotate(spinAngle);

    // Head tilt
    canvas.rotate(expression.headTilt);

    // Breathing
    final breathScale = 1.0 + math.sin(breathPhase * 2 * math.pi) * 0.02;
    final breathOffsetY = math.sin(breathPhase * 2 * math.pi) * 3;
    canvas.translate(0, breathOffsetY);

    // Body bounce
    final bounceY =
        math.sin(breathPhase * 4 * math.pi) * expression.bodyBounce * 20;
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
    if (isSleeping) _drawZzz(canvas);

    canvas.restore();
  }

  // ── Shadow ────────────────────────────────────────
  void _drawShadow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 95), width: 150, height: 28),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
  }

  // ── Tail ──────────────────────────────────────────
  void _drawTail(Canvas canvas) {
    final wave = math.sin(tailPhase * expression.tailSpeed) * 28;
    final wave2 = math.cos(tailPhase * expression.tailSpeed * 0.7) * 14;

    final path = Path()
      ..moveTo(55, 48)
      ..cubicTo(88 + wave, 28 + wave2, 108 + wave * 0.5, -8 + wave2,
          93 + wave, -38 + wave2);

    canvas.drawPath(
      path,
      Paint()
        ..color = _greyFur
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round,
    );

    // Tail tip — darker
    final tipPath = Path()
      ..moveTo(93 + wave, -38 + wave2)
      ..cubicTo(83 + wave * 0.8, -53 + wave2, 98 + wave * 0.3, -63 + wave2,
          88 + wave * 0.5, -68 + wave2);

    canvas.drawPath(
      tipPath,
      Paint()
        ..color = _greyFurDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round,
    );
  }

  // ── Body ──────────────────────────────────────────
  void _drawBody(Canvas canvas, double breathScale) {
    canvas.save();
    canvas.scale(1.0, breathScale);

    // Body shape — chubby rounded rectangle
    final bodyRect =
        Rect.fromCenter(center: const Offset(0, 32), width: 145, height: 125);
    final bodyGradient = RadialGradient(
      center: const Alignment(-0.2, -0.3),
      colors: [_greyFurLight, _greyFur],
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(58)),
      Paint()..shader = bodyGradient.createShader(bodyRect),
    );

    // Belly — lighter oval
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 46), width: 88, height: 68),
      Paint()..color = _bellyColor,
    );

    // Short chubby paws
    final pawPaint = Paint()..color = _greyFur;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-38, 84), width: 38, height: 24),
      pawPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(38, 84), width: 38, height: 24),
      pawPaint,
    );

    // Paw pads — pink
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-38, 87), width: 16, height: 11),
      Paint()..color = _pawPadColor,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(38, 87), width: 16, height: 11),
      Paint()..color = _pawPadColor,
    );

    // Small paw toe beans
    for (final side in [-1.0, 1.0]) {
      final cx = side * 38;
      for (int i = 0; i < 3; i++) {
        canvas.drawCircle(
          Offset(cx + (i - 1) * 5 * side, 82),
          2.0,
          Paint()..color = _pawPadColor.withValues(alpha: 0.7),
        );
      }
    }

    canvas.restore();
  }

  // ── Head (oversized!) ─────────────────────────────
  void _drawHead(Canvas canvas) {
    // Oversized head — bigger ratio than body
    final headRect = Rect.fromCenter(
        center: const Offset(0, -32), width: 175, height: 165);
    final headGradient = RadialGradient(
      center: const Alignment(-0.2, -0.4),
      colors: [_greyFurLight, _greyFur],
    );
    canvas.drawOval(
      headRect,
      Paint()..shader = headGradient.createShader(headRect),
    );

    // Cheek tufts — slightly lighter fur on sides
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(side * 65, -15), width: 40, height: 30),
        Paint()..color = _greyFurLight.withValues(alpha: 0.4),
      );
    }

    // Forehead lighter patch
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -52), width: 65, height: 38),
      Paint()..color = _bellyColor.withValues(alpha: 0.3),
    );

    // Muzzle area — lighter
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -8), width: 60, height: 35),
      Paint()..color = _bellyColor.withValues(alpha: 0.5),
    );
  }

  // ── Ears ──────────────────────────────────────────
  void _drawEars(Canvas canvas) {
    final shiverOffset = expression.shiverAmount > 0
        ? math.sin(shiverPhase * 8) * expression.shiverAmount * 0.08
        : 0.0;

    // Left ear
    canvas.save();
    canvas.translate(-55, -100);
    canvas.rotate(-0.2 + expression.earAngle + shiverOffset);
    _drawSingleEar(canvas, _greyFur, _earInner);
    canvas.restore();

    // Right ear
    canvas.save();
    canvas.translate(55, -100);
    canvas.rotate(0.2 - expression.earAngle - shiverOffset);
    _drawSingleEar(canvas, _greyFur, _earInner, mirrored: true);
    canvas.restore();
  }

  void _drawSingleEar(Canvas canvas, Color outer, Color inner,
      {bool mirrored = false}) {
    final sign = mirrored ? -1.0 : 1.0;

    // Outer ear — pointed triangle
    final outerPath = Path()
      ..moveTo(-22 * sign, 22)
      ..lineTo(-6 * sign, -40)
      ..lineTo(28 * sign, 18)
      ..close();
    canvas.drawPath(outerPath, Paint()..color = outer);

    // Inner ear — smaller triangle
    final innerPath = Path()
      ..moveTo(-14 * sign, 16)
      ..lineTo(-4 * sign, -28)
      ..lineTo(18 * sign, 12)
      ..close();
    canvas.drawPath(innerPath, Paint()..color = inner);
  }

  // ── Face ──────────────────────────────────────────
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
          Offset(side * 40, -30 + tearPhase * 30),
          3,
          Paint()..color = const Color(0xFF64B5F6).withValues(alpha: 0.5),
        );
      }
    }
  }

  // ── Eyes (big rounded green) ──────────────────────
  void _drawEyes(Canvas canvas) {
    const eyeY = -36.0;
    const eyeSpacing = 32.0;

    double actualOpenness = expression.eyeOpenness;
    if (blinkPhase > 0.92 && !isSleeping) {
      final blinkT = (blinkPhase - 0.92) / 0.08;
      final blinkCurve = math.sin(blinkT * math.pi);
      actualOpenness *= (1.0 - blinkCurve * 0.95);
    }

    for (final side in [-1.0, 1.0]) {
      final eyeX = side * eyeSpacing;
      final eyeHeight = 32 * actualOpenness;  // bigger eyes
      const eyeWidth = 28.0;

      if (eyeHeight > 0.5) {
        // White sclera
        final eyeRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(eyeX, eyeY),
            width: eyeWidth,
            height: eyeHeight.clamp(1, 55),
          ),
          Radius.circular(eyeHeight.clamp(1, 16)),
        );
        canvas.drawRRect(eyeRect, Paint()..color = Colors.white);

        // Green iris
        if (actualOpenness > 0.15) {
          final irisSize = 12.0 * expression.pupilSize;
          // Outer iris ring (dark green)
          canvas.drawCircle(
            Offset(eyeX, eyeY),
            irisSize.clamp(4, 18),
            Paint()..color = _eyeColorDark,
          );
          // Inner iris (green)
          canvas.drawCircle(
            Offset(eyeX, eyeY),
            (irisSize * 0.8).clamp(3, 15),
            Paint()..color = _eyeColor,
          );
          // Pupil (vertical cat slit when calm, round when excited)
          final exciteFactor = (expression.pupilSize - 0.8).clamp(0.0, 0.6);
          final pupilW = 4.0 + exciteFactor * 6;
          final pupilH = (irisSize * 0.65).clamp(3, 12);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(eyeX, eyeY),
              width: pupilW,
              height: pupilH.toDouble(),
            ),
            Paint()..color = _pupilColor,
          );

          // Highlight sparkle
          canvas.drawCircle(
            Offset(eyeX - 4, eyeY - 4),
            3.5,
            Paint()..color = Colors.white.withValues(alpha: 0.9),
          );
          canvas.drawCircle(
            Offset(eyeX + 2.5, eyeY + 2),
            1.5,
            Paint()..color = Colors.white.withValues(alpha: 0.5),
          );
        }

        // Eye outline
        canvas.drawRRect(
          eyeRect,
          Paint()
            ..color = _outlineColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      } else {
        // Closed — draw a curved line
        final path = Path()
          ..moveTo(eyeX - 14, eyeY)
          ..quadraticBezierTo(eyeX, eyeY + 3, eyeX + 14, eyeY);
        canvas.drawPath(
          path,
          Paint()
            ..color = _outlineColor
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  // ── Eyebrows ──────────────────────────────────────
  void _drawEyebrows(Canvas canvas) {
    final browPaint = Paint()
      ..color = _greyFurDark
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 32, -57);
      canvas.rotate(expression.browAngle * side);
      final path = Path()
        ..moveTo(-12 * side, 0)
        ..quadraticBezierTo(0, -6, 12 * side, 2);
      canvas.drawPath(path, browPaint);
      canvas.restore();
    }
  }

  // ── Nose (small pink triangle) ────────────────────
  void _drawNose(Canvas canvas) {
    // Small inverted triangle — pink
    final nosePath = Path()
      ..moveTo(0, -16)
      ..lineTo(-5, -10)
      ..quadraticBezierTo(0, -8, 5, -10)
      ..close();
    canvas.drawPath(nosePath, Paint()..color = _noseColor);

    // Nose highlight
    canvas.drawCircle(
      const Offset(-1, -14),
      1.5,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
  }

  // ── Mouth ─────────────────────────────────────────
  void _drawMouth(Canvas canvas) {
    final mouthPaint = Paint()
      ..color = _outlineColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const mouthY = -4.0;
    final smileAmount = expression.mouthSmile * 12;
    final openAmount = expression.mouthOpenness * 20;

    if (openAmount > 2) {
      // Open mouth
      final mouthRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, mouthY + openAmount / 2),
          width: 24 + openAmount * 0.5,
          height: openAmount.clamp(4, 30),
        ),
        Radius.circular(openAmount.clamp(2, 15)),
      );
      canvas.drawRRect(mouthRect, Paint()..color = _mouthInterior);
      canvas.drawRRect(mouthRect, mouthPaint);
    } else {
      // Cat-style W mouth
      final path = Path()
        ..moveTo(-14, mouthY)
        ..quadraticBezierTo(-7, mouthY + smileAmount, 0, mouthY - 2)
        ..quadraticBezierTo(7, mouthY + smileAmount, 14, mouthY);
      canvas.drawPath(path, mouthPaint);
    }
  }

  // ── Tongue ────────────────────────────────────────
  void _drawTongue(Canvas canvas) {
    final tongueLen = expression.tongueOut * 16;
    final wobble = math.sin(breathPhase * 4 * math.pi) * 2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-6 + wobble, -2, 12, tongueLen),
        const Radius.circular(6),
      ),
      Paint()..color = _tongueColor.withValues(alpha: 0.85),
    );
    canvas.drawLine(
      Offset(0 + wobble, 0),
      Offset(0 + wobble, -2 + tongueLen - 3),
      Paint()
        ..color = const Color(0xFFE57373).withValues(alpha: 0.3)
        ..strokeWidth = 1,
    );
  }

  // ── Whiskers ──────────────────────────────────────
  void _drawWhiskers(Canvas canvas) {
    final whiskerPaint = Paint()
      ..color = _whiskerColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (final side in [-1.0, 1.0]) {
      for (int i = 0; i < 3; i++) {
        final angle = (i - 1) * 0.15;
        final startX = side * 27;
        final startY = -12.0 + i * 5;
        final endX = side * 68;
        final endY = startY + angle * 30;
        canvas.drawLine(
            Offset(startX, startY), Offset(endX, endY), whiskerPaint);
      }
    }
  }

  // ── Blush ─────────────────────────────────────────
  void _drawBlush(Canvas canvas) {
    if (expression.blush <= 0) return;
    final blushPaint = Paint()
      ..color = const Color(0xFFF48FB1).withValues(alpha: expression.blush * 0.35);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-40, -18), width: 24, height: 14),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(40, -18), width: 24, height: 14),
      blushPaint,
    );
  }

  // ── Zzz ───────────────────────────────────────────
  void _drawZzz(Canvas canvas) {
    final zOffset = math.sin(tailPhase * 0.5) * 5;
    for (int i = 0; i < 3; i++) {
      final x = 60.0 + i * 18;
      final y = -85.0 - i * 22 + zOffset * (i + 1) * 0.3;
      final size = 8.0 + i * 4;
      TextPainter(
        text: TextSpan(
          text: 'Z',
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF90A4AE).withValues(alpha: 0.7 - i * 0.15),
          ),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(canvas, Offset(x, y));
    }
  }

  // ══════════════════════════════════════════════════
  //  Outfit Rendering (preserved from V1)
  // ══════════════════════════════════════════════════

  void _drawHat(Canvas canvas) {
    switch (hatId) {
      case 'cat_hat_bow':
        final bowPaint = Paint()..color = const Color(0xFFE91E63);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(-12, -108), width: 20, height: 14),
          bowPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(12, -108), width: 20, height: 14),
          bowPaint,
        );
        canvas.drawCircle(
          const Offset(0, -108), 5, Paint()..color = const Color(0xFFC2185B));
        final ribbonPaint = Paint()
          ..color = const Color(0xFFE91E63)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(0, -103), const Offset(-8, -90), ribbonPaint);
        canvas.drawLine(const Offset(0, -103), const Offset(8, -90), ribbonPaint);
        break;
      case 'cat_hat_tiara':
        final tiaraPath = Path()
          ..moveTo(-30, -103)
          ..lineTo(-20, -120)
          ..lineTo(-10, -108)
          ..lineTo(0, -126)
          ..lineTo(10, -108)
          ..lineTo(20, -120)
          ..lineTo(30, -103);
        canvas.drawPath(tiaraPath, Paint()..color = const Color(0xFFFFD600));
        canvas.drawCircle(const Offset(0, -118), 3, Paint()..color = const Color(0xFFE91E63));
        canvas.drawCircle(const Offset(-15, -113), 2, Paint()..color = const Color(0xFF2196F3));
        canvas.drawCircle(const Offset(15, -113), 2, Paint()..color = const Color(0xFF2196F3));
        break;
      case 'cat_hat_beret':
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -108), width: 70, height: 20),
          Paint()..color = const Color(0xFFD32F2F),
        );
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -113), width: 60, height: 30),
          math.pi, math.pi, true,
          Paint()..color = const Color(0xFFE53935),
        );
        canvas.drawCircle(const Offset(0, -123), 4, Paint()..color = const Color(0xFFB71C1C));
        break;
      case 'cat_hat_witch':
        final witchPath = Path()
          ..moveTo(-30, -103)
          ..lineTo(0, -148)
          ..lineTo(30, -103)
          ..close();
        canvas.drawPath(witchPath, Paint()..color = const Color(0xFF4A148C));
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -103), width: 80, height: 15),
          Paint()..color = const Color(0xFF6A1B9A),
        );
        canvas.drawRect(
          Rect.fromCenter(center: const Offset(0, -113), width: 12, height: 8),
          Paint()..color = const Color(0xFFFFD600),
        );
        break;
      case 'cat_hat_flower':
        final flowerColors = [
          const Color(0xFFE91E63),
          const Color(0xFFFF9800),
          const Color(0xFF9C27B0),
          const Color(0xFFFF5722),
          const Color(0xFFF44336),
        ];
        for (int i = 0; i < 5; i++) {
          final angle = -math.pi * 0.8 + i * math.pi * 0.4;
          final cx = math.cos(angle) * 38;
          final cy = -108 + math.sin(angle) * 8;
          canvas.drawCircle(Offset(cx, cy), 7, Paint()..color = flowerColors[i]);
          canvas.drawCircle(Offset(cx, cy), 3, Paint()..color = const Color(0xFFFFEB3B));
        }
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -103), width: 84, height: 20),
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
          canvas.drawCircle(Offset(side * 32, -36), 14, framePaint);
        }
        canvas.drawLine(const Offset(-18, -36), const Offset(18, -36), framePaint);
        break;
      case 'cat_glass_cat_eye':
        framePaint.color = const Color(0xFFE91E63);
        for (final side in [-1.0, 1.0]) {
          final cx = side * 32;
          final path = Path()
            ..moveTo(cx - 14, -33)
            ..quadraticBezierTo(cx, -46, cx + 14 * side, -39)
            ..quadraticBezierTo(cx, -29, cx - 14, -33)
            ..close();
          canvas.drawPath(path, framePaint);
        }
        canvas.drawLine(const Offset(-18, -36), const Offset(18, -36), framePaint);
        break;
      case 'cat_glass_star':
        framePaint.color = const Color(0xFFFFD600);
        framePaint.strokeWidth = 2;
        _drawStarShape(canvas, const Offset(-32, -36), 14, framePaint);
        _drawStarShape(canvas, const Offset(32, -36), 14, framePaint);
        canvas.drawLine(const Offset(-18, -36), const Offset(18, -36), framePaint);
        break;
      case 'cat_glass_heart':
        framePaint.color = const Color(0xFFE91E63);
        for (final side in [-1.0, 1.0]) {
          final cx = side * 32;
          canvas.drawCircle(Offset(cx - 5, -39), 8, framePaint);
          canvas.drawCircle(Offset(cx + 5, -39), 8, framePaint);
        }
        canvas.drawLine(const Offset(-18, -36), const Offset(18, -36), framePaint);
        break;
      case 'cat_glass_monocle':
        framePaint.color = const Color(0xFFFFD600);
        framePaint.strokeWidth = 3;
        canvas.drawCircle(const Offset(32, -36), 14, framePaint);
        canvas.drawLine(
          const Offset(32, -22), const Offset(27, 12),
          Paint()..color = const Color(0xFFFFD600)..strokeWidth = 1.5..style = PaintingStyle.stroke,
        );
        break;
    }
  }

  void _drawCostume(Canvas canvas) {
    switch (costumeId) {
      case 'cat_cost_princess':
        final dressPath = Path()
          ..moveTo(-53, 32)
          ..quadraticBezierTo(-58, 72, -33, 90)
          ..lineTo(33, 90)
          ..quadraticBezierTo(58, 72, 53, 32)
          ..close();
        canvas.drawPath(dressPath, Paint()..color = const Color(0xFFE91E63).withValues(alpha: 0.3));
        canvas.drawCircle(const Offset(-18, 56), 2, Paint()..color = const Color(0xFFFFD600));
        canvas.drawCircle(const Offset(13, 66), 2, Paint()..color = const Color(0xFFFFD600));
        canvas.drawCircle(const Offset(0, 51), 1.5, Paint()..color = const Color(0xFFFFD600));
        break;
      case 'cat_cost_wizard':
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -8), width: 138, height: 38),
          0, math.pi, true,
          Paint()..color = const Color(0xFF283593).withValues(alpha: 0.4),
        );
        canvas.drawCircle(const Offset(-23, 46), 3, Paint()..color = const Color(0xFFFFD600).withValues(alpha: 0.6));
        canvas.drawCircle(const Offset(18, 56), 2, Paint()..color = const Color(0xFFFFD600).withValues(alpha: 0.6));
        break;
      case 'cat_cost_sailor':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, -3), width: 108, height: 18),
            const Radius.circular(9),
          ),
          Paint()..color = const Color(0xFF1565C0).withValues(alpha: 0.4),
        );
        canvas.drawCircle(const Offset(0, 41), 8, Paint()..color = const Color(0xFF1565C0).withValues(alpha: 0.3));
        canvas.drawLine(
          const Offset(0, 35), const Offset(0, 47),
          Paint()..color = Colors.white.withValues(alpha: 0.5)..strokeWidth = 2,
        );
        break;
      case 'cat_cost_detective':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, -6), width: 118, height: 14),
            const Radius.circular(7),
          ),
          Paint()..color = const Color(0xFF795548).withValues(alpha: 0.5),
        );
        canvas.drawCircle(const Offset(55, 22), 10, Paint()..color = const Color(0xFF90CAF9).withValues(alpha: 0.3));
        canvas.drawCircle(
          const Offset(55, 22), 10,
          Paint()..color = const Color(0xFF795548)..style = PaintingStyle.stroke..strokeWidth = 2,
        );
        canvas.drawLine(
          const Offset(62, 30), const Offset(70, 40),
          Paint()..color = const Color(0xFF795548)..strokeWidth = 3..strokeCap = StrokeCap.round,
        );
        break;
      case 'cat_cost_fairy':
        for (final side in [-1.0, 1.0]) {
          final wingPath = Path()
            ..moveTo(side * 48, 12)
            ..quadraticBezierTo(side * 83, -18, side * 68, -48)
            ..quadraticBezierTo(side * 53, -28, side * 48, 12)
            ..close();
          canvas.drawPath(wingPath, Paint()..color = const Color(0xFFCE93D8).withValues(alpha: 0.3));
          final lowerPath = Path()
            ..moveTo(side * 48, 22)
            ..quadraticBezierTo(side * 78, 42, side * 63, 62)
            ..quadraticBezierTo(side * 53, 47, side * 48, 22)
            ..close();
          canvas.drawPath(lowerPath, Paint()..color = const Color(0xFFE1BEE7).withValues(alpha: 0.25));
        }
        canvas.drawCircle(const Offset(-58, -8), 2, Paint()..color = const Color(0xFFFFD600).withValues(alpha: 0.6));
        canvas.drawCircle(const Offset(63, 2), 1.5, Paint()..color = const Color(0xFFFFD600).withValues(alpha: 0.5));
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
  bool shouldRepaint(CatPainterV2 oldDelegate) =>
      expression != oldDelegate.expression ||
      breathPhase != oldDelegate.breathPhase ||
      blinkPhase != oldDelegate.blinkPhase ||
      tailPhase != oldDelegate.tailPhase ||
      mood != oldDelegate.mood ||
      spinAngle != oldDelegate.spinAngle ||
      isSleeping != oldDelegate.isSleeping ||
      shiverPhase != oldDelegate.shiverPhase ||
      hatId != oldDelegate.hatId ||
      glassesId != oldDelegate.glassesId ||
      costumeId != oldDelegate.costumeId;
}
