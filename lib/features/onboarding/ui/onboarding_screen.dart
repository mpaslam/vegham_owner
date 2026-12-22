import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/widgets/auth_brand_header.dart';

/// First-launch onboarding experience matching the VEGHAM DELIVERY 3-slide mockup.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isNavigating = false;
  bool _imagesPrecached = false;

  static const List<String> _backgrounds = [
    'assets/images/onboarding/onboarding_1.jpg',
    'assets/images/onboarding/onboarding_2.jpg',
    'assets/images/onboarding/onboarding_3.jpg',
  ];

  bool get _isLastPage => _currentPage == _backgrounds.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_imagesPrecached) {
      _imagesPrecached = true;
      for (final asset in _backgrounds) {
        precacheImage(AssetImage(asset), context);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding({required String targetRoute}) async {
    if (_isNavigating) return;
    setState(() => _isNavigating = true);

    await context.read<TokenStorage>().setOnboardingSeen();
    if (!mounted) return;
    context.go(targetRoute);
  }

  void _onNextPressed() {
    if (_isLastPage) {
      _completeOnboarding(targetRoute: AppRoutes.login);
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: SizedBox.expand(
              key: ValueKey<String>(_backgrounds[_currentPage]),
              child: Image.asset(
                _backgrounds[_currentPage],
                fit: BoxFit.cover,
                alignment: _currentPage == 2
                    ? Alignment.topCenter
                    : Alignment.center,
              ),
            ),
          ),
          _OnboardingScrim(pageIndex: _currentPage),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    // Subtle Skip pill in top-right on slides 1 & 2
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.paddingLg,
                        AppConstants.paddingSm,
                        AppConstants.paddingLg,
                        0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AnimatedOpacity(
                            opacity: _isLastPage ? 0 : 1,
                            duration: const Duration(milliseconds: 200),
                            child: IgnorePointer(
                              ignoring: _isLastPage || _isNavigating,
                              child: TextButton(
                                onPressed: () => _completeOnboarding(
                                  targetRoute: AppRoutes.login,
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  backgroundColor:
                                      Colors.black.withValues(alpha: 0.35),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                    side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.14),
                                    ),
                                  ),
                                ),
                                child: const Text(
                                  'Skip',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                        },
                        children: const [
                          _SlideOne(),
                          _SlideTwo(),
                          _SlideThree(),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.paddingLg,
                        AppConstants.paddingSm,
                        AppConstants.paddingLg,
                        AppConstants.paddingLg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              _backgrounds.length,
                              (index) =>
                                  _PageDot(isActive: index == _currentPage),
                            ),
                          ),
                          const SizedBox(height: AppConstants.paddingMd + 2),
                          _PillActionButton(
                            label: _isLastPage ? 'Get Started' : 'Next',
                            isLoading: _isNavigating,
                            onPressed: _onNextPressed,
                          ),
                          if (_isLastPage) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'New partner?',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _isNavigating
                                      ? null
                                      : () => _completeOnboarding(
                                          targetRoute: AppRoutes.register,
                                        ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Create Owner Account',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else
                            const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide 1: VEGHAM DELIVERY logo + "Grow Your Business / Deliver Freshness" over the fresh crate image.
class _SlideOne extends StatelessWidget {
  const _SlideOne();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.paddingLg),
      child: Column(
        children: [
          const SizedBox(height: AppConstants.paddingLg),
          const VeghamBrandLogo(),
          const SizedBox(height: AppConstants.paddingLg),
          Text(
            'Grow Your Business',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
              fontSize: 21,
            ),
          ),
          const SizedBox(height: 2),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: textTheme.titleLarge?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              children: const [
                TextSpan(text: 'Deliver '),
                TextSpan(
                  text: 'Freshness',
                  style: TextStyle(
                    color: AppColors.primaryLight,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: 110,
            height: 2.5,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Colors.transparent,
                  AppColors.primary,
                  AppColors.primaryLight,
                  Colors.transparent,
                ],
              ),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

/// Slide 2: Feature badges + mini phone preview + "A Complete Grocery Solution".
class _SlideTwo extends StatelessWidget {
  const _SlideTwo();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.paddingLg),
      child: Column(
        children: [
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    _FeatureBadge(
                      icon: Icons.bolt_rounded,
                      label: 'Fast\nDelivery',
                    ),
                    SizedBox(height: 18),
                    _FeatureBadge(
                      icon: Icons.verified_user_outlined,
                      label: 'Secure &\nReliable',
                    ),
                    SizedBox(height: 18),
                    _FeatureBadge(
                      icon: Icons.storefront_outlined,
                      label: 'Support\nLocal Shops',
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.paddingMd),
              const Expanded(
                flex: 6,
                child: _MiniPhonePreview(),
              ),
            ],
          ),
          const Spacer(),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.2,
                color: AppColors.textPrimary,
              ),
              children: const [
                TextSpan(text: 'A Complete\n'),
                TextSpan(
                  text: 'Grocery Solution',
                  style: TextStyle(color: AppColors.primaryLight),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.paddingSm),
          Text(
            'Fresh products, better prices,\ndirect from local shops.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppConstants.paddingMd),
        ],
      ),
    );
  }
}

/// Slide 3: Smiling owner photo + glowing green check circle + "Ready to Go!".
class _SlideThree extends StatelessWidget {
  const _SlideThree();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.paddingLg),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryLight, AppColors.secondary],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.45),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 40,
            ),
          ),
          const SizedBox(height: AppConstants.paddingMd + 4),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
              children: const [
                TextSpan(text: 'Ready to '),
                TextSpan(
                  text: 'Go!',
                  style: TextStyle(color: AppColors.primaryLight),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.paddingSm),
          Text(
            'Start managing your shop\nand growing your business.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppConstants.paddingMd),
        ],
      ),
    );
  }
}

class _FeatureBadge extends StatelessWidget {
  const _FeatureBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primarySoft.withValues(alpha: 0.9),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.22),
                blurRadius: 14,
              ),
            ],
          ),
          child: Icon(icon, color: AppColors.primaryLight, size: 22),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
      ],
    );
  }
}

class _MiniPhonePreview extends StatelessWidget {
  const _MiniPhonePreview();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -4 * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1410).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.18),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const VeghamBrandLogo(compact: true),
            const SizedBox(height: 12),
            const _MiniProductPreviewCard(
              title: 'Fresh Vegetables',
              subtitle: 'Farm direct daily',
              icon: Icons.eco_rounded,
            ),
            const SizedBox(height: 8),
            const _MiniProductPreviewCard(
              title: 'Fresh Fruits',
              subtitle: 'Handpicked quality',
              icon: Icons.local_grocery_store_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniProductPreviewCard extends StatelessWidget {
  const _MiniProductPreviewCard({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF153821), Color(0xFF102417)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Shop Now',
                    style: TextStyle(
                      color: AppColors.onPrimary,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primaryLight, size: 18),
          ),
        ],
      ),
    );
  }
}

class _PillActionButton extends StatelessWidget {
  const _PillActionButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryLight, AppColors.primary],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: isLoading
                ? const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.onPrimary,
                        ),
                      ),
                    ),
                  )
                : Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          color: AppColors.onPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Align(
                        alignment: Alignment.centerRight,
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.onPrimary,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _PageDot extends StatelessWidget {
  const _PageDot({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive ? AppColors.primary : Colors.white.withValues(alpha: 0.28),
      ),
    );
  }
}

class _OnboardingScrim extends StatelessWidget {
  const _OnboardingScrim({required this.pageIndex});

  final int pageIndex;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: pageIndex == 1
                ? [
                    AppColors.background.withValues(alpha: 0.78),
                    AppColors.background.withValues(alpha: 0.65),
                    AppColors.background.withValues(alpha: 0.92),
                    AppColors.background,
                  ]
                : [
                    Colors.black.withValues(alpha: 0.42),
                    Colors.black.withValues(alpha: 0.12),
                    AppColors.background.withValues(alpha: 0.85),
                    AppColors.background.withValues(alpha: 0.98),
                  ],
            stops: const [0.0, 0.4, 0.72, 1.0],
          ),
        ),
      ),
    );
  }
}
