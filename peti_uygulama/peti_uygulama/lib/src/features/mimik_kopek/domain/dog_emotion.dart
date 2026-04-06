// Mimik Köpek emotion system — defines all emotions and expression data.

import 'dart:ui';

/// All possible emotional states for the dog
enum DogEmotion {
  idle,
  happy,
  laughing,
  angry,
  sad,
  shocked,
  sleepy,
  crying,
  confused,
  dizzy;

  /// Get expression parameters for this emotion
  DogExpressionData get expression {
    switch (this) {
      case DogEmotion.idle:
        return const DogExpressionData(
          eyeOpenness: 1.0,
          pupilSize: 1.0,
          browAngle: 0.0,
          mouthOpen: 0.0,
          mouthSmile: 0.15,
          earAngle: 0.0,
          tailSpeed: 1.0,
          bodyBounce: 0.02,
          headTilt: 0.0,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case DogEmotion.happy:
        return const DogExpressionData(
          eyeOpenness: 0.8,
          pupilSize: 1.2,
          browAngle: -0.2,
          mouthOpen: 0.3,
          mouthSmile: 0.9,
          earAngle: -0.15,
          tailSpeed: 3.0,
          bodyBounce: 0.08,
          headTilt: 0.1,
          blush: 0.3,
          tongueOut: 0.6,
        );
      case DogEmotion.laughing:
        return const DogExpressionData(
          eyeOpenness: 0.4,
          pupilSize: 1.0,
          browAngle: -0.3,
          mouthOpen: 0.8,
          mouthSmile: 1.0,
          earAngle: -0.1,
          tailSpeed: 4.0,
          bodyBounce: 0.15,
          headTilt: 0.15,
          blush: 0.5,
          tongueOut: 0.9,
        );
      case DogEmotion.angry:
        return const DogExpressionData(
          eyeOpenness: 0.7,
          pupilSize: 0.6,
          browAngle: 0.5,
          mouthOpen: 0.3,
          mouthSmile: -0.8,
          earAngle: 0.5,
          tailSpeed: 0.3,
          bodyBounce: 0.0,
          headTilt: -0.1,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case DogEmotion.sad:
        return const DogExpressionData(
          eyeOpenness: 0.6,
          pupilSize: 1.3,
          browAngle: 0.3,
          mouthOpen: 0.1,
          mouthSmile: -0.6,
          earAngle: 0.4,
          tailSpeed: 0.2,
          bodyBounce: 0.0,
          headTilt: 0.2,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case DogEmotion.shocked:
        return const DogExpressionData(
          eyeOpenness: 1.5,
          pupilSize: 0.5,
          browAngle: -0.4,
          mouthOpen: 0.9,
          mouthSmile: 0.0,
          earAngle: -0.3,
          tailSpeed: 0.1,
          bodyBounce: 0.12,
          headTilt: 0.0,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case DogEmotion.sleepy:
        return const DogExpressionData(
          eyeOpenness: 0.15,
          pupilSize: 0.8,
          browAngle: 0.1,
          mouthOpen: 0.2,
          mouthSmile: 0.1,
          earAngle: 0.3,
          tailSpeed: 0.1,
          bodyBounce: 0.01,
          headTilt: 0.25,
          blush: 0.1,
          tongueOut: 0.0,
        );
      case DogEmotion.crying:
        return const DogExpressionData(
          eyeOpenness: 0.3,
          pupilSize: 1.4,
          browAngle: 0.4,
          mouthOpen: 0.5,
          mouthSmile: -0.9,
          earAngle: 0.5,
          tailSpeed: 0.0,
          bodyBounce: 0.05,
          headTilt: 0.15,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case DogEmotion.confused:
        return const DogExpressionData(
          eyeOpenness: 1.2,
          pupilSize: 0.9,
          browAngle: 0.2,
          mouthOpen: 0.15,
          mouthSmile: 0.0,
          earAngle: 0.2,
          tailSpeed: 0.5,
          bodyBounce: 0.03,
          headTilt: -0.3,
          blush: 0.0,
          tongueOut: 0.0,
        );
      case DogEmotion.dizzy:
        return const DogExpressionData(
          eyeOpenness: 0.9,
          pupilSize: 0.4,
          browAngle: 0.0,
          mouthOpen: 0.4,
          mouthSmile: 0.0,
          earAngle: 0.1,
          tailSpeed: 0.2,
          bodyBounce: 0.1,
          headTilt: 0.0,
          blush: 0.0,
          tongueOut: 0.3,
        );
    }
  }

  /// Duration before auto-reset to idle (null = no auto-reset)
  Duration? get autoResetDuration {
    switch (this) {
      case DogEmotion.idle:
      case DogEmotion.sleepy:
        return null;
      case DogEmotion.happy:
        return const Duration(milliseconds: 2000);
      case DogEmotion.laughing:
        return const Duration(milliseconds: 2500);
      case DogEmotion.angry:
        return const Duration(milliseconds: 2000);
      case DogEmotion.sad:
        return const Duration(milliseconds: 3000);
      case DogEmotion.shocked:
        return const Duration(milliseconds: 1500);
      case DogEmotion.crying:
        return const Duration(milliseconds: 3500);
      case DogEmotion.confused:
        return const Duration(milliseconds: 2000);
      case DogEmotion.dizzy:
        return const Duration(milliseconds: 3000);
    }
  }
}

/// Normalized parameters defining a dog's facial/body expression
class DogExpressionData {
  final double eyeOpenness;   // 0=closed, 1=normal, >1=wide
  final double pupilSize;     // multiplier (1.0=normal)
  final double browAngle;     // negative=raised, positive=furrowed
  final double mouthOpen;     // 0=closed, 1=fully open
  final double mouthSmile;    // -1=frown, 0=neutral, 1=big smile
  final double earAngle;      // negative=perked, positive=droopy
  final double tailSpeed;     // wag speed multiplier
  final double bodyBounce;    // bounce amplitude
  final double headTilt;      // radians
  final double blush;         // 0-1
  final double tongueOut;     // 0=hidden, 1=fully out

  const DogExpressionData({
    required this.eyeOpenness,
    required this.pupilSize,
    required this.browAngle,
    required this.mouthOpen,
    required this.mouthSmile,
    required this.earAngle,
    required this.tailSpeed,
    required this.bodyBounce,
    required this.headTilt,
    required this.blush,
    required this.tongueOut,
  });

  static DogExpressionData lerp(
      DogExpressionData a, DogExpressionData b, double t) {
    return DogExpressionData(
      eyeOpenness: lerpDouble(a.eyeOpenness, b.eyeOpenness, t)!,
      pupilSize: lerpDouble(a.pupilSize, b.pupilSize, t)!,
      browAngle: lerpDouble(a.browAngle, b.browAngle, t)!,
      mouthOpen: lerpDouble(a.mouthOpen, b.mouthOpen, t)!,
      mouthSmile: lerpDouble(a.mouthSmile, b.mouthSmile, t)!,
      earAngle: lerpDouble(a.earAngle, b.earAngle, t)!,
      tailSpeed: lerpDouble(a.tailSpeed, b.tailSpeed, t)!,
      bodyBounce: lerpDouble(a.bodyBounce, b.bodyBounce, t)!,
      headTilt: lerpDouble(a.headTilt, b.headTilt, t)!,
      blush: lerpDouble(a.blush, b.blush, t)!,
      tongueOut: lerpDouble(a.tongueOut, b.tongueOut, t)!,
    );
  }
}
