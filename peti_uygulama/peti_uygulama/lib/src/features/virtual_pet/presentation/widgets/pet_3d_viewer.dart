import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

/// 3D Pet Viewer Widget using ModelViewer
/// Displays interactive 3D pet models with animation support
class Pet3DViewer extends StatefulWidget {
  final String modelUrl;
  final bool autoRotate;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  
  const Pet3DViewer({
    super.key,
    required this.modelUrl,
    this.autoRotate = false,
    this.onTap,
    this.backgroundColor,
  });

  @override
  State<Pet3DViewer> createState() => _Pet3DViewerState();
}

class _Pet3DViewerState extends State<Pet3DViewer> {
  bool _isPlaying = false;

  void _handleTap() {
    setState(() {
      _isPlaying = true;
    });
    
    widget.onTap?.call();
    
    // Stop animation after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isPlaying = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: ModelViewer(
        src: widget.modelUrl,
        alt: "3D Pet Model",
        autoRotate: widget.autoRotate,
        autoPlay: _isPlaying,
        cameraControls: true,
        backgroundColor: widget.backgroundColor ?? Colors.transparent,
        // AR support
        ar: true,
        arModes: const ['scene-viewer', 'webxr', 'quick-look'],
        // Loading
        loading: Loading.eager,
        // Shadow
        shadowIntensity: 0.8,
        shadowSoftness: 0.5,
        // Camera
        cameraOrbit: 'auto auto 105%',
        minCameraOrbit: 'auto auto 75%',
        maxCameraOrbit: 'auto auto 200%',
      ),
    );
  }
}

/// Predefined 3D model URLs for different pet types
class Pet3DModels {
  // Using Khronos Group's glTF Sample Models - CC0/CC-BY licenses
  
  /// Fox Model - Animated, Free CC0
  static const String animatedFox = 
    'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/Fox/glTF-Binary/Fox.glb';
  
  /// Dog model - local asset
  static const String dog = 'assets/models/golden_labrador_standing.glb';
  
  /// Cat (using Fox as placeholder)
  static const String cat = animatedFox;
  
  /// Get model URL based on pet type
  static String getModelForPetType(String petType) {
    switch (petType.toLowerCase()) {
      case 'dog':
      case 'köpek':
        return dog;
      case 'cat':
      case 'kedi':
        return cat;
      default:
        return dog;
    }
  }
}
