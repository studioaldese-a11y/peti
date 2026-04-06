import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/dog_emotion.dart';
import '../domain/dog_room.dart';
import 'dog_painter.dart';
import 'dog_room_painter.dart';
import 'mimik_kopek_controller.dart';
import 'wardrobe_sheet.dart';
import 'shop_sheet.dart';
import 'mini_game_screen.dart';
import 'kopek_feed_sheet.dart';
import '../../shared/domain/food_item.dart';

/// Main Mimik Köpek screen with bottom navigation.
class MimikKopekScreen extends ConsumerStatefulWidget {
  const MimikKopekScreen({super.key});

  @override
  ConsumerState<MimikKopekScreen> createState() => _MimikKopekScreenState();
}

class _MimikKopekScreenState extends ConsumerState<MimikKopekScreen>
    with TickerProviderStateMixin {
  late AnimationController _breathController;
  late AnimationController _blinkController;
  late AnimationController _tailController;
  late AnimationController _expressionController;
  late AnimationController _spinController;

  DogExpressionData _currentExpr = DogEmotion.idle.expression;
  DogExpressionData _targetExpr = DogEmotion.idle.expression;
  DogEmotion _lastEmotion = DogEmotion.idle;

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
      vsync: this, duration: const Duration(milliseconds: 3000),
    )..repeat();
    _blinkController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4200),
    )..repeat();
    _tailController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800),
    )..repeat();
    _expressionController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 400),
    );
    _spinController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 800),
    );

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
      ref.read(mimikKopekProvider.notifier).initFavoriteFood();
    });
  }

  @override
  void dispose() {
    _breathController.dispose();
    _blinkController.dispose();
    _tailController.dispose();
    _expressionController.dispose();
    _spinController.dispose();
    _fallController.dispose();
    _dizzyController.dispose();
    _eatController.dispose();
    super.dispose();
  }

  void _onEmotionChanged(DogEmotion emotion) {
    if (emotion == _lastEmotion) return;
    _currentExpr = _targetExpr;
    _targetExpr = emotion.expression;
    _lastEmotion = emotion;
    _expressionController.forward(from: 0);

    if (emotion == DogEmotion.dizzy) {
      _spinController.repeat();
    } else {
      _spinController.stop();
      _spinController.value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(mimikKopekProvider);
    final c = ref.read(mimikKopekProvider.notifier);
    _onEmotionChanged(s.emotion);

    return Scaffold(
      body: Stack(
        children: [
          // Background
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: s.currentRoom.backgroundColors,
              ),
            ),
          ),

          // Room art
          Builder(builder: (_) {
            const roomImages = {
              DogRoom.kitchen: 'assets/images/kitchen_background.jpg',
              DogRoom.bedroom: 'assets/images/bedroom_background.jpg',
              DogRoom.livingRoom: 'assets/images/livingroom_background.jpg',
              DogRoom.garden: 'assets/images/garden_background.jpg',
            };
            if (roomImages.containsKey(s.currentRoom)) {
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                child: SizedBox.expand(
                  key: ValueKey(s.currentRoom),
                  child: Image.asset(
                    roomImages[s.currentRoom]!,
                    fit: BoxFit.cover,
                    opacity: const AlwaysStoppedAnimation(0.75),
                  ),
                ),
              );
            }
            return AnimatedBuilder(
              animation: _tailController,
              builder: (ctx, _) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                child: CustomPaint(
                  key: ValueKey(s.currentRoom),
                  size: MediaQuery.of(context).size,
                  painter: DogRoomPainter(
                    room: s.currentRoom,
                    animPhase: _tailController.value * 2 * math.pi,
                  ),
                ),
              ),
            );
          }),

          // Dog character
          _buildDog(s, c),

          // Dizzy effect (spinning question marks)
          if (_showDizzy) _buildDizzyEffect(s),

          // Eating animation
          if (_isEating) _buildEatingAnimation(),

          // Needs bars (top)
          _buildNeedsBars(s),

          // Coins & level (top right)
          _buildWalletInfo(s),

          // Room nav (right side)
          _buildRoomNav(s, c),

          // Back button
          _buildBackButton(),

          // Bottom nav bar
          _buildBottomNav(s, c),
        ],
      ),
    );
  }

  Widget _buildDog(MimikKopekState s, MimikKopekController c) {
    const baseTopOffset = 220.0;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _breathController, _blinkController, _tailController,
        _expressionController, _spinController,
      ]),
      builder: (ctx, _) {
        final t = Curves.easeOutCubic.transform(_expressionController.value);
        final lerped = DogExpressionData.lerp(_currentExpr, _targetExpr, t);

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
              final relY = details.localPosition.dy / 300;
              c.onTapAt(relY);
            },
            onDoubleTap: _isDragging ? null : c.onDoubleTap,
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
              _checkAndTriggerFall(s);
            },
            child: AnimatedScale(
              scale: _isDragging ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: SizedBox(
                width: 300,
                height: 300,
                child: CustomPaint(
                  painter: DogPainter(
                    expression: lerped,
                    breathPhase: _breathController.value,
                    blinkPhase: _blinkController.value,
                    tailPhase: _tailController.value * 2 * math.pi,
                    mood: s.needs.overall,
                    spinAngle: (s.emotion == DogEmotion.dizzy || _showDizzy)
                        ? math.sin((_showDizzy ? _dizzyController.value : _spinController.value) * 2 * math.pi) * 0.15
                        : 0.0,
                    isSleeping: s.emotion == DogEmotion.sleepy,
                    hatId: s.outfit.hatId,
                    glassesId: s.outfit.glassesId,
                    costumeId: s.outfit.costumeId,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _checkAndTriggerFall(MimikKopekState s) {
    if (_isFalling) return;
    final screenSize = MediaQuery.of(context).size;
    const baseTopOffset = 220.0;

    final groundTopY = screenSize.height - 100 - 300;
    final centerRestY = (screenSize.height - 300) / 2 + baseTopOffset;
    final currentTopY = centerRestY + _petOffset.dy;

    if (currentTopY + 300 < screenSize.height - 100) {
      _fallStartY = _petOffset.dy;
      _fallEndY = groundTopY - centerRestY;
      _isFalling = true;
      _fallController.forward(from: 0);
    }
  }

  Widget _buildDizzyEffect(MimikKopekState s) {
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
          final dropY = centerY - 80 + dropT * 80;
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

  Widget _buildNeedsBars(MimikKopekState s) {
    return Positioned(
      top: 0, left: 0, right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 80, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _needBar('😊', 'Mutluluk', s.needs.happiness, const Color(0xFFFFB300)),
              const SizedBox(height: 4),
              _needBar('🍖', 'Açlık', s.needs.hunger, const Color(0xFFE53935)),
              const SizedBox(height: 4),
              _needBar('⚡', 'Enerji', s.needs.energy, const Color(0xFF43A047)),
              const SizedBox(height: 4),
              _needBar('✨', 'Temizlik', s.needs.cleanliness, const Color(0xFF1E88E5)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _needBar(String emoji, String label, double value, Color color) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 12)),
        const SizedBox(width: 4),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 6,
              backgroundColor: Colors.black.withValues(alpha: 0.06),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWalletInfo(MimikKopekState s) {
    return Positioned(
      top: 0, right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
              )],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🪙', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Text('${s.wallet.coins}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  ],
                ),
                Text('Lv.${s.wallet.level}',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoomNav(MimikKopekState s, MimikKopekController c) {
    return Positioned(
      right: 8, top: 0, bottom: 80,
      child: SafeArea(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
              )],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: DogRoom.values.map((room) {
                final isActive = room == s.currentRoom;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: GestureDetector(
                    onTap: () => c.switchRoom(room),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: isActive ? 44 : 36,
                      height: isActive ? 44 : 36,
                      decoration: BoxDecoration(
                        color: isActive
                            ? room.accentColor.withValues(alpha: 0.15)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: isActive ? Border.all(
                          color: room.accentColor.withValues(alpha: 0.4),
                          width: 2,
                        ) : null,
                      ),
                      child: AnimatedScale(
                        scale: isActive ? 1.1 : 1.0,
                        duration: const Duration(milliseconds: 250),
                        child: Icon(room.icon, size: 20,
                          color: isActive ? room.accentColor : Colors.grey.shade500),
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
      top: 0, left: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav(MimikKopekState s, MimikKopekController c) {
    return Positioned(
      bottom: 0, left: 0, right: 0,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12, offset: const Offset(0, -2),
          )],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _navBtn('🍖', 'Besle', () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => KopekFeedSheet(
                      onFoodSelected: (food) => _startEatingAnimation(food),
                    ),
                  );
                }),
                _navBtn('🎾', 'Oyna', () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MiniGameScreen()),
                  );
                }),
                _navBtn('💤', 'Uyut', () => c.putToSleep()),
                _navBtn('👕', 'Gardırop', () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const WardrobeSheet(),
                  );
                }),
                _navBtn('🛒', 'Mağaza', () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const ShopSheet(),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navBtn(String emoji, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(
            fontSize: 10, fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          )),
        ],
      ),
    );
  }
}
