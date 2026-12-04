import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../widgets/app_button_column.dart';

Future<String?> requestAdminPin(
  BuildContext context, {
  required String title,
  String? description,
}) {
  var pin = '';
  return showPosDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (description != null)
              Padding(
                padding: const EdgeInsets.only(bottom: PosStyle.inset),
                child: Text(description),
              ),
            TextField(
              autofocus: true,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: const InputDecoration(
                labelText: 'Admin PIN',
                helperText: 'Enter 4 digits.',
              ),
              onChanged: (value) => setState(() => pin = value),
            ),
          ],
        ),
        actions: [
          AppButtonColumn(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: pin.length == 4
                    ? () => Navigator.pop(context, pin)
                    : null,
                child: const Text('Approve'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
