import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'mimik_kopek_controller.dart';

/// Simple tap-to-collect mini game — falling treats, earn coins.
class MiniGameScreen extends ConsumerStatefulWidget {
  const MiniGameScreen({super.key});

  @override
  ConsumerState<MiniGameScreen> createState() => _MiniGameScreenState();
}

class _MiniGameScreenState extends ConsumerState<MiniGameScreen> {
  final _random = math.Random();
  int _score = 0;
  int _timeLeft = 15; // seconds
  bool _gameActive = false;
  bool _gameOver = false;
  Timer? _gameTimer;
  Timer? _spawnTimer;
  final List<_FallingTreat> _treats = [];

  @override
  void dispose() {
    _gameTimer?.cancel();
    _spawnTimer?.cancel();
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _score = 0;
      _timeLeft = 15;
      _gameActive = true;
      _gameOver = false;
      _treats.clear();
    });

    // Countdown
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _timeLeft--);
      if (_timeLeft <= 0) {
        t.cancel();
        _endGame();
      }
    });

    // Spawn treats
    _spawnTimer = Timer.periodic(const Duration(milliseconds: 600), (_) {
      if (!_gameActive) return;
      setState(() {
        _treats.add(_FallingTreat(
          x: _random.nextDouble(),
          startTime: DateTime.now(),
          emoji: ['🦴', '🍖', '🥩', '🍗'][_random.nextInt(4)],
          points: _random.nextInt(3) + 1,
        ));
        // Remove old ones
        _treats.removeWhere((t) =>
          DateTime.now().difference(t.startTime).inMilliseconds > 3500);
      });
    });
  }

  void _endGame() {
    _gameActive = false;
    _spawnTimer?.cancel();
    setState(() => _gameOver = true);

    // Award coins based on score
    final coins = (_score * 2).clamp(0, 100);
    ref.read(mimikKopekProvider.notifier).addCoins(coins);
  }

  void _catchTreat(_FallingTreat treat) {
    setState(() {
      _score += treat.points;
      _treats.remove(treat);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3E5F5),
      appBar: AppBar(
        title: const Text('🎮 Mama Toplama'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.deepPurple,
      ),
      body: _gameActive
          ? _buildGame()
          : _gameOver
              ? _buildResult()
              : _buildStart(),
    );
  }

  Widget _buildStart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🦴', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          const Text('Mama Toplama Oyunu',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Düşen mamaları yakala!\n15 saniye süren var!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: _startGame,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Oyunu Başlat'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              textStyle: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGame() {
    return Stack(
      children: [
        // Score & time
        Positioned(
          top: 10, left: 16, right: 16,
          child: Row(
            children: [
              Text('⏱ $_timeLeft s',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('🏆 $_score',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),

        // Falling treats
        ..._treats.map((treat) {
          final elapsed = DateTime.now().difference(treat.startTime).inMilliseconds;
          final progress = (elapsed / 3000.0).clamp(0.0, 1.0);
          final screenW = MediaQuery.of(context).size.width;
          final screenH = MediaQuery.of(context).size.height;
          final x = treat.x * (screenW - 60) + 30;
          final y = progress * (screenH - 100) + 50;

          return Positioned(
            left: x - 25,
            top: y - 25,
            child: GestureDetector(
              onTap: () => _catchTreat(treat),
              child: AnimatedScale(
                scale: progress < 0.1 ? progress * 10 : 1.0,
                duration: const Duration(milliseconds: 100),
                child: Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(
                      color: Colors.deepPurple.withValues(alpha: 0.15),
                      blurRadius: 8,
                    )],
                  ),
                  child: Center(
                    child: Text(treat.emoji,
                      style: const TextStyle(fontSize: 28)),
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildResult() {
    final coins = (_score * 2).clamp(0, 100);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🎉', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          const Text('Oyun Bitti!',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Text('Skor: $_score',
            style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 8),
          Text('Kazanılan: $coins 🪙',
            style: const TextStyle(fontSize: 18, color: Colors.deepPurple,
              fontWeight: FontWeight.bold)),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Geri Dön'),
              ),
              const SizedBox(width: 16),
              FilledButton.icon(
                onPressed: _startGame,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Tekrar Oyna'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FallingTreat {
  final double x; // 0-1 horizontal position
  final DateTime startTime;
  final String emoji;
  final int points;

  _FallingTreat({
    required this.x,
    required this.startTime,
    required this.emoji,
    required this.points,
  });
}
