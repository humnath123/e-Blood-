import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import '../theme/app_theme.dart';
import 'animated_logo.dart';

/// Full-screen or centered splash/async loading state combining AnimatedLogo
/// with a staggered wave animation and smooth fading status message.
class LogoLoadingWidget extends StatelessWidget {
  final String? message;
  final double logoSize;

  const LogoLoadingWidget({
    super.key,
    this.message,
    this.logoSize = 76,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedLogo(size: logoSize),
            const SizedBox(height: 12),
            LoadingAnimationWidget.staggeredDotsWave(
              color: AppTheme.crimson,
              size: 36,
            ),
            if (message != null) ...[
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: Text(
                  message!,
                  key: ValueKey(message),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.muted,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
