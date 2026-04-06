import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../domain/pet.dart';
import '../domain/pet_enums.dart';
import '../domain/pet_interaction.dart';
import '../data/pet_repository.dart';
import '../data/wallet_repository.dart';
import '../data/daily_task_repository.dart';
import '../../auth/data/auth_repository.dart';
import 'widgets/pet_3d_viewer.dart';

/// Particle class for visual effects
class _Particle {
  final String emoji;
  final double angle;
  final int seed;
  
  _Particle({
    required this.emoji,
    required this.angle,
    required this.seed,
  });
  
  double get cos => math.cos(angle);
  double get sin => math.sin(angle);
}

/// Main interactive pet game screen - Talking Tom style
class InteractivePetScreen extends ConsumerStatefulWidget {
  final String petId;

  const InteractivePetScreen({
    super.key,
    required this.petId,
  });

  @override
  ConsumerState<InteractivePetScreen> createState() => _InteractivePetScreenState();
}

class _InteractivePetScreenState extends ConsumerState<InteractivePetScreen>
    with TickerProviderStateMixin {
  late AnimationController _jumpController;
  late AnimationController _rotateController;
  late AnimationController _scaleController;
  late AnimationController _glowController;
  
  PetAnimationType _currentAnimation = PetAnimationType.idle;
  bool _isAnimating = false;
  bool _use3DModel = false; // Toggle between 2D and 3D
  
  // Particle effects
  final List<_Particle> _particles = [];

  @override
  void initState() {
    super.initState();
    
    // Jump animation
    _jumpController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    
    // Rotation animation
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    
    // Scale (squash & stretch) animation
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    
    // Glow pulse animation
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _jumpController.dispose();
    _rotateController.dispose();
    _scaleController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  Future<void> _handleInteraction(InteractionType interaction, Pet pet) async {
    if (_isAnimating) return;

    setState(() {
      _isAnimating = true;
      _currentAnimation = PetAnimationType.fromInteraction(interaction);
    });

    // Play different animations based on interaction
    _playAnimationForInteraction(interaction);
    
    // Add particles
    _spawnParticles(interaction);

    // Update pet stats and mood
    final user = ref.read(authStateChangesProvider).value;
    if (user != null) {
      final repository = ref.read(petRepositoryProvider);
      final updatedPet = pet.processInteraction(interaction);
      await repository.updatePet(user.uid, updatedPet);

      // Update daily tasks
      final taskRepo = ref.read(dailyTaskRepositoryProvider);
      try {
        switch (interaction) {
          case InteractionType.feed:
            await taskRepo.incrementTaskProgress(user.uid, 'feedPet_*');
            break;
          case InteractionType.stroke:
            await taskRepo.incrementTaskProgress(user.uid, 'petPet_*');
            break;
          case InteractionType.talk:
            await taskRepo.incrementTaskProgress(user.uid, 'talkToPet_*');
            break;
          default:
            break;
        }
      } catch (e) {
        // Task might not exist yet
      }
    }

    // Reset animation after delay
    await Future.delayed(const Duration(seconds: 2));
    setState(() {
      _isAnimating = false;
      _currentAnimation = PetAnimationType.idle;
    });
  }

  void _playAnimationForInteraction(InteractionType interaction) {
    switch (interaction) {
      case InteractionType.tapHead:
      case InteractionType.tapBody:
        // Big jump with rotation
        _jumpController.forward(from: 0);
        _rotateController.forward(from: 0).then((_) => _rotateController.reverse());
        _scaleController.forward(from: 0).then((_) => _scaleController.reverse());
        break;
      
      case InteractionType.stroke:
        // Gentle sway
        _rotateController.forward(from: 0).then((_) => _rotateController.reverse());
        break;
      
      case InteractionType.feed:
        // Excited jump
        _jumpController.forward(from: 0);
        _scaleController.forward(from: 0).then((_) => _scaleController.reverse());
        break;
      
      case InteractionType.tapPaw:
      case InteractionType.tapTail:
        // Quick shake
        _scaleController.forward(from: 0).then((_) => _scaleController.reverse());
        break;
      
      default:
        _jumpController.forward(from: 0);
    }
  }

  void _spawnParticles(InteractionType interaction) {
    final random = DateTime.now().millisecondsSinceEpoch;
    final particleCount = 8;
    
    for (int i = 0; i < particleCount; i++) {
      final angle = (i / particleCount) * 2 * 3.14159;
      setState(() {
        _particles.add(_Particle(
          emoji: _getParticleEmoji(interaction),
          angle: angle,
          seed: random + i,
        ));
      });
    }
    
    // Remove particles after animation
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() {
          _particles.clear();
        });
      }
    });
  }

  String _getParticleEmoji(InteractionType interaction) {
    switch (interaction) {
      case InteractionType.stroke:
        return '❤️';
      case InteractionType.feed:
        return '🍖';
      case InteractionType.talk:
        return '💬';
      default:
        return '✨';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateChangesProvider).value;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Giriş yapınız')),
      );
    }

    final petAsyncValue = ref.watch(userPetsProvider);

    return petAsyncValue.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        body: Center(child: Text('Hata: $error')),
      ),
      data: (pets) {
        final pet = pets.firstWhere(
          (p) => p.id == widget.petId,
          orElse: () => pets.isNotEmpty ? pets.first : _createDummyPet(),
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(pet.name),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              // 3D/2D Toggle
              Row(
                children: [
                  Text(
                    _use3DModel ? '3D' : '2D',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  Switch(
                    value: _use3DModel,
                    onChanged: (value) {
                      setState(() {
                        _use3DModel = value;
                      });
                    },
                    activeColor: Colors.blue,
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ],
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _getMoodColor(pet.getMood()).withOpacity(0.3),
                  Colors.white,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Top bar with stats
                  _buildTopBar(pet),
                  
                  // Pet display area
                  Expanded(
                    child: _buildPetDisplay(pet),
                  ),
                  
                  // Bottom action bar
                  _buildBottomActions(pet),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(Pet pet) {
    final walletAsync = ref.watch(userWalletProvider);
    final coinBalance = walletAsync.maybeWhen(
      data: (wallet) => wallet.coinBalance,
      orElse: () => 0,
    );

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          // Back button
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          
          const Spacer(),
          
          // Coin balance
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amber.shade700, width: 2),
            ),
            child: Row(
              children: [
                const Text('🪙', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Text(
                  '$coinBalance',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade900,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(width: 12),
          
          // Tasks button
          IconButton(
            icon: const Icon(Icons.task_alt),
            onPressed: () {
              // TODO: Open daily tasks panel
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPetDisplay(Pet pet) {
    return GestureDetector(
      onTapDown: !_use3DModel ? (details) => _handleTapOnPet(details, pet) : null,
      child: Center(
        child: _use3DModel
            ? // 3D Model View
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Pet name and mood
                  Text(
                    pet.name,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pet.getMood().emoji + ' ' + pet.getMood().displayName,
                    style: const TextStyle(fontSize: 18),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // 3D Model
                  SizedBox(
                    height: 350,
                    child: Pet3DViewer(
                      modelUrl: Pet3DModels.getModelForPetType(pet.type.displayName),
                      autoRotate: false,
                      backgroundColor: _getMoodColor(pet.getMood()).withOpacity(0.1),
                      onTap: () {
                        _handleInteraction(InteractionType.tapBody, pet);
                        // Happiness boost for 3D interaction
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${pet.name} dans ediyor! ❤️ +5'),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Stats bars
                  _buildStatsDisplay(pet),
                ],
              )
            : // 2D Animated View
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Pet name and mood
                  Text(
                    pet.name,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pet.getMood().emoji + ' ' + pet.getMood().displayName,
                    style: const TextStyle(fontSize: 18),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Animated pet character
                  _buildAnimatedPet(pet),
                  
                  const SizedBox(height: 32),
                  
                  // Stats bars
                  _buildStatsDisplay(pet),
                ],
              ),
      ),
    );
  }

  Widget _buildAnimatedPet(Pet pet) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _jumpController,
        _rotateController,
        _scaleController,
        _glowController,
      ]),
      builder: (context, child) {
        // Jump animation (Y axis)
        final jump = Tween<double>(begin: 0, end: -80).evaluate(
          CurvedAnimation(
            parent: _jumpController,
            curve: Curves.easeOut,
          ),
        );

        // Rotation animation
        final rotation = Tween<double>(begin: 0, end: 0.3).evaluate(
          CurvedAnimation(
            parent: _rotateController,
            curve: Curves.elasticOut,
          ),
        );

        // Scale animation (squash & stretch)
        final scaleY = Tween<double>(begin: 1.0, end: 0.85).evaluate(
          CurvedAnimation(
            parent: _scaleController,
            curve: Curves.easeInOut,
          ),
        );
        final scaleX = Tween<double>(begin: 1.0, end: 1.15).evaluate(
          CurvedAnimation(
            parent: _scaleController,
            curve: Curves.easeInOut,
          ),
        );

        // Glow pulse
        final glowIntensity = Tween<double>(begin: 0.3, end: 0.6).evaluate(
          _glowController,
        );

        return Transform.translate(
          offset: Offset(0, jump),
          child: Transform.rotate(
            angle: rotation,
            child: Transform.scale(
              scaleX: scaleX,
              scaleY: scaleY,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Glow effect
                  Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _getMoodColor(pet.getMood())
                              .withOpacity(glowIntensity),
                          blurRadius: 40,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                  ),
                  
                  // Main pet container
                  Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      color: _getMoodColor(pet.getMood()).withOpacity(0.2),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          offset: Offset(0, jump / 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        pet.type == PetType.cat ? '🐱' : '🐶',
                        style: const TextStyle(fontSize: 120),
                      ),
                    ),
                  ),
                  
                  // Particles
                  ..._particles.map((particle) => _buildParticle(particle)),
                  
                  // Mood overlay
                  if (_currentAnimation != PetAnimationType.idle)
                    Positioned(
                      top: 30,
                      right: 30,
                      child: _getAnimationEmoji(_currentAnimation)
                          .animate()
                          .scale(duration: 500.ms, curve: Curves.elasticOut)
                          .fadeOut(delay: 1000.ms),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildParticle(_Particle particle) {
    final distance = 100.0;
    final x = distance * particle.cos;
    final y = distance * particle.sin;
    
    return Positioned(
      left: 125 + x,
      top: 125 + y,
      child: Text(
        particle.emoji,
        style: const TextStyle(fontSize: 24),
      )
          .animate()
          .moveY(begin: 0, end: -50, duration: 1500.ms)
          .fadeOut(delay: 800.ms)
          .scale(begin: Offset(0.5, 0.5), end: Offset(1.2, 1.2), duration: 500.ms),
    );
  }

  void _handleTapOnPet(TapDownDetails details, Pet pet) {
    final RenderBox box = context.findRenderObject() as RenderBox;
    final localPosition = box.globalToLocal(details.globalPosition);
    final size = box.size;

    // Simple zone detection (center of screen is pet)
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final dx = localPosition.dx - centerX;
    final dy = localPosition.dy - centerY;

    InteractionType interaction;
    
    if (dy < -50) {
      // Top of pet (head)
      interaction = InteractionType.tapHead;
    } else if (dy > 50) {
      // Bottom of pet (paws)
      interaction = InteractionType.tapPaw;
    } else if (dx.abs() > 80) {
      // Sides (tail)
      interaction = InteractionType.tapTail;
    } else {
      // Center (body)
      interaction = InteractionType.tapBody;
    }

    _handleInteraction(interaction, pet);
  }

  Widget _buildStatsDisplay(Pet pet) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          _buildStatBar('Açlık', pet.hunger, Colors.orange),
          const SizedBox(height: 8),
          _buildStatBar('Mutluluk', pet.happiness, Colors.pink),
          const SizedBox(height: 8),
          _buildStatBar('Enerji', pet.energy, Colors.blue),
        ],
      ),
    );
  }

  Widget _buildStatBar(String label, double value, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: LinearProgressIndicator(
            value: value / 100,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(width: 8),
        Text('${value.toInt()}%'),
      ],
    );
  }

  Widget _buildBottomActions(Pet pet) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildActionButton(
            icon: Icons.restaurant,
            label: 'Besle',
            color: Colors.orange,
            onPressed: () => _handleInteraction(InteractionType.feed, pet),
          ),
          _buildActionButton(
            icon: Icons.mic,
            label: 'Konuş',
            color: Colors.purple,
            onPressed: () => _handleInteraction(InteractionType.talk, pet),
          ),
          _buildActionButton(
            icon: Icons.checkroom,
            label: 'Giydir',
            color: Colors.blue,
            onPressed: () {
              // TODO: Navigate to cosmetics shop
            },
          ),
          _buildActionButton(
            icon: Icons.shopping_bag,
            label: 'Mağaza',
            color: Colors.green,
            onPressed: () {
              // TODO: Navigate to cosmetics shop
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FloatingActionButton(
          heroTag: label,
          onPressed: onPressed,
          backgroundColor: color,
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Color _getMoodColor(PetMood mood) {
    switch (mood) {
      case PetMood.happy:
      case PetMood.excited:
        return Colors.yellow;
      case PetMood.playful:
      case PetMood.loving:
        return Colors.pink;
      case PetMood.sleepy:
        return Colors.blue;
      case PetMood.hungry:
        return Colors.orange;
      case PetMood.grumpy:
        return Colors.grey;
      case PetMood.neutral:
        return Colors.green;
    }
  }

  Widget _getAnimationEmoji(PetAnimationType animation) {
    String emoji;
    switch (animation) {
      case PetAnimationType.happy:
        emoji = '😊';
        break;
      case PetAnimationType.jump:
        emoji = '⬆️';
        break;
      case PetAnimationType.heartEyes:
        emoji = '😍';
        break;
      case PetAnimationType.eat:
        emoji = '🍖';
        break;
      case PetAnimationType.meow:
        emoji = '🎤';
        break;
      case PetAnimationType.purr:
        emoji = '❤️';
        break;
      default:
        emoji = '✨';
    }
    return Text(emoji, style: const TextStyle(fontSize: 40));
  }

  Pet _createDummyPet() {
    return Pet(
      id: 'dummy',
      userId: 'dummy',
      name: 'Kedi',
      type: PetType.cat,
      feedingSchedules: [],
      playSchedules: [],
      createdAt: DateTime.now(),
      lastInteraction: DateTime.now(),
    );
  }
}
