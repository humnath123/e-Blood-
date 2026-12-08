import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class SplashOnboardingScreen extends StatefulWidget {
  final VoidCallback onFinish;

  const SplashOnboardingScreen({super.key, required this.onFinish});

  @override
  State<SplashOnboardingScreen> createState() => _SplashOnboardingScreenState();
}

class _SplashOnboardingScreenState extends State<SplashOnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _controller = PageController();
  late final AnimationController _ekgCtrl;
  int _pageIndex = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      icon: Icons.favorite_rounded,
      tag: 'LIVE NETWORK',
      title: 'Every Drop Saves a Life',
      subtitle:
          'Check live blood units across verified hospitals and blood banks throughout Nepal in seconds.',
    ),
    _OnboardingSlide(
      icon: Icons.emergency_share_rounded,
      tag: 'RAPID RESPONSE',
      title: 'Instant SOS & Donor Matching',
      subtitle:
          'Broadcast emergency blood requests to compatible donors nearby with real-time cold-chain delivery tracking.',
    ),
    _OnboardingSlide(
      icon: Icons.verified_rounded,
      tag: 'DONOR CARE',
      title: 'Digital ID, Certificates & Rewards',
      subtitle:
          'Carry your QR Donor Card, track donation eligibility, join local blood drives, and download verified certificates.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ekgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _ekgCtrl.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    await context.read<AuthState>().markOnboardingSeen();
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _pageIndex == _slides.length - 1;
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      BrandLogo(size: 42),
                      SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'eBlood',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                              letterSpacing: -0.3,
                            ),
                          ),
                          Text(
                            'Find Blood. Save Lives.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _complete,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _pageIndex = i),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (index == 0)
                          const AnimatedLogo(size: 92)
                        else
                          TweenAnimationBuilder<double>(
                            key: ValueKey('hero_$index'),
                            tween: Tween(begin: 0.88, end: 1.0),
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.elasticOut,
                            builder: (context, scale, child) =>
                                Transform.scale(scale: scale, child: child),
                            child: Container(
                              width: 116,
                              height: 116,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppTheme.navy,
                                    AppTheme.navyElevated,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(32),
                                boxShadow: AppTheme.cardShadow,
                              ),
                              child: Icon(
                                slide.icon,
                                size: 54,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),
                        AnimatedStaggerEntrance(
                          key: ValueKey('tag_$index'),
                          index: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.crimsonLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const PulseBeacon(size: 7),
                                const SizedBox(width: 6),
                                Text(
                                  slide.tag,
                                  style: const TextStyle(
                                    color: AppTheme.crimson,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        AnimatedStaggerEntrance(
                          key: ValueKey('title_$index'),
                          index: 1,
                          child: Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        AnimatedStaggerEntrance(
                          key: ValueKey('sub_$index'),
                          index: 2,
                          child: Text(
                            slide.subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14.5,
                              height: 1.55,
                              color: AppTheme.muted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 34,
                          width: 200,
                          child: AnimatedBuilder(
                            animation: _ekgCtrl,
                            builder: (context, _) => CustomPaint(
                              painter: _EkgPainter(progress: _ekgCtrl.value),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _slides.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _pageIndex == i ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _pageIndex == i
                        ? AppTheme.crimson
                        : AppTheme.crimson.withAlpha(45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: AppButton(
                label: isLast ? 'Get Started' : 'Continue',
                icon: isLast
                    ? Icons.arrow_forward_rounded
                    : Icons.chevron_right_rounded,
                onPressed: () {
                  if (isLast) {
                    _complete();
                  } else {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EkgPainter extends CustomPainter {
  final double progress;

  const _EkgPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()
      ..color = AppTheme.crimson.withAlpha(45)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final pulsePaint = Paint()
      ..color = AppTheme.crimson
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final h = size.height / 2;
    final w = size.width;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(w * 0.25, h)
      ..lineTo(w * 0.34, h - 7)
      ..lineTo(w * 0.42, h + 9)
      ..lineTo(w * 0.50, h - 14)
      ..lineTo(w * 0.58, h + 12)
      ..lineTo(w * 0.66, h)
      ..lineTo(w, h);

    canvas.drawPath(path, basePaint);

    for (final metric in path.computeMetrics()) {
      final len = metric.length;
      final segLen = len * 0.28;
      final start = (progress * (len + segLen)) - segLen;
      final s = start.clamp(0.0, len);
      final e = (start + segLen).clamp(0.0, len);
      if (e > s) {
        canvas.drawPath(metric.extractPath(s, e), pulsePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EkgPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _OnboardingSlide {
  final IconData icon;
  final String tag;
  final String title;
  final String subtitle;

  const _OnboardingSlide({
    required this.icon,
    required this.tag,
    required this.title,
    required this.subtitle,
  });
}
