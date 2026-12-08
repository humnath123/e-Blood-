import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import '../theme/app_theme.dart';

/// Smooth animated loading indicator powered by loading_animation_widget.
class LoadingIndicator extends StatelessWidget {
  final String? label;
  final double size;
  final Color color;

  const LoadingIndicator({
    super.key,
    this.label,
    this.size = 38,
    this.color = AppTheme.crimson,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LoadingAnimationWidget.threeArchedCircle(
              color: color,
              size: size,
            ),
            if (label != null) ...[
              const SizedBox(height: 12),
              Text(
                label!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
