// Milo Room screen — image-sprite-based pet simulator matching
// the reference concept art: full background, centered cat, game buttons.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/milo_mood.dart';
import 'milo_room_controller.dart';

class MiloRoomScreen extends ConsumerStatefulWidget {
  const MiloRoomScreen({super.key});

  @override
  ConsumerState<MiloRoomScreen> createState() => _MiloRoomScreenState();
}

class _MiloRoomScreenState extends ConsumerState<MiloRoomScreen>
    with TickerProviderStateMixin {
  late AnimationController _breathController;
  late AnimationController _bounceController;

  Offset _petOffset = Offset.zero;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _breathController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  void _triggerBounce() {
    _bounceController.forward(from: 0).then((_) => _bounceController.reverse());
  }

  @override
  Widget build(BuildContext context) {
    final miloState = ref.watch(miloRoomProvider);
    final controller = ref.read(miloRoomProvider.notifier);
    final isToilet = miloState.currentScene == MiloScene.toiletRoom;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── 1. FULL-SCREEN BACKGROUND ──────────────────
          _buildBackground(miloState),

          // ── 2. ROOM OBJECTS (bowl, bed) ────────────────
          if (!isToilet) ...[
            _buildFoodBowl(miloState, controller),
            _buildBed(miloState, controller),
          ],
          if (isToilet) _buildLitterBox(miloState, controller),

          // ── 3. MILO CHARACTER (centered) ──────────────
          _buildMilo(miloState, controller),

          // ── 4. TOP BAR — title + status bars ──────────
          _buildTopUI(miloState, isToilet),

          // ── 5. BOTTOM BUTTONS ─────────────────────────
          _buildBottomButtons(miloState, controller, isToilet),

          // ── 6. BACK BUTTON ────────────────────────────
          _buildBackButton(isToilet, controller),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════
  // BACKGROUND — full screen image
  // ════════════════════════════════════════════════════
  Widget _buildBackground(MiloRoomState s) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: SizedBox.expand(
        key: ValueKey(s.currentScene),
        child: Image.asset(
          s.currentScene.backgroundAsset,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════
  // FOOD BOWL — bottom left
  // ════════════════════════════════════════════════════
  Widget _buildFoodBowl(MiloRoomState s, MiloRoomController c) {
    return Positioned(
      left: 16,
      bottom: MediaQuery.of(context).size.height * 0.14,
      child: GestureDetector(
        onTap: () {
          c.feedMilo();
          _triggerBounce();
        },
        child: SizedBox(
          width: 90,
          height: 70,
          child: Image.asset(
            s.needs.hunger > 0.5
                ? 'assets/images/milo_room/bowl_empty.png'
                : 'assets/images/milo_room/bowl_empty.png',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════
  // BED — bottom right
  // ════════════════════════════════════════════════════
  Widget _buildBed(MiloRoomState s, MiloRoomController c) {
    return Positioned(
      right: 16,
      bottom: MediaQuery.of(context).size.height * 0.14,
      child: GestureDetector(
        onTap: () {
          c.sleepMilo();
          _triggerBounce();
        },
        child: SizedBox(
          width: 100,
          height: 70,
          child: Image.asset(
            'assets/images/milo_room/bed_basic.png',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════
  // LITTER BOX — toilet scene center
  // ════════════════════════════════════════════════════
  Widget _buildLitterBox(MiloRoomState s, MiloRoomController c) {
    final w = MediaQuery.of(context).size.width;
    return Positioned(
      left: (w - 150) / 2,
      bottom: MediaQuery.of(context).size.height * 0.18,
      child: GestureDetector(
        onTap: () {
          if (!s.isPeeing) c.useToilet();
        },
        child: SizedBox(
          width: 150,
          height: 110,
          child: Image.asset(
            'assets/images/milo_room/litter_box.png',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════
  // MILO — centered character sprite
  // ════════════════════════════════════════════════════
  Widget _buildMilo(MiloRoomState s, MiloRoomController c) {
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;
    final catSize = screenW * 0.55;

    return AnimatedBuilder(
      animation: Listenable.merge([_breathController, _bounceController]),
      builder: (context, _) {
        final breathY = math.sin(_breathController.value * math.pi) * 5;
        final bounceY = math.sin(_bounceController.value * math.pi) * -25;

        return Positioned(
          left: (screenW - catSize) / 2 + _petOffset.dx,
          top: screenH * 0.28 + _petOffset.dy + breathY + bounceY,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              c.onTap();
              _triggerBounce();
            },
            onPanStart: (_) {
              setState(() => _isDragging = true);
              c.onDragStart();
            },
            onPanUpdate: (details) {
              setState(() {
                _petOffset += details.delta;
              });
              c.onDragUpdate();
            },
            onPanEnd: (_) {
              setState(() => _isDragging = false);
              c.onDragEnd();
              _springBack();
            },
            child: AnimatedScale(
              scale: _isDragging ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: SizedBox(
                width: catSize,
                height: catSize,
                child: Image.asset(
                  s.currentSprite,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _springBack() {
    Future.delayed(const Duration(milliseconds: 50), () {
      if (!mounted || _isDragging) return;
      setState(() {
        _petOffset = Offset(_petOffset.dx * 0.4, _petOffset.dy * 0.4);
      });
      if (_petOffset.distance > 2) {
        _springBack();
      } else {
        setState(() => _petOffset = Offset.zero);
      }
    });
  }

  // ════════════════════════════════════════════════════
  // TOP UI — title bar + 4 status bars
  // ════════════════════════════════════════════════════
  Widget _buildTopUI(MiloRoomState s, bool isToilet) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              (isToilet
                      ? const Color(0xFF6A5ACD)
                      : const Color(0xFF1B2838))
                  .withValues(alpha: 0.95),
              Colors.transparent,
            ],
            stops: const [0.7, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Title
              Padding(
                padding: const EdgeInsets.fromLTRB(48, 4, 16, 4),
                child: Text(
                  isToilet ? "Milo's Bathroom" : "Milo's Room",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [
                      Shadow(blurRadius: 6, color: Colors.black54),
                    ],
                  ),
                ),
              ),
              // Status bars
              if (!isToilet)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      _miniBar('🍖', 'Hunger', s.needs.hunger,
                          const Color(0xFFE53935)),
                      const SizedBox(width: 4),
                      _miniBar('⚡', 'Energy', s.needs.energy,
                          const Color(0xFF1E88E5)),
                      const SizedBox(width: 4),
                      _miniBar('❤️', 'Happy', s.needs.happiness,
                          const Color(0xFFFFB300)),
                      const SizedBox(width: 4),
                      _miniBar('🚽', '', s.needs.bladder,
                          const Color(0xFF8E24AA),
                          isInverted: true),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniBar(String emoji, String label, double value, Color color,
      {bool isInverted = false}) {
    final v = value.clamp(0.0, 1.0);
    final isCritical = isInverted ? v > 0.8 : v < 0.2;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(8),
          border: isCritical
              ? Border.all(color: Colors.red.withValues(alpha: 0.7), width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (label.isNotEmpty)
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                  const SizedBox(height: 1),
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: v,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                color,
                                color.withValues(alpha: 0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: [
                              BoxShadow(
                                color: color.withValues(alpha: 0.4),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════
  // BOTTOM BUTTONS — game style
  // ════════════════════════════════════════════════════
  Widget _buildBottomButtons(
      MiloRoomState s, MiloRoomController c, bool isToilet) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.black.withValues(alpha: 0.7),
              Colors.transparent,
            ],
            stops: const [0.0, 1.0],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: isToilet
                ? _toiletButtons(s, c)
                : _mainRoomButtons(s, c),
          ),
        ),
      ),
    );
  }

  Widget _mainRoomButtons(MiloRoomState s, MiloRoomController c) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            // Feed button
            Expanded(
              child: _gameButton(
                label: 'Feed',
                icon: Icons.restaurant_rounded,
                color: const Color(0xFF4CAF50),
                onTap: () {
                  c.feedMilo();
                  _triggerBounce();
                },
              ),
            ),
            const SizedBox(width: 12),
            // Sleep button
            Expanded(
              child: _gameButton(
                label: 'Sleep',
                icon: Icons.bedtime_rounded,
                color: const Color(0xFF1E88E5),
                onTap: () {
                  c.sleepMilo();
                  _triggerBounce();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Toilet button
        SizedBox(
          width: double.infinity,
          child: _gameButton(
            label: 'Toilet  ›',
            icon: Icons.wc_rounded,
            color: const Color(0xFF8E24AA),
            onTap: c.goToToiletManual,
            showBadge: s.needs.bladder > 0.7,
          ),
        ),
      ],
    );
  }

  Widget _toiletButtons(MiloRoomState s, MiloRoomController c) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: _gameButton(
                label: 'Peek',
                icon: Icons.remove_red_eye_rounded,
                color: const Color(0xFFFF9800),
                onTap: c.peekToilet,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _gameButton(
                label: 'Clean',
                icon: Icons.cleaning_services_rounded,
                color: const Color(0xFF4CAF50),
                onTap: c.cleanToilet,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: _gameButton(
            label: 'Back',
            icon: Icons.arrow_back_rounded,
            color: const Color(0xFF78909C),
            onTap: c.returnToMainRoom,
          ),
        ),
      ],
    );
  }

  Widget _gameButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool showBadge = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color,
                    Color.lerp(color, Colors.black, 0.2)!,
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(blurRadius: 4, color: Colors.black38),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (showBadge)
              Positioned(
                top: 6,
                right: 8,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════
  // BACK BUTTON
  // ════════════════════════════════════════════════════
  Widget _buildBackButton(bool isToilet, MiloRoomController c) {
    return Positioned(
      top: 0,
      left: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(left: 8, top: 4),
          child: GestureDetector(
            onTap: () {
              if (isToilet) {
                c.returnToMainRoom();
              } else {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.4),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
