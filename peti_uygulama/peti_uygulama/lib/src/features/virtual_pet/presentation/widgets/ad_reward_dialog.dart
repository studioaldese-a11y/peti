// TEMPORARILY DISABLED - Re-enable when adding monetization features
// This file depends on rewarded_ad_service which requires google_mobile_ads package

/*
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../domain/user_wallet.dart';
import '../data/rewarded_ad_service.dart';
import '../data/wallet_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../../core/config/ad_config.dart';

/// Dialog for watching rewarded ads to earn coins
class AdRewardDialog extends ConsumerStatefulWidget {
  const AdRewardDialog({super.key});

  @override
  ConsumerState<AdRewardDialog> createState() => _AdRewardDialogState();
}

class _AdRewardDialogState extends ConsumerState<AdRewardDialog> {
  bool _isLoading = false;
  bool _adWatched = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    final adService = ref.watch(rewardedAdServiceProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_adWatched) ...[
              // Ad offer
              const Text(
                '🎥',
                style: TextStyle(fontSize: 64),
              ),
              const SizedBox(height: 16),
              const Text(
                'Reklam İzle',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Bir reklam izleyerek ${AdConfig.coinRewardPerAd} coin kazan!',
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              
              // Remaining ads info
              Text(
                'Bugün ${adService.remainingAdsToday} reklam hakkın kaldı',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              
              const SizedBox(height: 24),
              
              if (_isLoading)
                const CircularProgressIndicator()
              else if (_errorMessage != null)
                Column(
                  children: [
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Kapat'),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('İptal'),
                    ),
                    ElevatedButton.icon(
                      onPressed: adService.remainingAdsToday > 0
                          ? _watchAd
                          : null,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('İzle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
            ] else ...[
              // Success
              const Text(
                '🎉',
                style: TextStyle(fontSize: 64),
              )
                  .animate()
                  .scale(duration: 500.ms, curve: Curves.elasticOut)
                  .then()
                  .shake(),
              const SizedBox(height: 16),
              const Text(
                'Tebrikler!',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                '${AdConfig.coinRewardPerAd} coin kazandın!',
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                ),
                child: const Text('Harika!'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _watchAd() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final adService = ref.read(rewardedAdServiceProvider);
      
      // Load ad
      await adService.loadRewardedAd();
      
      // Show ad
      final rewardGranted = await adService.showRewardedAd();
      
      if (rewardGranted) {
        // Add coins to wallet
        final user = ref.read(authStateChangesProvider).value;
        if (user != null) {
          final walletRepo = ref.read(walletRepositoryProvider);
          await walletRepo.addCoins(
            user.uid,
            AdConfig.coinRewardPerAd,
            source: TransactionSource.rewardedAd,
            description: 'Reklam izlendi',
          );
        }
        
        setState(() {
          _isLoading = false;
          _adWatched = true;
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Reklamı tamamen izlemedin';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().contains('limit')
            ? 'Günlük reklam limitine ulaştın'
            : 'Reklam yüklenemedi. Lütfen tekrar dene.';
      });
    }
  }
}

/// Button widget to open ad reward dialog
class WatchAdButton extends StatelessWidget {
  const WatchAdButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () {
        showDialog(
          context: context,
          builder: (context) => const AdRewardDialog(),
        );
      },
      icon: const Icon(Icons.play_circle_filled),
      label: const Text('Reklam İzle'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    );
  }
}
*/
