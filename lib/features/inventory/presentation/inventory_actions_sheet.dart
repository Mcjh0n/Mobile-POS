import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_overlays.dart';

enum InventoryAction { receive, importExcel, exportExcel }

Future<InventoryAction?> showInventoryActions(BuildContext context) =>
    AppSheet.show<InventoryAction>(
      context,
      title: 'Inventory actions',
      aboveDockedNavigation: true,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            key: const ValueKey('inventory-action-receive'),
            label: 'Receive stock',
            icon: Icons.qr_code_scanner_outlined,
            large: true,
            onPressed: () => Navigator.pop(context, InventoryAction.receive),
          ),
          const SizedBox(height: AppSpace.sm),
          AppButton(
            label: 'Import Excel',
            icon: Icons.upload_file_outlined,
            kind: AppButtonKind.secondary,
            large: true,
            onPressed: () =>
                Navigator.pop(context, InventoryAction.importExcel),
          ),
          const SizedBox(height: AppSpace.sm),
          AppButton(
            label: 'Export Excel',
            icon: Icons.file_download_outlined,
            kind: AppButtonKind.secondary,
            large: true,
            onPressed: () =>
                Navigator.pop(context, InventoryAction.exportExcel),
          ),
        ],
      ),
    );
