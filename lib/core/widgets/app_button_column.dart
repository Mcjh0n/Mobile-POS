import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

class AppButtonColumn extends StatelessWidget {
  const AppButtonColumn({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, child) in children.indexed) ...[
        if (index > 0) const SizedBox(height: AppSpace.md),
        child,
      ],
    ],
  );
}
