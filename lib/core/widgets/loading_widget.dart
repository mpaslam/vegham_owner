import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import 'shimmer_skeleton.dart';

/// Reusable shimmer skeleton loading state replacing spinner-based loaders.
class LoadingWidget extends StatelessWidget {
  const LoadingWidget({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.paddingMd),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (message != null && message!.isNotEmpty) ...[
                  const ShimmerBox(width: 160, height: 16),
                  const SizedBox(height: AppConstants.paddingMd),
                ],
                for (var i = 0; i < 3; i++) ...[
                  Container(
                    padding: const EdgeInsets.all(AppConstants.paddingMd),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusLg,
                      ),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        ShimmerBox(
                          width: 52,
                          height: 52,
                          radius: AppConstants.radiusMd,
                        ),
                        SizedBox(width: AppConstants.paddingMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShimmerBox(width: 160, height: 16),
                              SizedBox(height: 8),
                              ShimmerBox(width: 110, height: 12),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < 2) const SizedBox(height: AppConstants.paddingSm),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
