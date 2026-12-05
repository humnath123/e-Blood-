import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum ApiResponseType { success, info, warning, error }

/// Animated banner for displaying REST API responses with slide + fade entrance.
class ApiResponseBanner extends StatelessWidget {
  final String message;
  final ApiResponseType type;
  final VoidCallback? onDismiss;

  const ApiResponseBanner({
    super.key,
    required this.message,
    this.type = ApiResponseType.info,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      ApiResponseType.success => AppTheme.success,
      ApiResponseType.warning => AppTheme.warning,
      ApiResponseType.error => AppTheme.danger,
      ApiResponseType.info => AppTheme.info,
    };
    final icon = switch (type) {
      ApiResponseType.success => Icons.check_circle_outline_rounded,
      ApiResponseType.warning => Icons.warning_amber_rounded,
      ApiResponseType.error => Icons.error_outline_rounded,
      ApiResponseType.info => Icons.info_outline_rounded,
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 8),
          child: child,
        ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: color.withAlpha(85)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                onPressed: onDismiss,
                icon: const Icon(Icons.close_rounded, size: 18),
                color: AppTheme.muted,
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }
}
