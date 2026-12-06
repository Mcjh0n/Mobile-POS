import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/design_tokens.dart';
import '../utils/app_text.dart';
import 'app_overlays.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.onChanged,
    this.hint,
    this.helper,
    this.error,
    this.enabled = true,
    this.keyboardType,
    this.formatters,
    this.prefixIcon,
    this.prefixText,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
    this.showLabel = true,
  });

  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? hint;
  final String? helper;
  final String? error;
  final bool enabled;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final IconData? prefixIcon;
  final String? prefixText;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final TextCapitalization textCapitalization;
  final bool autofocus;
  final bool showLabel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (showLabel) ...[
        ExcludeSemantics(child: Text(label, style: AppType.row)),
        const SizedBox(height: AppSpace.xs),
      ],
      Semantics(
        label: label,
        child: TextField(
          controller: controller,
          autofocus: autofocus,
          onChanged: onChanged,
          enabled: enabled,
          keyboardType: keyboardType,
          obscureText: obscureText,
          autocorrect: autocorrect,
          enableSuggestions: enableSuggestions,
          textCapitalization: textCapitalization,
          inputFormatters: formatters,
          style: AppType.body,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surface,
            hintText: hint,
            helperText: helper,
            errorText: error,
            helperMaxLines: 3,
            errorMaxLines: 3,
            prefixIcon: switch ((prefixIcon, prefixText)) {
              (final graphic?, _) => Icon(graphic, size: AppSpace.icon),
              (_, final text?) => Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(text, style: AppType.row),
              ),
              _ => null,
            },
            border: const OutlineInputBorder(borderRadius: AppSpace.card),
          ),
        ),
      ),
    ],
  );
}

class AppAmountField extends StatelessWidget {
  const AppAmountField({
    super.key,
    required this.label,
    this.controller,
    this.onChanged,
    this.error,
    this.helper,
    this.enabled = true,
    this.autofocus = false,
  });

  static final _amount = RegExp(r'^\d*(\.\d{0,2})?$');
  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? error;
  final String? helper;
  final bool enabled;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: label,
    controller: controller,
    onChanged: onChanged,
    error: error,
    helper: helper,
    enabled: enabled,
    autofocus: autofocus,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    prefixText: 'P',
    formatters: [
      TextInputFormatter.withFunction(
        (previous, next) => _amount.hasMatch(next.text) ? next : previous,
      ),
    ],
  );
}

class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.onChanged,
    this.enabled = true,
    this.showLabel = true,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final bool showLabel;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: label,
    hint: hint,
    prefixIcon: Icons.search_outlined,
    controller: controller,
    onChanged: onChanged,
    enabled: enabled,
    showLabel: showLabel,
  );
}

class AppDropdownField<T extends Object> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.placeholder,
  });

  final String label;
  final Map<T, String> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String? placeholder;

  Future<void> _pick(BuildContext context) async {
    final result = await AppSheet.show<T>(
      context,
      title: label,
      builder: (context) => Column(
        children: [
          for (final item in options.entries)
            ListTile(
              title: Text(item.value),
              selected: item.key == value,
              trailing: item.key == value
                  ? const Icon(Icons.check_outlined)
                  : null,
              onTap: () => Navigator.pop(context, item.key),
            ),
        ],
      ),
    );
    if (context.mounted && result != null) onChanged?.call(result);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: AppType.row),
      const SizedBox(height: AppSpace.xs),
      OutlinedButton(
        onPressed: options.isEmpty || onChanged == null
            ? null
            : () => _pick(context),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpace.target),
          shape: const RoundedRectangleBorder(borderRadius: AppSpace.card),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                options[value] ??
                    placeholder ??
                    appText(context).commonChooseOption,
                style: AppType.body,
              ),
            ),
            const Icon(Icons.expand_more_outlined, size: AppSpace.icon),
          ],
        ),
      ),
    ],
  );
}
