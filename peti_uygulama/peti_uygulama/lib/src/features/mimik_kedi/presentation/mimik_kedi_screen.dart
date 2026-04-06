import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/cat_emotion.dart';
import '../domain/cat_room.dart';
import 'cat_painter_v2.dart';
import 'room_background_painter.dart';
import 'mimik_kedi_controller.dart';
import 'kedi_wardrobe_sheet.dart';
import 'kedi_shop_sheet.dart';
import 'kedi_mini_game_screen.dart';
import 'kedi_feed_sheet.dart';
import '../../shared/domain/food_item.dart';

/// Full-screen Mimik Kedi experience with room navigation, needs, and economy.
class MimikKediScreen extends ConsumerStatefulWidget {
  const MimikKediScreen({super.key});

  @override
  ConsumerState<MimikKediScreen> createState() => _MimikKediScreenState();
}

class _MimikKediScreenState extends ConsumerState<MimikKediScreen>
    with TickerProviderStateMixin {
  // ── Animation Controllers ────────────────────────
  late AnimationController _breathController;
  late AnimationController _blinkController;
  late AnimationController _tailController;
  late AnimationController _expressionController;
  late AnimationController _spinController;
  late AnimationController _roomTransitionController;
  late AnimationController _shiverController;

  // ── Expression Interpolation ─────────────────────
  ExpressionData _currentExpression = CatEmotion.idle.expression;
  ExpressionData _targetExpression = CatEmotion.idle.expression;
  CatEmotion _lastRenderedEmotion = CatEmotion.idle;

  // ── Room Transition ──────────────────────────────
  CatRoom _previousRoom = CatRoom.livingRoom;

  // ── Drag-to-move ──────────────────────────────────────
  Offset _petOffset = Offset.zero;
  bool _isDragging = false;
  Offset? _lastDragOffset;

  // ── Fall & Dizzy ──────────────────────────────────────
  late AnimationController _fallController;
  late AnimationController _dizzyController;
  double _fallStartY = 0;
  double _fallEndY = 0;
  bool _isFalling = false;
  bool _showDizzy = false;

  // ── Eating Animation ──────────────────────────────────
  late AnimationController _eatController;
  bool _isEating = false;
  String _eatingFoodEmoji = '';

  @override
  void initState() {
    super.initState();

    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();

    _tailController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _expressionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _roomTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
      value: 1.0,
    );

    _shiverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat();

    _fallController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fallController.addListener(() {
      setState(() {
        final t = Curves.bounceOut.transform(_fallController.value);
        _petOffset = Offset(
          _petOffset.dx,
          _fallStartY + (_fallEndY - _fallStartY) * t,
        );
      });
    });
    _fallController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _isFalling = false;
        _showDizzy = true;
        _dizzyController.repeat();
        Future.delayed(const Duration(milliseconds: 2500), () {
          if (mounted) {
            setState(() => _showDizzy = false);
            _dizzyController.stop();
            _dizzyController.value = 0;
          }
        });
      }
    });

    _dizzyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _eatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _eatController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) setState(() => _isEating = false);
      }
    });

    // Initialize favorite food
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(mimikKediProvider.notifier).initFavoriteFood();
    });
  }

  @override
  void dispose() {
    _breathController.dispose();
    _blinkController.dispose();
    _tailController.dispose();
    _expressionController.dispose();
    _spinController.dispose();
    _roomTransitionController.dispose();
    _shiverController.dispose();
    _fallController.dispose();
    _dizzyController.dispose();
    _eatController.dispose();
    super.dispose();
  }

  void _onEmotionChanged(CatEmotion emotion) {
    if (emotion == _lastRenderedEmotion) return;

    _currentExpression = _targetExpression;
    _targetExpression = emotion.expression;
    _lastRenderedEmotion = emotion;

    _expressionController.forward(from: 0);

    if (emotion == CatEmotion.dizzy) {
      _spinController.repeat();
    } else {
      _spinController.stop();
      _spinController.value = 0;
    }
  }

  void _onRoomChanged(CatRoom room) {
    if (room == _previousRoom) return;
    _previousRoom = room;
    _roomTransitionController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final catState = ref.watch(mimikKediProvider);
    final controller = ref.read(mimikKediProvider.notifier);

    // Trigger expression animation when emotion changes
    _onEmotionChanged(catState.emotion);
    _onRoomChanged(catState.currentRoom);

    // Adjust breathing speed based on room
    final breathDuration =
        (3000 / catState.currentRoom.breathMultiplier).round();
    if (_breathController.duration?.inMilliseconds != breathDuration) {
      _breathController.duration = Duration(milliseconds: breathDuration);
    }

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient with cross-fade
          _buildBackground(catState),

          // Room background art
          _buildRoomArt(catState),

          // Cat character with touch zones
          _buildCatCharacter(catState, controller),

          // Dizzy effect (spinning question marks)
          if (_showDizzy) _buildDizzyEffect(),

          // Eating animation
          if (_isEating) _buildEatingAnimation(),

          // Needs bars (top)
          _buildNeedsBars(catState),

          // Coin and level display
          _buildWalletDisplay(catState),

          // Room navigation sidebar (right)
          _buildRoomNav(catState, controller),

          // Back button
          _buildBackButton(),
        ],
      ),
      // Bottom navigation bar
      bottomNavigationBar: _buildBottomNav(controller),
    );
  }

  Widget _buildBackground(MimikKediState catState) {
    return AnimatedBuilder(
      animation: _roomTransitionController,
      builder: (context, _) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: catState.currentRoom.backgroundColors,
            ),
          ),
        );
      },
    );
  }

  Widget _buildRoomArt(MimikKediState catState) {
    // Image backgrounds for rooms
    final room = catState.currentRoom;
    const roomImages = {
      CatRoom.kitchen: 'assets/images/kitchen_background.jpg',
      CatRoom.bedroom: 'assets/images/bedroom_background.jpg',
      CatRoom.livingRoom: 'assets/images/livingroom_background.jpg',
      CatRoom.bathroom: 'assets/images/garden_background.jpg',
    };
    if (roomImages.containsKey(room)) {
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: SizedBox.expand(
          key: ValueKey(room),
          child: Image.asset(
            roomImages[room]!,
            fit: BoxFit.cover,
            opacity: const AlwaysStoppedAnimation(0.75),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: Listenable.merge([_tailController, _roomTransitionController]),
      builder: (context, _) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: CustomPaint(
            key: ValueKey(catState.currentRoom),
            size: MediaQuery.of(context).size,
            painter: RoomBackgroundPainter(
              room: catState.currentRoom,
              animPhase: _tailController.value * 2 * math.pi,
            ),
          ),
        );
      },
    );
  }

  Widget _buildCatCharacter(
      MimikKediState catState, MimikKediController controller) {
    const baseTopOffset = 220.0;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _breathController,
        _blinkController,
        _tailController,
        _expressionController,
        _spinController,
        _shiverController,
      ]),
      builder: (context, _) {
        // Interpolate expression
        final t = Curves.easeOutCubic
            .transform(_expressionController.value);
        final lerpedExpression = ExpressionData.lerp(
          _currentExpression,
          _targetExpression,
          t,
        );

        // Add shiver for bathroom
        ExpressionData finalExpression;
        if (catState.currentRoom.hasShiverEffect &&
            catState.emotion == CatEmotion.idle) {
          finalExpression = ExpressionData(
            eyeOpenness: lerpedExpression.eyeOpenness,
            pupilSize: lerpedExpression.pupilSize,
            browAngle: lerpedExpression.browAngle,
            mouthOpenness: lerpedExpression.mouthOpenness,
            mouthSmile: lerpedExpression.mouthSmile,
            earAngle: lerpedExpression.earAngle,
            tailSpeed: lerpedExpression.tailSpeed,
            bodyBounce: lerpedExpression.bodyBounce,
            headTilt: lerpedExpression.headTilt,
            blush: lerpedExpression.blush,
            tongueOut: lerpedExpression.tongueOut,
            shiverAmount: 1.0,
          );
        } else {
          finalExpression = lerpedExpression;
        }

        // Calculate centered position with drag offset
        final screenSize = MediaQuery.of(context).size;
        final centerX = (screenSize.width - 300) / 2 + _petOffset.dx;
        final centerY = (screenSize.height - 300) / 2 + baseTopOffset + _petOffset.dy;

        return Positioned(
          left: centerX,
          top: centerY,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              if (_isDragging) return;
              final localY = details.localPosition.dy / 300;
              if (localY < 0.35) {
                controller.onTapHead();
              } else if (localY < 0.65) {
                controller.onTapBelly();
              } else {
                controller.onTapTail();
              }
            },
            onLongPressStart: (_) {
              setState(() => _isDragging = true);
            },
            onLongPressMoveUpdate: (details) {
              setState(() {
                _petOffset += details.offsetFromOrigin - (_lastDragOffset ?? details.offsetFromOrigin);
                _lastDragOffset = details.offsetFromOrigin;
              });
            },
            onLongPressEnd: (_) {
              setState(() {
                _isDragging = false;
                _lastDragOffset = null;
              });
              _checkAndTriggerFall();
            },
            child: AnimatedScale(
              scale: _isDragging ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: SizedBox(
                width: 300,
                height: 300,
                child: CustomPaint(
                  painter: CatPainterV2(
                    expression: finalExpression,
                    breathPhase: _breathController.value,
                    blinkPhase: _blinkController.value,
                    tailPhase: _tailController.value * 2 * math.pi,
                    mood: catState.mood,
                    spinAngle: (catState.emotion == CatEmotion.dizzy || _showDizzy)
                        ? math.sin((_showDizzy ? _dizzyController.value : _spinController.value) * 2 * math.pi) * 0.15
                        : 0.0,
                    isSleeping: catState.emotion == CatEmotion.sleeping,
                    shiverPhase: _shiverController.value * 2 * math.pi,
                    hatId: catState.outfit.hatId,
                    glassesId: catState.outfit.glassesId,
                    costumeId: catState.outfit.costumeId,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _checkAndTriggerFall() {
    if (_isFalling) return;
    final screenSize = MediaQuery.of(context).size;
    const baseTopOffset = 220.0;

    // Ground level: the pet's top Y when feet touch ground (screenHeight - 25 - 300)
    final groundTopY = screenSize.height - 100 - 300;
    final centerRestY = (screenSize.height - 300) / 2 + baseTopOffset;
    final currentTopY = centerRestY + _petOffset.dy;

    // Only fall if pet bottom is above ground
    if (currentTopY + 300 < screenSize.height - 100) {
      _fallStartY = _petOffset.dy;
      _fallEndY = groundTopY - centerRestY;
      _isFalling = true;
      _fallController.forward(from: 0);
    }
  }

  Widget _buildDizzyEffect() {
    const baseTopOffset = 220.0;
    final screenSize = MediaQuery.of(context).size;
    final centerX = (screenSize.width - 300) / 2 + _petOffset.dx;
    final centerY = (screenSize.height - 300) / 2 + baseTopOffset + _petOffset.dy;

    return Positioned(
      left: centerX + 75,
      top: centerY - 15,
      child: AnimatedBuilder(
        animation: _dizzyController,
        builder: (context, _) {
          final angle = _dizzyController.value * 2 * math.pi;
          return SizedBox(
            width: 120,
            height: 70,
            child: Stack(
              children: List.generate(6, (i) {
                final itemAngle = angle + i * (2 * math.pi / 6);
                final radius = 30.0;
                final dx = 60 + math.cos(itemAngle) * radius;
                final dy = 35 + math.sin(itemAngle) * radius * 0.5;
                final scale = 0.6 + math.sin(itemAngle) * 0.3;
                return Positioned(
                  left: dx - 10,
                  top: dy - 10,
                  child: Transform.scale(
                    scale: scale,
                    child: Text(
                      i.isEven ? '❓' : '⭐',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }

  void _startEatingAnimation(FoodItem food) {
    setState(() {
      _isEating = true;
      _eatingFoodEmoji = food.emoji;
    });
    _eatController.forward(from: 0);
  }

  Widget _buildEatingAnimation() {
    const baseTopOffset = 220.0;
    final screenSize = MediaQuery.of(context).size;
    final centerX = (screenSize.width - 300) / 2 + _petOffset.dx;
    final centerY = (screenSize.height - 300) / 2 + baseTopOffset + _petOffset.dy;

    return AnimatedBuilder(
      animation: _eatController,
      builder: (context, _) {
        final t = _eatController.value;

        // Phase 1: Food emoji drops (0.0 – 0.22)
        Widget? foodDrop;
        if (t < 0.22) {
          final dropT = t / 0.22;
          final dropY = centerY - 80 + dropT * 80; // from above head to mouth
          final scale = 0.5 + dropT * 0.5;
          foodDrop = Positioned(
            left: centerX + 130,
            top: dropY,
            child: Transform.scale(
              scale: scale,
              child: Text(_eatingFoodEmoji,
                  style: const TextStyle(fontSize: 32)),
            ),
          );
        }

        // Phase 2: Head tilt (0.22 – 0.33)
        // (handled via cat character's spinAngle — minor visual)

        // Phase 3: Chewing bounce (0.33 – 0.78)
        double chewOffset = 0;
        if (t >= 0.33 && t < 0.78) {
          final chewT = (t - 0.33) / 0.45;
          chewOffset = math.sin(chewT * math.pi * 6) * 4;
        }

        // Phase 4: Hearts floating up (0.78 – 1.0)
        Widget? hearts;
        if (t >= 0.78) {
          final heartT = (t - 0.78) / 0.22;
          hearts = Positioned(
            left: centerX + 100,
            top: centerY - 20 - heartT * 60,
            child: Opacity(
              opacity: (1.0 - heartT).clamp(0.0, 1.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  final offset = math.sin((heartT + i * 0.3) * math.pi) * 15;
                  return Transform.translate(
                    offset: Offset(i * 20.0 - 20, -offset),
                    child: const Text('❤️',
                        style: TextStyle(fontSize: 18)),
                  );
                }),
              ),
            ),
          );
        }

        return Stack(
          children: [
            // Chew bounce applied to character area
            if (chewOffset != 0)
              Positioned(
                left: centerX + 120,
                top: centerY + 40 + chewOffset,
                child: const Text('😋', style: TextStyle(fontSize: 20)),
              ),
            if (foodDrop != null) foodDrop,
            if (hearts != null) hearts,
          ],
        );
      },
    );
  }

  Widget _buildNeedsBars(MimikKediState catState) {
    return Positioned(
      top: 0,
      left: 0,
      right: 60,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(60, 8, 8, 0),
          child: Column(
            children: [
              _needBar('😊', catState.needs.happiness, const Color(0xFFFF6B9D)),
              const SizedBox(height: 4),
              _needBar('🍣', catState.needs.hunger, const Color(0xFFFFB74D)),
              const SizedBox(height: 4),
              _needBar('⚡', catState.needs.energy, const Color(0xFF4FC3F7)),
              const SizedBox(height: 4),
              _needBar('✨', catState.needs.cleanliness, const Color(0xFF81C784)),
              const SizedBox(height: 4),
              // Room name
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  catState.currentRoom.displayName,
                  key: ValueKey(catState.currentRoom),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: catState.currentRoom.accentColor.withValues(alpha: 0.7),
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _needBar(String emoji, double value, Color color) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 12)),
        const SizedBox(width: 4),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 6,
              child: LinearProgressIndicator(
                value: value.clamp(0.0, 1.0),
                backgroundColor: Colors.black.withValues(alpha: 0.06),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWalletDisplay(MimikKediState catState) {
    return Positioned(
      top: 0,
      left: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(50, 8, 0, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // We place wallet under the back button area
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoomNav(
      MimikKediState catState, MimikKediController controller) {
    return Positioned(
      right: 12,
      top: 0,
      bottom: 0,
      child: SafeArea(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: CatRoom.values.map((room) {
                final isActive = room == catState.currentRoom;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: GestureDetector(
                    onTap: () => controller.switchRoom(room),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      width: isActive ? 48 : 40,
                      height: isActive ? 48 : 40,
                      decoration: BoxDecoration(
                        color: isActive
                            ? room.accentColor.withValues(alpha: 0.15)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: isActive
                            ? Border.all(
                                color: room.accentColor.withValues(alpha: 0.4),
                                width: 2,
                              )
                            : null,
                      ),
                      child: AnimatedScale(
                        scale: isActive ? 1.15 : 1.0,
                        duration: const Duration(milliseconds: 250),
                        child: Icon(
                          room.icon,
                          size: 22,
                          color: isActive
                              ? room.accentColor
                              : Colors.grey.shade500,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return Positioned(
      top: 0,
      left: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
              // Coin and level display under back button
              Consumer(
                builder: (context, ref, _) {
                  final wallet = ref.watch(mimikKediProvider).wallet;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🪙', style: TextStyle(fontSize: 12)),
                              const SizedBox(width: 4),
                              Text(
                                '${wallet.coins}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE65100),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('⭐', style: TextStyle(fontSize: 12)),
                              const SizedBox(width: 4),
                              Text(
                                'Lv.${wallet.level}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF283593),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav(MimikKediController controller) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _navButton(
                icon: Icons.restaurant,
                label: 'Besle',
                color: const Color(0xFFFFB74D),
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => KediFeedSheet(
                      onFoodSelected: (food) {
                        _startEatingAnimation(food);
                      },
                    ),
                  );
                },
              ),
              _navButton(
                icon: Icons.sports_esports,
                label: 'Oyna',
                color: const Color(0xFF4FC3F7),
                onTap: () {
                  controller.playCat();
                  // Open mini-game
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => KediMiniGameScreen(
                        onGameEnd: (coins) => controller.addCoins(coins),
                      ),
                    ),
                  );
                },
              ),
              _navButton(
                icon: Icons.bedtime,
                label: 'Uyut',
                color: const Color(0xFF9575CD),
                onTap: () => controller.sleepCat(),
              ),
              _navButton(
                icon: Icons.checkroom,
                label: 'Gardırop',
                color: const Color(0xFFE91E63),
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const KediWardrobeSheet(),
                  );
                },
              ),
              _navButton(
                icon: Icons.shopping_bag,
                label: 'Mağaza',
                color: const Color(0xFF66BB6A),
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const KediShopSheet(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
