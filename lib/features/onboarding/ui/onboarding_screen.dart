import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.badge,
    required this.title,
    required this.description,
    required this.primaryIcon,
    required this.topBadgeIcon,
    required this.topBadgeLabel,
    required this.bottomBadgeIcon,
    required this.bottomBadgeLabel,
    required this.highlights,
  });

  final String badge;
  final String title;
  final String description;
  final IconData primaryIcon;
  final IconData topBadgeIcon;
  final String topBadgeLabel;
  final IconData bottomBadgeIcon;
  final String bottomBadgeLabel;
  final List<String> highlights;
}

/// First-launch onboarding experience shown before [LoginScreen].
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isNavigating = false;

  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      badge: 'SHOP GROWTH',
      title: 'Grow Your Local Grocery Store',
      description:
          'Reach nearby customers in minutes by listing your fresh produce, groceries, and daily essentials on VEGHAM DELIVERY.',
      primaryIcon: Icons.storefront_rounded,
      topBadgeIcon: Icons.eco_rounded,
      topBadgeLabel: 'Fresh Produce',
      bottomBadgeIcon: Icons.local_shipping_rounded,
      bottomBadgeLabel: 'Fast Delivery',
      highlights: ['Local reach', 'Zero hassle setup'],
    ),
    _OnboardingPageData(
      badge: 'INVENTORY',
      title: 'Smart Inventory Control',
      description:
          'Add products with photos, adjust stock and prices in real time, and keep your store catalog accurate every day.',
      primaryIcon: Icons.inventory_2_rounded,
      topBadgeIcon: Icons.trending_up_rounded,
      topBadgeLabel: 'Live Stock',
      bottomBadgeIcon: Icons.check_circle_rounded,
      bottomBadgeLabel: 'Instant Sync',
      highlights: ['Quick edits', 'Category filters'],
    ),
    _OnboardingPageData(
      badge: 'OWNER PORTAL',
      title: 'Manage Everything in One Place',
      description:
          'Track your shop verification status, update store details, and run your daily operations from one unified dashboard.',
      primaryIcon: Icons.dashboard_customize_rounded,
      topBadgeIcon: Icons.verified_rounded,
      topBadgeLabel: 'Verified Shop',
      bottomBadgeIcon: Icons.bolt_rounded,
      bottomBadgeLabel: 'Real-Time',
      highlights: ['Shop insights', 'Dedicated portal'],
    ),
  ];

  bool get _isLastPage => _currentPage == _pages.length - 1;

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
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Stack(
        children: [
          const _OnboardingBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.paddingLg,
                        AppConstants.paddingMd,
                        AppConstants.paddingLg,
                        AppConstants.paddingSm,
                      ),
                      child: Row(
                        children: [
                          _MiniBrandBadge(textTheme: textTheme),
                          const Spacer(),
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
                                  foregroundColor: AppColors.textSecondary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppConstants.paddingMd,
                                    vertical: AppConstants.paddingSm,
                                  ),
                                ),
                                child: const Text(
                                  'Skip',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _pages.length,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                        },
                        itemBuilder: (context, index) {
                          return _OnboardingSlide(data: _pages[index]);
                        },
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
                              _pages.length,
                              (index) =>
                                  _PageDot(isActive: index == _currentPage),
                            ),
                          ),
                          const SizedBox(height: AppConstants.paddingLg),
                          AppButton(
                            label: _isLastPage ? 'Get Started' : 'Next',
                            icon: _isLastPage
                                ? Icons.arrow_forward_rounded
                                : Icons.chevron_right_rounded,
                            isLoading: _isNavigating,
                            onPressed: _onNextPressed,
                          ),
                          const SizedBox(height: AppConstants.paddingSm),
                          SizedBox(
                            height: 36,
                            child: _isLastPage
                                ? Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        'New partner?',
                                        style: textTheme.bodyMedium,
                                      ),
                                      TextButton(
                                        onPressed: _isNavigating
                                            ? null
                                            : () => _completeOnboarding(
                                                targetRoute: AppRoutes.register,
                                              ),
                                        child: const Text(
                                          'Create Owner Account',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Center(
                                    child: Text(
                                      'Step ${_currentPage + 1} of ${_pages.length}',
                                      style: textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                          ),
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

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.paddingLg,
            vertical: AppConstants.paddingSm,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - AppConstants.paddingMd,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _IllustrationHero(data: data),
                const SizedBox(height: AppConstants.paddingLg),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    data.badge,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.paddingMd),
                Text(
                  data.title,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: AppConstants.paddingSm),
                Text(
                  data.description,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppConstants.paddingMd),
                Wrap(
                  spacing: AppConstants.paddingSm,
                  runSpacing: AppConstants.paddingSm,
                  alignment: WrapAlignment.center,
                  children: data.highlights
                      .map((item) => _HighlightChip(label: item))
                      .toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _IllustrationHero extends StatelessWidget {
  const _IllustrationHero({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      width: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 185,
            height: 185,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.primarySoft,
                  AppColors.primarySoft.withValues(alpha: 0.25),
                ],
              ),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.14),
                width: 1.5,
              ),
            ),
          ),
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryLight,
                  AppColors.primary,
                  AppColors.secondaryLight,
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.28),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(data.primaryIcon, color: Colors.white, size: 54),
          ),
          Positioned(
            top: 16,
            right: 8,
            child: _FloatingFeaturePill(
              icon: data.topBadgeIcon,
              label: data.topBadgeLabel,
            ),
          ),
          Positioned(
            bottom: 18,
            left: 8,
            child: _FloatingFeaturePill(
              icon: data.bottomBadgeIcon,
              label: data.bottomBadgeLabel,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingFeaturePill extends StatelessWidget {
  const _FloatingFeaturePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightChip extends StatelessWidget {
  const _HighlightChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 15,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBrandBadge extends StatelessWidget {
  const _MiniBrandBadge({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryLight, AppColors.primary],
            ),
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(
            Icons.storefront_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
        const SizedBox(width: AppConstants.paddingSm),
        Text(
          AppConstants.appName,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.secondary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
      ],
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
      width: isActive ? 26 : 8,
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary : AppColors.border,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _OnboardingBackground extends StatelessWidget {
  const _OnboardingBackground();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primarySoft.withValues(alpha: 0.4),
              AppColors.background,
              AppColors.background,
            ],
            stops: const [0.0, 0.35, 1.0],
          ),
        ),
      ),
    );
  }
}
