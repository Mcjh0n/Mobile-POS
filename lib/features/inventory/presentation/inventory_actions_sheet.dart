import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_overlays.dart';

enum InventoryAction { receive, importExcel, exportExcel }

Future<InventoryAction?> showInventoryActions(BuildContext context) {
  final l10n = appText(context);
  return AppSheet.show<InventoryAction>(
    context,
    title: l10n.inventoryActionsTitle,
    aboveDockedNavigation: true,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          key: const ValueKey('inventory-action-receive'),
          label: l10n.inventoryReceiveStock,
          icon: Icons.qr_code_scanner_outlined,
          large: true,
          onPressed: () => Navigator.pop(context, InventoryAction.receive),
        ),
        const SizedBox(height: AppSpace.sm),
        AppButton(
          label: l10n.inventoryImportExcel,
          icon: Icons.upload_file_outlined,
          kind: AppButtonKind.secondary,
          large: true,
          onPressed: () => Navigator.pop(context, InventoryAction.importExcel),
        ),
        const SizedBox(height: AppSpace.sm),
        AppButton(
          label: l10n.inventoryExportExcel,
          icon: Icons.file_download_outlined,
          kind: AppButtonKind.secondary,
          large: true,
          onPressed: () => Navigator.pop(context, InventoryAction.exportExcel),
        ),
      ],
    ),
  );
}
