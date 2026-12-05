import 'package:flutter/material.dart';

import '../../../core/utils/app_text.dart';
import '../data/inventory_repository.dart';

String inventoryErrorText(BuildContext context, Object error) {
  final text = appText(context);
  if (error is! InventoryException) return text.inventoryActionFailed;
  final message = error.message;
  if (message == 'Your session changed.') return text.sessionChanged;
  if (message == 'Enter a reason for the stock change.') {
    return text.inventoryChangeReasonRequired;
  }
  if (message == 'Enter a category name.') {
    return text.inventoryCategoryNameRequired;
  }
  final duplicate = RegExp(r'^That barcode already belongs to (.+)\.$')
      .firstMatch(message);
  if (duplicate != null) {
    return text.inventoryDuplicateBarcode(duplicate.group(1)!);
  }
  final archive = RegExp(r'^Barcode (.+) belongs to archived product (.+)\.$')
      .firstMatch(message);
  if (archive != null) {
    return text.inventoryArchivedBarcode(archive.group(1)!, archive.group(2)!);
  }
  final products = RegExp(r'^Move (\d+) products first\.$').firstMatch(message);
  if (products != null) {
    return text.inventoryMoveProductsFirst(int.parse(products.group(1)!));
  }
  return text.inventoryActionFailed;
}

void showInventoryError(BuildContext context, Object error) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(inventoryErrorText(context, error))));
}
