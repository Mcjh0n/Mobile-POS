import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';
import '../utils/app_text.dart';
import 'app_button_column.dart';
import 'app_buttons.dart';
import 'app_fields.dart';

class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.title,
    required this.child,
    this.scrollContent = true,
  });

  final String? title;
  final Widget child;
  final bool scrollContent;

  static Future<T?> show<T>(
    BuildContext context, {
    required String? title,
    required WidgetBuilder builder,
    bool aboveDockedNavigation = false,
    bool scrollContent = true,
  }) => showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: AppColors.transparent,
    builder: (context) => LayoutBuilder(
      builder: (context, constraints) {
        final keyboard = MediaQuery.viewInsetsOf(context).bottom;
        final dock = aboveDockedNavigation
            ? AppSpace.nav + MediaQuery.viewPaddingOf(context).bottom
            : 0.0;
        final bottom = math.max(keyboard, dock);
        final height = math.max(
          0.0,
          (constraints.maxHeight - bottom) * AppSpace.sheetLimit,
        );
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: height),
            child: Material(
              color: AppColors.surface,
              borderRadius: AppSpace.sheet,
              clipBehavior: Clip.antiAlias,
              child: AppSheet(
                title: title,
                scrollContent: scrollContent,
                child: builder(context),
              ),
            ),
          ),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!scrollContent) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: AppSpace.page,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._header(),
              Flexible(child: child),
            ],
          ),
        ),
      );
    }
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: AppSpace.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [..._header(), child],
        ),
      ),
    );
  }

  List<Widget> _header() => [
    Center(
      child: SizedBox(
        width: AppSpace.xxl,
        height: AppSpace.xs,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: AppSpace.pill,
          ),
        ),
      ),
    ),
    const SizedBox(height: AppSpace.md),
    if (title case final heading?) ...[
      Semantics(header: true, child: Text(heading, style: AppType.title)),
      const SizedBox(height: AppSpace.md),
    ],
  ];
}

class AppConfirmDialog extends StatefulWidget {
  const AppConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.destructive = false,
    this.reasonLabel,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final bool destructive;
  final String? reasonLabel;

  @override
  State<AppConfirmDialog> createState() => _AppConfirmDialogState();
}

class _AppConfirmDialogState extends State<AppConfirmDialog> {
  String _reason = '';

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title, style: AppType.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.message, style: AppType.body),
        if (widget.reasonLabel case final label?) ...[
          const SizedBox(height: AppSpace.md),
          AppTextField(
            label: label,
            onChanged: (value) => setState(() => _reason = value.trim()),
          ),
        ],
      ],
    ),
    actions: [
      AppButtonColumn(
        children: [
          AppButton(
            label: widget.confirmLabel,
            kind: widget.destructive
                ? AppButtonKind.danger
                : AppButtonKind.primary,
            onPressed: widget.reasonLabel == null || _reason.isNotEmpty
                ? () => Navigator.pop(context, _reason)
                : null,
          ),
          AppButton(
            label: appText(context).cancel,
            kind: AppButtonKind.text,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    ],
  );
}

abstract final class AppSnackbar {
  static void show(
    BuildContext context,
    String message, {
    VoidCallback? onUndo,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: AppType.body),
        behavior: SnackBarBehavior.floating,
        action: onUndo == null
            ? null
            : SnackBarAction(
                label: appText(context).inventoryUndo,
                onPressed: onUndo,
              ),
      ),
    );
  }
}
