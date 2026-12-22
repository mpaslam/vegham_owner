import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

/// Shared branding header for authentication screens matching the dark VEGHAM DELIVERY aesthetic.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: VeghamBrandLogo()),
        const SizedBox(height: AppConstants.paddingXl),
        Text(
          title,
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

/// Reusable VEGHAM DELIVERY brand mark with dual green leaves.
class VeghamBrandLogo extends StatelessWidget {
  const VeghamBrandLogo({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 30.0 : 42.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.all(compact ? 8 : 10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.24),
                Colors.transparent,
              ],
            ),
          ),
          child: Icon(
            Icons.eco_rounded,
            color: AppColors.primaryLight,
            size: iconSize,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'VEGHAM',
          style: TextStyle(
            fontSize: compact ? 18 : 26,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            color: AppColors.textPrimary,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'DELIVERY',
          style: TextStyle(
            fontSize: compact ? 10 : 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 3.4,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
