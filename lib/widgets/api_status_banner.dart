import 'package:flutter/material.dart';

import '../style/style.dart';

class ApiStatusBanner extends StatelessWidget {
  final bool isLoading;
  final String? error;

  const ApiStatusBanner({
    super.key,
    required this.isLoading,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.lightRed,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.red.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.cloud_off_outlined, color: AppColors.red),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Cannot connect to the MoneyMate server. Start MySQL and the '
                'backend API, then restart the app.\n$error',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 16),
        child: LinearProgressIndicator(),
      );
    }

    return const SizedBox.shrink();
  }
}
