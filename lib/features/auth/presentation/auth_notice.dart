import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';

class AuthNotice extends StatelessWidget {
  const AuthNotice({
    super.key,
    required this.message,
    this.icon = Icons.error_outline,
    this.info = false,
  });

  final String message;
  final IconData icon;
  final bool info;

  @override
  Widget build(BuildContext context) {
    final ink = info ? AppColors.info : AppColors.danger;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: info ? AppColors.infoSurface : AppColors.dangerSurface,
          borderRadius: AppSpace.card,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Row(
            children: [
              Icon(icon, size: AppSpace.icon, color: ink),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(message, style: AppType.body.copyWith(color: ink)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
