import 'package:flutter/material.dart';

import 'app_theme.dart';
import '../config/app_config.dart';
import '../models/app_models.dart';

enum AppButtonVariant { primary, navy, outline, softRed }

class AppButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final AppButtonVariant variant;
  final bool fullWidth;
  final double height;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.variant = AppButtonVariant.primary,
    this.fullWidth = true,
    this.height = 48,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = !widget.loading && widget.onPressed != null;
    final bg = switch (widget.variant) {
      AppButtonVariant.primary => AppTheme.crimson,
      AppButtonVariant.navy => AppTheme.navy,
      AppButtonVariant.outline => isDark ? AppTheme.darkElevated : Colors.white,
      AppButtonVariant.softRed =>
        isDark ? AppTheme.crimson.withAlpha(45) : AppTheme.crimsonLight,
    };
    final fg = switch (widget.variant) {
      AppButtonVariant.primary => Colors.white,
      AppButtonVariant.navy => Colors.white,
      AppButtonVariant.outline => isDark ? Colors.white : AppTheme.navy,
      AppButtonVariant.softRed =>
        isDark ? const Color(0xFFFF8080) : AppTheme.crimson,
    };

    final child = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: widget.loading
          ? SizedBox(
              key: const ValueKey('loading'),
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
            )
          : Row(
              key: ValueKey('label_${widget.label}'),
              mainAxisSize: widget.fullWidth
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 19, color: fg),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
    );

    return AnimatedScale(
      scale: (_pressed && enabled) ? 0.965 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: widget.fullWidth ? double.infinity : null,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          boxShadow: (enabled && widget.variant == AppButtonVariant.primary)
              ? AppTheme.royalShadow
              : null,
        ),
        child: Material(
          color: widget.onPressed == null && !widget.loading
              ? bg.withAlpha(140)
              : bg,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            onHighlightChanged: (v) {
              if (enabled && mounted) setState(() => _pressed = v);
            },
            onTap: enabled ? widget.onPressed : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: widget.variant == AppButtonVariant.outline
                    ? Border.all(
                        color: isDark ? AppTheme.darkBorder : AppTheme.border,
                        width: 1.2,
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class AppTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helperText;
  final IconData? prefixIcon;
  final bool isPassword;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final TextInputAction? textInputAction;
  final void Function(String)? onSubmitted;
  final void Function(String)? onChanged;
  final AutovalidateMode? autovalidateMode;

  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.helperText,
    this.prefixIcon,
    this.isPassword = false,
    this.keyboardType,
    this.validator,
    this.maxLines = 1,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.autovalidateMode,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: widget.isPassword ? _obscure : false,
      keyboardType: widget.keyboardType,
      maxLines: widget.isPassword ? 1 : widget.maxLines,
      validator: widget.validator,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
      autovalidateMode: widget.autovalidateMode,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        helperText: widget.helperText,
        prefixIcon: widget.prefixIcon != null
            ? Icon(widget.prefixIcon, size: 20, color: AppTheme.muted)
            : null,
        suffixIcon: widget.isPassword
            ? IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppTheme.muted,
                ),
              )
            : null,
      ),
    );
  }
}

class DashboardCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool darkNavy;
  final bool softRed;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double radius;

  const DashboardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.darkNavy = false,
    this.softRed = false,
    this.borderColor,
    this.onTap,
    this.radius = AppTheme.radiusLg,
  });

  @override
  State<DashboardCard> createState() => _DashboardCardState();
}

class _DashboardCardState extends State<DashboardCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultBg = widget.softRed
        ? (isDark ? AppTheme.crimson.withAlpha(35) : AppTheme.crimsonLight)
        : (isDark ? AppTheme.darkSurface : AppTheme.surface);
    final defaultBorder = widget.softRed
        ? AppTheme.crimson.withAlpha(80)
        : (isDark ? AppTheme.darkBorder : AppTheme.border);

    final decoration = BoxDecoration(
      color: widget.darkNavy ? AppTheme.navy : defaultBg,
      borderRadius: BorderRadius.circular(widget.radius),
      border: Border.all(
        color:
            widget.borderColor ??
            (widget.darkNavy ? AppTheme.navyElevated : defaultBorder),
      ),
      boxShadow: widget.darkNavy
          ? const [
              BoxShadow(
                color: Color(0x26101B2D),
                blurRadius: 22,
                offset: Offset(0, 10),
              ),
            ]
          : (isDark ? const [] : AppTheme.cardShadow),
    );

    if (widget.onTap == null) {
      return Container(
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(widget.radius),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      );
    }

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Container(
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(widget.radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(widget.radius),
            onHighlightChanged: (v) {
              if (mounted) setState(() => _pressed = v);
            },
            onTap: widget.onTap,
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
  final String? subtitle;
  final VoidCallback? onTap;

  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.accentColor = AppTheme.crimson,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DashboardCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: accentColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? const Color(0xFF94A3B8) : AppTheme.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.7, end: 1.0),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            builder: (context, s, child) => Transform.scale(
              scale: s,
              alignment: Alignment.centerLeft,
              child: child,
            ),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppTheme.navy,
              ),
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty)
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? const Color(0xFF94A3B8) : AppTheme.muted,
              ),
            ),
        ],
      ),
    );
  }
}

class BloodGroupCard extends StatelessWidget {
  final String bloodGroup;
  final int units;
  final int lowThreshold;
  final String? subtitle;
  final VoidCallback? onTap;

  const BloodGroupCard({
    super.key,
    required this.bloodGroup,
    required this.units,
    this.lowThreshold = 5,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLow = units <= lowThreshold;
    final ratio = (units / 25).clamp(0.08, 1.0);
    return DashboardCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: isLow ? AppTheme.danger.withAlpha(90) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BloodGroupBadge(bloodGroup: bloodGroup),
              const Spacer(),
              Icon(
                Icons.water_drop_rounded,
                size: 18,
                color: isLow ? AppTheme.danger : AppTheme.crimson,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$units units',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: isLow
                  ? AppTheme.danger
                  : (isDark ? Colors.white : AppTheme.navy),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: const TextStyle(fontSize: 11.5, color: AppTheme.muted),
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: isDark ? AppTheme.darkElevated : AppTheme.ivory,
              color: isLow ? AppTheme.danger : AppTheme.success,
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationTile extends StatelessWidget {
  final NotificationItem notification;
  final VoidCallback? onMarkRead;
  final VoidCallback? onDelete;

  const NotificationTile({
    super.key,
    required this.notification,
    this.onMarkRead,
    this.onDelete,
  });

  IconData _iconFor(String type) {
    final t = type.toUpperCase();
    if (t.contains('EMERG') || t.contains('SOS') || t.contains('ALERT')) {
      return Icons.emergency_rounded;
    }
    if (t.contains('TRANS') || t.contains('DELIV')) {
      return Icons.local_shipping_rounded;
    }
    if (t.contains('CAMP') || t.contains('EVENT')) {
      return Icons.campaign_rounded;
    }
    return Icons.notifications_active_rounded;
  }

  Color _colorFor(String type) {
    final t = type.toUpperCase();
    if (t.contains('EMERG') || t.contains('SOS') || t.contains('ALERT')) {
      return AppTheme.crimson;
    }
    if (t.contains('TRANS') || t.contains('DELIV')) {
      return AppTheme.info;
    }
    if (t.contains('CAMP') || t.contains('EVENT')) {
      return AppTheme.success;
    }
    return AppTheme.navy;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _colorFor(notification.type);
    return DashboardCard(
      padding: const EdgeInsets.all(14),
      borderColor: notification.isRead ? null : accent.withAlpha(110),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withAlpha(22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_iconFor(notification.type), color: accent, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        notification.title,
                        style: TextStyle(
                          fontWeight: notification.isRead
                              ? FontWeight.w600
                              : FontWeight.w800,
                          fontSize: 14.5,
                          color: isDark ? Colors.white : AppTheme.ink,
                        ),
                      ),
                    ),
                    if (!notification.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppTheme.crimson,
                          shape: BoxShape.circle,
                        ),
                      ),
                    if (onDelete != null) ...[
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: onDelete,
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  notification.body,
                  style: const TextStyle(color: AppTheme.muted, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withAlpha(20),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        notification.type,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (notification.createdAt != null)
                      Text(
                        notification.createdAt!.split('T').first,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.muted,
                        ),
                      ),
                    const Spacer(),
                    if (!notification.isRead && onMarkRead != null)
                      TextButton(
                        onPressed: onMarkRead,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 0,
                          ),
                          minimumSize: const Size(0, 28),
                        ),
                        child: const Text('Mark read'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AppBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavigationDestination> destinations;

  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? AppTheme.darkBorder : AppTheme.border,
          ),
        ),
        boxShadow: isDark
            ? const []
            : const [
                BoxShadow(
                  color: Color(0x0A101B2D),
                  blurRadius: 16,
                  offset: Offset(0, -4),
                ),
              ],
      ),
      child: NavigationBar(
        height: 68,
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        destinations: destinations,
      ),
    );
  }
}

class BrandLogo extends StatelessWidget {
  final double size;
  final bool showBorder;

  const BrandLogo({super.key, this.size = 56, this.showBorder = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: showBorder
            ? Border.all(color: AppTheme.border, width: 1.4)
            : null,
        boxShadow: AppTheme.cardShadow,
      ),
      child: Image.asset(
        'assets/images/eblood-logo.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Icon(
          Icons.bloodtype_rounded,
          color: AppTheme.crimson,
          size: size * 0.58,
        ),
      ),
    );
  }
}

class HeartbeatLogo extends StatefulWidget {
  final double size;

  const HeartbeatLogo({super.key, this.size = 92});

  @override
  State<HeartbeatLogo> createState() => _HeartbeatLogoState();
}

class _HeartbeatLogoState extends State<HeartbeatLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.09), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 1.09, end: 0.98), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 0.98, end: 1.05), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.05, end: 1.0), weight: 25),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final ringAlpha = (110 * (1.1 - _scale.value)).clamp(15, 90).toInt();
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: widget.size * 1.32,
              height: widget.size * 1.32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.crimson.withAlpha(ringAlpha),
              ),
            ),
            Transform.scale(
              scale: _scale.value,
              child: BrandLogo(size: widget.size),
            ),
          ],
        );
      },
    );
  }
}

class AnimatedStaggerEntrance extends StatelessWidget {
  final int index;
  final Widget child;
  const AnimatedStaggerEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 60)),
      curve: Curves.easeOutCubic,
      builder: (context, val, childWidget) {
        return Opacity(
          opacity: val,
          child: Transform.translate(
            offset: Offset(0, 15 * (1 - val)),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}

class PulseBeacon extends StatefulWidget {
  final Color color;
  final double size;
  const PulseBeacon({super.key, this.color = AppTheme.crimson, this.size = 10});

  @override
  State<PulseBeacon> createState() => _PulseBeaconState();
}

class _PulseBeaconState extends State<PulseBeacon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withAlpha(120),
                blurRadius: 4 + (_ctrl.value * 6),
                spreadRadius: _ctrl.value * 4,
              ),
            ],
          ),
        );
      },
    );
  }
}

class ShimmerLoadingList extends StatefulWidget {
  final int itemCount;
  final double cardHeight;

  const ShimmerLoadingList({
    super.key,
    this.itemCount = 4,
    this.cardHeight = 92,
  });

  @override
  State<ShimmerLoadingList> createState() => _ShimmerLoadingListState();
}

class _ShimmerLoadingListState extends State<ShimmerLoadingList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final shimmerColor = Color.lerp(
          isDark ? AppTheme.darkElevated : const Color(0xFFE2E8F0),
          isDark ? AppTheme.darkBorder : const Color(0xFFF1F5F9),
          (_ctrl.value * 2 - 1).abs(),
        )!;
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.itemCount,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) => DashboardCard(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              height: widget.cardHeight - 32,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: shimmerColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 14,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: shimmerColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 11,
                          width: 160,
                          decoration: BoxDecoration(
                            color: shimmerColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class LoadingWidget extends StatelessWidget {
  final String? message;
  final bool shimmer;

  const LoadingWidget({super.key, this.message, this.shimmer = false});

  @override
  Widget build(BuildContext context) {
    if (shimmer) {
      return const ShimmerLoadingList();
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const HeartbeatLogo(size: 64),
            if (message != null) ...[
              const SizedBox(height: 18),
              Text(
                message!,
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AppLoadingView extends StatelessWidget {
  final String? message;
  final bool shimmer;

  const AppLoadingView({super.key, this.message, this.shimmer = false});

  @override
  Widget build(BuildContext context) =>
      LoadingWidget(message: message, shimmer: shimmer);
}

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: DashboardCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.crimson.withAlpha(45)
                      : AppTheme.crimsonLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: AppTheme.crimson, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppTheme.navy,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: AppTheme.muted, fontSize: 12.5),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 14),
                AppButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  fullWidth: false,
                  height: 40,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AppEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => EmptyStateWidget(
    icon: icon,
    title: title,
    subtitle: subtitle,
    actionLabel: actionLabel,
    onAction: onAction,
  );
}

class BloodGroupBadge extends StatelessWidget {
  final String bloodGroup;
  final bool large;

  const BloodGroupBadge({
    super.key,
    required this.bloodGroup,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 15 : 11,
        vertical: large ? 9 : 6,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.crimson.withAlpha(45) : AppTheme.crimsonLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.crimson.withAlpha(85)),
      ),
      child: Text(
        bloodGroup,
        style: TextStyle(
          color: isDark ? const Color(0xFFFF8080) : AppTheme.crimson,
          fontWeight: FontWeight.w800,
          fontSize: large ? 18 : 13.5,
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  Color _colorFor(String s) {
    final up = s.toUpperCase();
    if (up.contains('APPROV') ||
        up.contains('VERIF') ||
        up.contains('COMPLET') ||
        up.contains('DELIVER') ||
        up.contains('PUBLISH') ||
        up.contains('AVAIL') ||
        up.contains('CLEAR') ||
        up == 'ACTIVE' ||
        up == 'CLAIMED' ||
        up == 'ACCEPTED' ||
        up == 'RECEIVED' ||
        up == 'SENT') {
      return AppTheme.success;
    }
    if (up.contains('REJECT') ||
        up.contains('FAIL') ||
        up.contains('CANCEL') ||
        up.contains('REVOK') ||
        up.contains('SUSPEND') ||
        up.contains('EXPIRED') ||
        up.contains('DISCARD') ||
        up.contains('DEFER') ||
        up.contains('BREACH') ||
        up.contains('CRITIC')) {
      return AppTheme.danger;
    }
    if (up.contains('PEND') ||
        up.contains('UNVERIF') ||
        up.contains('SEARCH') ||
        up.contains('QUARANT') ||
        up.contains('TEST') ||
        up.contains('ASSIGN') ||
        up.contains('ON_THE_WAY') ||
        up.contains('PICKED_UP')) {
      return AppTheme.warning;
    }
    return AppTheme.info;
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(26),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class AppBloodGroupStockTiles extends StatelessWidget {
  final Map<String, int> groupUnits;

  const AppBloodGroupStockTiles({super.key, required this.groupUnits});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 106,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: AppConfig.bloodGroups.length,
          itemBuilder: (context, index) {
            final group = AppConfig.bloodGroups[index];
            final count = groupUnits[group] ?? 0;
            final isLow = count < 5;
            return Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isLow ? AppTheme.danger.withAlpha(20) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isLow ? AppTheme.danger : AppTheme.border,
                  width: isLow ? 1.5 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: BloodGroupBadge(bloodGroup: group),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$count Units',
                      maxLines: 1,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: isLow ? AppTheme.danger : AppTheme.navy,
                      ),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isLow ? 'LOW STOCK' : 'IN STOCK',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: isLow ? AppTheme.danger : AppTheme.success,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppTheme.navy,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class AppErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const AppErrorBanner({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.danger.withAlpha(isDark ? 34 : 18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.danger.withAlpha(80)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isDark ? const Color(0xFFE2E8F0) : AppTheme.ink,
                fontSize: 13,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class SuccessAnimationDialog extends StatefulWidget {
  final String title;
  final String message;
  final String buttonLabel;

  const SuccessAnimationDialog({
    super.key,
    required this.title,
    required this.message,
    this.buttonLabel = 'Done',
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    String? message,
    String? subtitle,
    String buttonLabel = 'Done',
  }) {
    final text = message ?? subtitle ?? '';
    return showDialog<void>(
      context: context,
      builder: (_) => SuccessAnimationDialog(
        title: title,
        message: text,
        buttonLabel: buttonLabel,
      ),
    );
  }

  @override
  State<SuccessAnimationDialog> createState() => _SuccessAnimationDialogState();
}

class _SuccessAnimationDialogState extends State<SuccessAnimationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..forward();
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ScaleTransition(
            scale: _scale,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppTheme.success.withAlpha(24),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 48,
                color: AppTheme.success,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppTheme.navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, color: AppTheme.muted),
          ),
          const SizedBox(height: 20),
          AppButton(
            label: widget.buttonLabel,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class BloodInventoryChart extends StatelessWidget {
  final Map<String, int> groupUnits;
  final int lowThreshold;

  const BloodInventoryChart({
    super.key,
    required this.groupUnits,
    this.lowThreshold = 5,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final entries = groupUnits.entries.toList();
    final maxVal = entries.fold<int>(
      10,
      (prev, e) => e.value > prev ? e.value : prev,
    );

    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: entries.map((entry) {
          final isLow = entry.value <= lowThreshold;
          final fraction = (entry.value / maxVal).clamp(0.06, 1.0);
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${entry.value}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isLow
                          ? AppTheme.danger
                          : (isDark ? Colors.white : AppTheme.navy),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        width: 24,
                        height: 105 * fraction,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: isLow
                                ? [AppTheme.danger, AppTheme.crimson]
                                : [AppTheme.navy, AppTheme.navyElevated],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    entry.key,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Deterministic vector QR-pattern renderer requiring zero external dependencies.
class CustomQrMatrixWidget extends StatelessWidget {
  final String payload;
  final double size;
  final Color foreground;
  final Color background;

  const CustomQrMatrixWidget({
    super.key,
    required this.payload,
    this.size = 112,
    this.foreground = AppTheme.navy,
    this.background = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: CustomPaint(
        painter: _QrMatrixPainter(payload: payload, color: foreground),
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  final String payload;
  final Color color;
  _QrMatrixPainter({required this.payload, required this.color});

  static const int _grid = 21;

  bool _isFinder(int r, int c) {
    final inTL = r < 7 && c < 7;
    final inTR = r < 7 && c >= _grid - 7;
    final inBL = r >= _grid - 7 && c < 7;
    return inTL || inTR || inBL;
  }

  bool _finderModule(int lr, int lc) {
    if (lr == 0 || lr == 6 || lc == 0 || lc == 6) return true;
    if (lr >= 2 && lr <= 4 && lc >= 2 && lc <= 4) return true;
    return false;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _grid;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final bytes = payload.codeUnits;

    for (var r = 0; r < _grid; r++) {
      for (var c = 0; c < _grid; c++) {
        bool filled = false;
        if (_isFinder(r, c)) {
          final lr = r < 7 ? r : r - (_grid - 7);
          final lc = c < 7 ? c : c - (_grid - 7);
          filled = _finderModule(lr, lc);
        } else if (r == 6 || c == 6) {
          filled = (r + c) % 2 == 0;
        } else {
          final idx = (r * 31 + c * 17) % (bytes.isEmpty ? 1 : bytes.length);
          final ch = bytes.isEmpty ? 42 : bytes[idx];
          filled =
              ((ch ^ (r * 13 + c * 7)) & 3) != 0 && ((r + c + ch) % 2 == 0);
        }
        if (filled) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                c * cell + 0.3,
                r * cell + 0.3,
                cell - 0.6,
                cell - 0.6,
              ),
              const Radius.circular(1.2),
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) =>
      oldDelegate.payload != payload || oldDelegate.color != color;
}

/// Animated AI Blood Demand Prediction comparison chart (Projected Demand vs Shelf Supply).
class ForecastComparisonChart extends StatelessWidget {
  final List<DemandForecastModel> forecasts;

  const ForecastComparisonChart({super.key, required this.forecasts});

  @override
  Widget build(BuildContext context) {
    if (forecasts.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxUnits = forecasts.fold<double>(
      10,
      (m, f) => [
        m,
        f.projectedDemand,
        f.currentSupply,
      ].reduce((a, b) => a > b ? a : b),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: forecasts.take(8).map((f) {
          final demandW = ((f.projectedDemand / maxUnits) * progress).clamp(
            0.05,
            1.0,
          );
          final supplyW = ((f.currentSupply / maxUnits) * progress).clamp(
            0.03,
            1.0,
          );
          final deficit = f.projectedDeficit > 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    BloodGroupBadge(bloodGroup: f.bloodGroup),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Demand ${f.projectedDemand.toStringAsFixed(0)} vs Shelf ${f.currentSupply.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppTheme.navy,
                        ),
                      ),
                    ),
                    StatusBadge(
                      status: deficit
                          ? 'DEFICIT ${f.projectedDeficit.toStringAsFixed(0)}'
                          : 'COVERED',
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: demandW,
                    minHeight: 6,
                    backgroundColor: isDark
                        ? AppTheme.darkElevated
                        : AppTheme.ivory,
                    color: deficit ? AppTheme.crimson : AppTheme.warning,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: supplyW,
                    minHeight: 6,
                    backgroundColor: isDark
                        ? AppTheme.darkElevated
                        : AppTheme.ivory,
                    color: AppTheme.success,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
