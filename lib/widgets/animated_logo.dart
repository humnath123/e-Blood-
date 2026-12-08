import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';

/// Animated eBlood emblem featuring concentric radar pulse waves and a subtle
/// heartbeat breathing scale animation.
class AnimatedLogo extends StatefulWidget {
  final double size;
  final bool showPulseRings;
  final Duration duration;

  const AnimatedLogo({
    super.key,
    this.size = 84,
    this.showPulseRings = true,
    this.duration = const Duration(milliseconds: 1600),
  });

  @override
  State<AnimatedLogo> createState() => _AnimatedLogoState();
}

class _AnimatedLogoState extends State<AnimatedLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _beat;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
    _beat = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 22),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 0.97), weight: 18),
      TweenSequenceItem(tween: Tween(begin: 0.97, end: 1.05), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.05, end: 1.0), weight: 40),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _pulseRing(double offset) {
    final t = (_ctrl.value + offset) % 1.0;
    final scale = 0.85 + t * 0.72;
    final alpha = ((1.0 - t) * 75).clamp(0, 75).toInt();
    return Transform.scale(
      scale: scale,
      child: Container(
        width: widget.size * 1.15,
        height: widget.size * 1.15,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppTheme.crimson.withAlpha(alpha),
            width: 2.0,
          ),
          color: AppTheme.crimson.withAlpha((alpha * 0.35).toInt()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size * 1.65,
      height: widget.size * 1.65,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              if (widget.showPulseRings) ...[
                _pulseRing(0.0),
                _pulseRing(0.5),
              ],
              Transform.scale(
                scale: _beat.value,
                child: BrandLogo(size: widget.size),
              ),
            ],
          );
        },
      ),
    );
  }
}
