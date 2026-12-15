import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/app_brand.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';

/// Screen 1: emerald splash with gold corners, crescent and mosque skyline.
class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2200), widget.onDone);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.emeraldDark,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, 0.35),
                  radius: 1.0,
                  colors: [AppColors.emerald, AppColors.emeraldDeep],
                ),
              ),
            ),
          ),
          const CornerOrnaments(size: 130),
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.30,
              width: double.infinity,
              child: CustomPaint(
                painter: MosquePainter(
                  color: AppColors.gold.withValues(alpha: 0.22),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 64,
                    height: 64,
                    child: CustomPaint(
                      painter: CrescentPainter(color: AppColors.gold),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    AppBrand.name.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'serif',
                      color: AppColors.goldSoft,
                      fontSize: 54,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 4,
                    ),
                  ),
                  const Text(
                    'Quran App',
                    style: TextStyle(
                      fontFamily: 'serif',
                      color: AppColors.goldSoft,
                      fontSize: 24,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    AppBrand.tagline,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 15,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 36),
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
