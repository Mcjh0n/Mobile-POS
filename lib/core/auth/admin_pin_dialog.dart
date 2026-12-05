import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../utils/app_text.dart';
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
              decoration: InputDecoration(
                labelText: appText(context).registerAdminPin,
                helperText: appText(context).changePinEnterFourDigits,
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
                child: Text(appText(context).cancel),
              ),
              FilledButton(
                onPressed: pin.length == 4
                    ? () => Navigator.pop(context, pin)
                    : null,
                child: Text(appText(context).registerApprove),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
