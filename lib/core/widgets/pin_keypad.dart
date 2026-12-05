import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../utils/app_text.dart';

class PinKeypad extends StatefulWidget {
  const PinKeypad({
    super.key,
    required this.enabled,
    required this.onKey,
    this.compact = false,
  });

  final bool enabled;
  final ValueChanged<String> onKey;
  final bool compact;

  @override
  State<PinKeypad> createState() => _PinKeypadState();
}

class _PinKeypadState extends State<PinKeypad> {
  final Set<int> _pointers = {};
  bool _ignoreMultiTouch = false;

  static const _keys = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['clear', '0', 'backspace'],
  ];

  void _dispatch(String key) {
    if (!widget.enabled || _ignoreMultiTouch) return;
    HapticFeedback.selectionClick();
    widget.onKey(key);
  }

  void _pointerDown(PointerDownEvent event) {
    if (_pointers.isNotEmpty) _ignoreMultiTouch = true;
    _pointers.add(event.pointer);
  }

  void _pointerFinished(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty && _ignoreMultiTouch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ignoreMultiTouch = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _pointerDown,
    onPointerUp: _pointerFinished,
    onPointerCancel: _pointerFinished,
    child: Column(
      children: [
        for (final (rowIndex, row) in _keys.indexed) ...[
          if (rowIndex > 0)
            SizedBox(height: widget.compact ? AppSpace.sm : AppSpace.md),
          Row(
            children: [
              for (final (columnIndex, key) in row.indexed) ...[
                if (columnIndex > 0) const SizedBox(width: AppSpace.md),
                Expanded(
                  child: OutlinedButton(
                    key: ValueKey('pin-key-$key'),
                    onPressed: widget.enabled ? () => _dispatch(key) : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size.fromHeight(
                        widget.compact
                            ? AppSpace.compactKeypadKey
                            : AppSpace.keypadKey,
                      ),
                      overlayColor: PosStyle.blueTint,
                    ),
                    child: switch (key) {
                      'clear' => Text(appText(context).pinClear),
                      'backspace' => Tooltip(
                        message: appText(context).pinBackspace,
                        child: Icon(Icons.backspace_outlined),
                      ),
                      _ => Text(key, style: PosStyle.pinDigit),
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    ),
  );
}
