// Mimik Kedi mini-game — catch falling fish to earn coins.

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class KediMiniGameScreen extends StatefulWidget {
  final void Function(int coinsEarned) onGameEnd;
  const KediMiniGameScreen({super.key, required this.onGameEnd});

  @override
  State<KediMiniGameScreen> createState() => _KediMiniGameScreenState();
}

class _KediMiniGameScreenState extends State<KediMiniGameScreen> {
  static const _gameDuration = 15;
  final _random = math.Random();

  int _score = 0;
  int _timeLeft = _gameDuration;
  bool _gameStarted = false;
  bool _gameOver = false;
  Timer? _gameTimer;
  Timer? _spawnTimer;

  final List<_FallingItem> _items = [];

  @override
  void dispose() {
    _gameTimer?.cancel();
    _spawnTimer?.cancel();
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _gameStarted = true;
      _gameOver = false;
      _score = 0;
      _timeLeft = _gameDuration;
      _items.clear();
    });

    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _timeLeft--;
        // Move items down
        for (final item in _items) {
          item.y += 0.06;
        }
        _items.removeWhere((item) => item.y > 1.0);
      });
      if (_timeLeft <= 0) {
        timer.cancel();
        _spawnTimer?.cancel();
        setState(() => _gameOver = true);
        final coins = (_score * 2).clamp(0, 100);
        widget.onGameEnd(coins);
      }
    });

    _spawnTimer = Timer.periodic(const Duration(milliseconds: 700), (_) {
      if (!_gameOver) {
        setState(() {
          _items.add(_FallingItem(
            x: 0.1 + _random.nextDouble() * 0.8,
            y: 0.0,
            emoji: _random.nextBool() ? '🐟' : '🧶',
          ));
        });
      }
    });
  }

  void _onTapItem(int index) {
    setState(() {
      _score += 1;
      _items.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_gameStarted) return _buildStartScreen();
    if (_gameOver) return _buildResultScreen();
    return _buildGameScreen(context);
  }

  Widget _buildStartScreen() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFCE4EC), Color(0xFFF8BBD0)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🐱', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            const Text(
              'Balık Yakala!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFFC2185B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_gameDuration}s içinde düşen balıkları yakala!',
              style: TextStyle(
                fontSize: 14,
                color: Colors.pink.shade700,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _startGame,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE91E63),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Başla!', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameScreen(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF3E5F5), Color(0xFFE1BEE7)],
        ),
      ),
      child: Stack(
        children: [
          // Timer + score
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '⏱ $_timeLeft s',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6A1B9A),
                      ),
                    ),
                    Text(
                      '🐟 $_score',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6A1B9A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Falling items
          ..._items.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;
            return Positioned(
              left: item.x * size.width - 20,
              top: item.y * size.height,
              child: GestureDetector(
                onTap: () => _onTapItem(i),
                child: Text(
                  item.emoji,
                  style: const TextStyle(fontSize: 36),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildResultScreen() {
    final coins = (_score * 2).clamp(0, 100);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE8EAF6), Color(0xFFC5CAE9)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            const Text(
              'Oyun Bitti!',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF283593),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Toplam: $_score balık',
              style: const TextStyle(fontSize: 18, color: Color(0xFF3949AB)),
            ),
            const SizedBox(height: 6),
            Text(
              'Kazanç: 🪙 $coins coin',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFFE65100),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: _startGame,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE91E63),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Tekrar Oyna'),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF283593),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Geri Dön'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FallingItem {
  double x;
  double y;
  final String emoji;
  _FallingItem({required this.x, required this.y, required this.emoji});
}
