import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../utils/app_error_handler.dart';

/// Reusable error state widget that avoids exposing raw technical errors
/// and provides an optional retry button.
class AppErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;
  final EdgeInsetsGeometry padding;

  const AppErrorView({
    super.key,
    required this.error,
    this.onRetry,
    this.padding = const EdgeInsets.all(24),
  });

  @override
  Widget build(BuildContext context) {
    final isBn = Localizations.maybeLocaleOf(context)?.languageCode == 'bn';
    final message = AppErrorHandler.getMessage(error, context: context);

    return Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18, color: AppColors.primary),
                label: Text(
                  isBn ? 'আবার চেষ্টা করুন' : 'Try Again',
                  style: const TextStyle(color: AppColors.primary),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
