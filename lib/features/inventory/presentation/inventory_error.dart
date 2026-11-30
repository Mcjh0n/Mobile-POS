import 'package:flutter/material.dart';

import '../data/inventory_repository.dart';

void showInventoryError(BuildContext context, Object error) {
  final text = switch (error) {
    InventoryException() => error.message,
    FormatException() => error.message,
    _ => 'Could not complete the action. Please try again.',
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}
