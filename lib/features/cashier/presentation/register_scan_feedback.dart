import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_surfaces.dart';

class RegisterScanFeedback extends StatelessWidget {
  const RegisterScanFeedback({
    super.key,
    required this.message,
    required this.added,
    this.details,
    this.onAddProduct,
  });

  final String message;
  final bool added;
  final String? details;
  final VoidCallback? onAddProduct;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final color = added ? AppColors.success : AppColors.danger;
    return Semantics(
      liveRegion: true,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.xs,
          children: [
            Row(
              spacing: AppSpace.sm,
              children: [
                Icon(
                  added ? Icons.check_circle_outline : Icons.error_outline,
                  color: color,
                ),
                Expanded(
                  child: Text(
                    message,
                    style: AppType.row.copyWith(color: color),
                  ),
                ),
              ],
            ),
            if (details case final description?)
              Text(description, style: AppType.secondary),
            if (onAddProduct != null)
              AppButton(
                label: l10n.searchAddProduct,
                kind: AppButtonKind.secondary,
                onPressed: onAddProduct,
              ),
          ],
        ),
      ),
    );
  }
}
