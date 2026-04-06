// Mimik Kedi emotion system — defines all emotion states and expression data.

import 'dart:ui' show lerpDouble;

/// All possible cat emotions
enum CatEmotion {
  idle,
  happy,
  surprised,
  laughing,
  annoyed,
  sad,
  crying,
  confused,
  dizzy,
  shocked,
  bored,
  sleeping,
  hungryHappy;

  /// Get the expression data parameters for this emotion
  ExpressionData get expression {
    switch (this) {
      case CatEmotion.idle:
        return const ExpressionData(
          eyeOpenness: 1.0,
          pupilSize: 1.0,
          browAngle: 0.0,
          mouthOpenness: 0.0,
          mouthSmile: 0.3,
          earAngle: 0.0,
          tailSpeed: 1.0,
          bodyBounce: 0.0,
          headTilt: 0.0,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case CatEmotion.happy:
        return const ExpressionData(
          eyeOpenness: 0.8,
          pupilSize: 1.1,
          browAngle: -0.1,
          mouthOpenness: 0.2,
          mouthSmile: 0.8,
          earAngle: -0.1,
          tailSpeed: 2.5,
          bodyBounce: 0.1,
          headTilt: 0.05,
          blush: 0.4,
          tongueOut: 0.0,
        );
      case CatEmotion.surprised:
        return const ExpressionData(
          eyeOpenness: 1.5,
          pupilSize: 1.4,
          browAngle: -0.4,
          mouthOpenness: 0.7,
          mouthSmile: 0.0,
          earAngle: -0.3,
          tailSpeed: 3.0,
          bodyBounce: 0.3,
          headTilt: 0.0,
          blush: 0.2,
          tongueOut: 0.0,
        );
      case CatEmotion.laughing:
        return const ExpressionData(
          eyeOpenness: 0.1,
          pupilSize: 0.8,
          browAngle: -0.2,
          mouthOpenness: 0.9,
          mouthSmile: 1.0,
          earAngle: -0.15,
          tailSpeed: 4.0,
          bodyBounce: 0.2,
          headTilt: 0.1,
          blush: 0.6,
          tongueOut: 0.3,
        );
      case CatEmotion.annoyed:
        return const ExpressionData(
          eyeOpenness: 0.6,
          pupilSize: 0.7,
          browAngle: 0.5,
          mouthOpenness: 0.0,
          mouthSmile: -0.5,
          earAngle: 0.5,
          tailSpeed: 0.5,
          bodyBounce: 0.0,
          headTilt: -0.15,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case CatEmotion.sad:
        return const ExpressionData(
          eyeOpenness: 0.7,
          pupilSize: 1.2,
          browAngle: 0.4,
          mouthOpenness: 0.1,
          mouthSmile: -0.7,
          earAngle: 0.4,
          tailSpeed: 0.3,
          bodyBounce: 0.0,
          headTilt: 0.2,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case CatEmotion.crying:
        return const ExpressionData(
          eyeOpenness: 0.5,
          pupilSize: 1.1,
          browAngle: 0.5,
          mouthOpenness: 0.6,
          mouthSmile: -0.9,
          earAngle: 0.5,
          tailSpeed: 0.2,
          bodyBounce: 0.05,
          headTilt: 0.15,
          blush: 0.1,
          tongueOut: 0.0,
        );
      case CatEmotion.confused:
        return const ExpressionData(
          eyeOpenness: 1.2,
          pupilSize: 0.9,
          browAngle: 0.3,
          mouthOpenness: 0.2,
          mouthSmile: -0.2,
          earAngle: 0.2,
          tailSpeed: 0.6,
          bodyBounce: 0.0,
          headTilt: -0.25,
          blush: 0.1,
          tongueOut: 0.0,
        );
      case CatEmotion.dizzy:
        return const ExpressionData(
          eyeOpenness: 0.8,
          pupilSize: 1.2,
          browAngle: 0.1,
          mouthOpenness: 0.3,
          mouthSmile: -0.2,
          earAngle: 0.3,
          tailSpeed: 0.3,
          bodyBounce: 0.0,
          headTilt: 0.3,
          blush: 0.3,
          tongueOut: 0.5,
        );
      case CatEmotion.shocked:
        return const ExpressionData(
          eyeOpenness: 1.8,
          pupilSize: 0.5,
          browAngle: -0.6,
          mouthOpenness: 1.0,
          mouthSmile: -0.3,
          earAngle: -0.5,
          tailSpeed: 5.0,
          bodyBounce: 0.15,
          headTilt: 0.0,
          blush: 0.1,
          tongueOut: 0.0,
        );
      case CatEmotion.bored:
        return const ExpressionData(
          eyeOpenness: 0.4,
          pupilSize: 0.9,
          browAngle: 0.1,
          mouthOpenness: 0.0,
          mouthSmile: -0.1,
          earAngle: 0.2,
          tailSpeed: 0.3,
          bodyBounce: 0.0,
          headTilt: 0.1,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case CatEmotion.sleeping:
        return const ExpressionData(
          eyeOpenness: 0.0,
          pupilSize: 0.0,
          browAngle: 0.0,
          mouthOpenness: 0.05,
          mouthSmile: 0.2,
          earAngle: 0.4,
          tailSpeed: 0.1,
          bodyBounce: 0.0,
          headTilt: 0.25,
          blush: 0.1,
          tongueOut: 0.0,
        );
      case CatEmotion.hungryHappy:
        return const ExpressionData(
          eyeOpenness: 0.7,
          pupilSize: 1.3,
          browAngle: -0.15,
          mouthOpenness: 0.5,
          mouthSmile: 0.8,
          earAngle: -0.2,
          tailSpeed: 3.5,
          bodyBounce: 0.15,
          headTilt: 0.05,
          blush: 0.4,
          tongueOut: 0.6,
        );
    }
  }

  /// Mood change caused by triggering this emotion
  double get moodDelta {
    switch (this) {
      case CatEmotion.happy:
        return 0.06;
      case CatEmotion.surprised:
        return 0.05;
      case CatEmotion.laughing:
        return 0.08;
      case CatEmotion.annoyed:
        return -0.05;
      case CatEmotion.sad:
        return -0.04;
      case CatEmotion.crying:
        return -0.06;
      case CatEmotion.confused:
        return -0.02;
      case CatEmotion.dizzy:
        return -0.03;
      case CatEmotion.shocked:
        return -0.08;
      case CatEmotion.bored:
        return -0.01;
      case CatEmotion.sleeping:
        return 0.02; // resting recovers mood slightly
      case CatEmotion.hungryHappy:
        return 0.06;
      case CatEmotion.idle:
        return 0.0;
    }
  }

  /// Auto-reset duration (null = stays until changed)
  Duration? get autoResetDuration {
    switch (this) {
      case CatEmotion.happy:
        return const Duration(milliseconds: 1800);
      case CatEmotion.surprised:
        return const Duration(milliseconds: 1200);
      case CatEmotion.laughing:
        return const Duration(milliseconds: 2000);
      case CatEmotion.hungryHappy:
        return const Duration(milliseconds: 2200);
      case CatEmotion.annoyed:
        return const Duration(milliseconds: 1800);
      case CatEmotion.sad:
        return const Duration(milliseconds: 2000);
      case CatEmotion.crying:
        return const Duration(milliseconds: 2500);
      case CatEmotion.confused:
        return const Duration(milliseconds: 1500);
      case CatEmotion.dizzy:
        return const Duration(milliseconds: 2500);
      case CatEmotion.shocked:
        return const Duration(milliseconds: 1500);
      default:
        return null;
    }
  }
}

/// Parameterized facial expression data used by the painter.
/// All values are normalized — 0.0 is neutral, negative/positive have meaning per field.
class ExpressionData {
  /// 0 = fully closed, 1 = normal, >1 = wide open
  final double eyeOpenness;

  /// Pupil size multiplier (1.0 = normal)
  final double pupilSize;

  /// Brow angle in radians. Negative = raised, positive = furrowed
  final double browAngle;

  /// 0 = closed, 1 = fully open
  final double mouthOpenness;

  /// -1 = frown, 0 = neutral, 1 = big smile
  final double mouthSmile;

  /// Ear rotation. Negative = perked up/forward, positive = flattened back
  final double earAngle;

  /// Tail animation speed multiplier
  final double tailSpeed;

  /// Body bounce amplitude
  final double bodyBounce;

  /// Head tilt in radians
  final double headTilt;

  /// Blush intensity 0-1
  final double blush;

  /// Tongue out amount 0-1
  final double tongueOut;

  /// Shiver/twitch intensity 0-1 (used in bathroom)
  final double shiverAmount;

  const ExpressionData({
    required this.eyeOpenness,
    required this.pupilSize,
    required this.browAngle,
    required this.mouthOpenness,
    required this.mouthSmile,
    required this.earAngle,
    required this.tailSpeed,
    required this.bodyBounce,
    required this.headTilt,
    required this.blush,
    this.tongueOut = 0.0,
    this.shiverAmount = 0.0,
  });

  /// Linearly interpolate between two expressions for smooth transitions
  static ExpressionData lerp(ExpressionData a, ExpressionData b, double t) {
    return ExpressionData(
      eyeOpenness: lerpDouble(a.eyeOpenness, b.eyeOpenness, t)!,
      pupilSize: lerpDouble(a.pupilSize, b.pupilSize, t)!,
      browAngle: lerpDouble(a.browAngle, b.browAngle, t)!,
      mouthOpenness: lerpDouble(a.mouthOpenness, b.mouthOpenness, t)!,
      mouthSmile: lerpDouble(a.mouthSmile, b.mouthSmile, t)!,
      earAngle: lerpDouble(a.earAngle, b.earAngle, t)!,
      tailSpeed: lerpDouble(a.tailSpeed, b.tailSpeed, t)!,
      bodyBounce: lerpDouble(a.bodyBounce, b.bodyBounce, t)!,
      headTilt: lerpDouble(a.headTilt, b.headTilt, t)!,
      blush: lerpDouble(a.blush, b.blush, t)!,
      tongueOut: lerpDouble(a.tongueOut, b.tongueOut, t)!,
      shiverAmount: lerpDouble(a.shiverAmount, b.shiverAmount, t)!,
    );
  }
}
