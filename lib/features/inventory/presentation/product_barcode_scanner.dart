import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';

Future<String?> scanProductBarcode(BuildContext context, WidgetRef ref) =>
    showPosDialog<String>(
      context: context,
      builder: (context) {
        var detected = false;
        return AlertDialog(
          scrollable: true,
          title: Text(
            ref.read(shopNameProvider).asData?.value ?? defaultShopName,
          ),
          content: SizedBox(
            width: 360,
            height: 280,
            child: MobileScanner(
              errorBuilder: (_, _) => const Center(
                child: Text('Camera unavailable. Enter the barcode manually.'),
              ),
              onDetect: (capture) {
                if (detected ||
                    !context.mounted ||
                    ModalRoute.of(context)?.isCurrent != true) {
                  return;
                }
                for (final barcode in capture.barcodes) {
                  final value = barcode.rawValue;
                  if (value == null || value.trim().isEmpty) continue;
                  detected = true;
                  Navigator.of(context).pop(value);
                  break;
                }
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
