import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.trailingWidth = AppSpace.target,
    this.onTap,
  });

  static const iconBox = 40.0;
  static const titleInset = AppSpace.lg + iconBox + AppSpace.lg;

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final double trailingWidth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: iconBox,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: PosStyle.settingsIconTint,
                  borderRadius: BorderRadius.circular(AppSpace.md),
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: AppSpace.icon,
                    color: AppColors.brand,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.lg),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: PosStyle.rowTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle case final text?)
                    Text(
                      text,
                      style: PosStyle.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            SizedBox(
              width: trailingWidth,
              height: AppSpace.target,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: trailing,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [if (onTap == null) row else InkWell(onTap: onTap, child: row)],
    );
  }
}
