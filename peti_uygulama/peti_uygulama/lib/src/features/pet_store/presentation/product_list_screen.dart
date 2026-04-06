import 'package:flutter/material.dart';
import '../../../shared/widgets/ad_banner_widget.dart';

class ProductListScreen extends StatelessWidget {
  const ProductListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryOrange = Color(0xFFF48C25);
    const bgColor = Color(0xFFF8F7F5);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // ─── Background image ──────────────────
          Positioned.fill(
            child: Opacity(
              opacity: 0.15,
              child: Image.asset(
                'assets/images/coming_soon_bg.png',
                fit: BoxFit.cover,
              ),
            ),
          ),

          // ─── Content ───────────────────────────
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.transparent,
                          ),
                          child: Icon(Icons.arrow_back, color: const Color(0xFF0F172A)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Peti',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),

                // Center content
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Paw icon with background circle
                          Container(
                            width: 180,
                            height: 180,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primaryOrange.withOpacity(0.1),
                            ),
                            child: const Center(
                              child: Icon(Icons.pets, size: 80, color: primaryOrange),
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Title
                          const Text(
                            'Yakında',
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: primaryOrange,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Description
                          Text(
                            'Bu özellik çok yakında sizlerle olacak.\nSabrınız için teşekkürler.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              height: 1.5,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Dots
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: primaryOrange)),
                              const SizedBox(width: 8),
                              Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: primaryOrange.withOpacity(0.4))),
                              const SizedBox(width: 8),
                              Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: primaryOrange.withOpacity(0.2))),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Banner Reklam
                const Center(child: AdBannerWidget()),
                // Bottom button
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryOrange,
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shadowColor: primaryOrange.withOpacity(0.3),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text(
                        'Geri Dön',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
