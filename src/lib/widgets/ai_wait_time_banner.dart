import 'package:flutter/material.dart';

import '../services/gemini_wait_time_service.dart';
import '../theme/takoq_theme.dart';

class AiWaitTimeBanner extends StatelessWidget {
  const AiWaitTimeBanner({
    super.key,
    required this.estimate,
    required this.preparingCount,
    this.isLoading = false,
  });

  final WaitTimeEstimate estimate;
  final int preparingCount;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 420;

        final icon = Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: TakoQColors.primaryGreen,
            borderRadius: BorderRadius.circular(TakoQRadii.button),
          ),
          child: const Icon(
            Icons.auto_awesome,
            color: TakoQColors.surfaceWhite,
            size: 20,
          ),
        );

        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'AI Smart Queue Estimate',
              style: TextStyle(
                color: TakoQColors.primaryGreen,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              isLoading
                  ? 'Updating estimate...'
                  : 'Estimated wait time: ${estimate.label}.',
              style: const TextStyle(
                color: TakoQColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Preparing orders: $preparingCount',
              style: const TextStyle(
                color: TakoQColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              estimate.isLive
                  ? 'Updated via Gemini AI'
                  : 'Using standard estimate (AI unavailable)',
              style: const TextStyle(
                color: TakoQColors.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        );

        final status = Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: TakoQColors.surfaceWhite,
            borderRadius: BorderRadius.circular(TakoQRadii.pill),
          ),
          child: Text(
            estimate.isLive ? 'LIVE' : 'STANDARD',
            style: const TextStyle(
              color: TakoQColors.primaryGreen,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        );

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: TakoQColors.bannerMint,
            borderRadius: BorderRadius.circular(TakoQRadii.card),
          ),
          child: isNarrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    icon,
                    const SizedBox(height: 12),
                    details,
                    const SizedBox(height: 10),
                    status,
                  ],
                )
              : Row(
                  children: [
                    icon,
                    const SizedBox(width: 14),
                    Expanded(child: details),
                    const SizedBox(width: 8),
                    status,
                  ],
                ),
        );
      },
    );
  }
}
