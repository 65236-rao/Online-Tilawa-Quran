import 'package:flutter/material.dart';

import '../../theme/app_brand.dart';
import '../../theme/app_theme.dart';
import '../../theme/brand_mark.dart';
import '../auth/auth_screen.dart';

/// Screen 2: welcome with the open Quran, Get Started / Sign In / Guest.
class WelcomeScreen extends StatelessWidget {
  /// Opens the main app (called after sign-in, sign-up or "guest").
  final VoidCallback onEnterApp;
  final VoidCallback? onAuthenticated;
  final VoidCallback? onReadQuran;
  const WelcomeScreen({
    super.key,
    required this.onEnterApp,
    this.onAuthenticated,
    this.onReadQuran,
  });

  Future<void> _openAuth(BuildContext context, {required bool register}) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AuthScreen(startOnRegister: register),
      ),
    );
    if (ok == true) (onAuthenticated ?? onEnterApp)();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.emeraldDark,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.emerald, AppColors.emeraldDark],
                ),
              ),
            ),
          ),
          Positioned(
            top: -90,
            right: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.12),
                  width: 1.5,
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(26, 34, 26, 28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const TilawaLogo(
                              markSize: 128,
                              onDark: true,
                              showTagline: true,
                            ),
                            const SizedBox(height: 34),
                            const Text(
                              'A calmer way to connect with the Quran.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 27,
                                height: 1.22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Read, listen and study at your own pace — '
                              'with guided learning when you are ready.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.76),
                                fontSize: 15,
                                height: 1.55,
                              ),
                            ),
                            const SizedBox(height: 30),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.gold,
                                  foregroundColor: AppColors.emeraldDark,
                                  minimumSize: const Size.fromHeight(54),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: onReadQuran ?? onEnterApp,
                                icon: const Icon(Icons.auto_stories_outlined),
                                label: const Text('Read Quran'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.4),
                                  ),
                                  minimumSize: const Size.fromHeight(54),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: () =>
                                    _openAuth(context, register: true),
                                icon: const Icon(Icons.arrow_forward_rounded),
                                label: const Text('Get Started'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () =>
                                  _openAuth(context, register: false),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.goldSoft,
                              ),
                              child: const Text(
                                'Already have an account? Sign in',
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              AppBrand.tagline,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 12,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
