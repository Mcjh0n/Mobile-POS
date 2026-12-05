import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/product_category.dart';

class ProductEditorSection extends StatelessWidget {
  const ProductEditorSection({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: AppType.section)),
        const SizedBox(height: AppSpace.md),
        ...[
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpace.md),
            child,
          ],
        ],
      ],
    ),
  );
}

class ProductEditorInput extends StatelessWidget {
  const ProductEditorInput({
    super.key,
    required this.label,
    required this.controller,
    this.enabled = true,
    this.keyboardType,
    this.helper,
    this.trailing,
    this.onChanged,
    this.inputFormatters,
    this.prefixText,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final TextInputType? keyboardType;
  final String? helper;
  final Widget? trailing;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final String? prefixText;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: AppType.row),
      const SizedBox(height: AppSpace.xs),
      Semantics(
        label: label,
        child: TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          style: AppType.body,
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surface,
            helperText: helper,
            helperMaxLines: 3,
            prefixText: prefixText,
            suffixIcon: trailing,
            border: const OutlineInputBorder(borderRadius: AppSpace.card),
          ),
        ),
      ),
    ],
  );
}

class ProductEditorWarning extends StatelessWidget {
  const ProductEditorWarning({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(AppSpace.md),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.warning_amber_outlined,
          color: AppColors.warning,
          size: AppSpace.icon,
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(child: Text(message, style: AppType.secondary)),
      ],
    ),
  );
}

class ProductEditorCategoryField extends StatelessWidget {
  const ProductEditorCategoryField({
    super.key,
    required this.selected,
    required this.loading,
    required this.hasError,
    required this.onPressed,
    required this.onRetry,
  });

  final ProductCategory? selected;
  final bool loading;
  final bool hasError;
  final VoidCallback? onPressed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(appText(context).inventoryCategories, style: AppType.row),
      const SizedBox(height: AppSpace.xs),
      OutlinedButton(
        key: const ValueKey('product-category-dropdown'),
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpace.largeTarget),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          shape: const RoundedRectangleBorder(borderRadius: AppSpace.card),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                loading
                    ? appText(context).inventoryLoadingCategories
                    : selected?.name ??
                          appText(context).inventorySelectCategoryPrompt,
                style: AppType.body,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_outlined),
          ],
        ),
      ),
      if (hasError)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_outlined),
            label: Text(appText(context).inventoryCategoryLoadFailed),
          ),
        ),
    ],
  );
}

class ProductEditorSaveBar extends StatelessWidget {
  const ProductEditorSaveBar({
    super.key,
    required this.editing,
    required this.busy,
    required this.onSave,
    required this.onCancel,
  });

  final bool editing;
  final bool busy;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    child: Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSpace.md,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton(
              label: busy
                  ? appText(context).saving
                  : editing
                  ? appText(context).inventorySaveChanges
                  : appText(context).inventorySaveProduct,
              large: true,
              loading: busy,
              onPressed: busy ? null : onSave,
            ),
            const SizedBox(height: AppSpace.xs),
            AppButton(
              label: appText(context).inventoryCancel,
              kind: AppButtonKind.secondary,
              onPressed: busy ? null : onCancel,
            ),
          ],
        ),
      ),
    ),
  );
}
