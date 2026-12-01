import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Hides recent-app previews in release builds; independent of secret-screen
/// screenshot protection.
const bool hideRecentAppsPreviewInRelease = true;

/// Protects only the subtree that currently displays a temporary PIN or
/// recovery code. Debug and profile builds intentionally remain screenshotable.
class SecretScreen extends StatefulWidget {
  const SecretScreen({super.key, required this.child});

  final Widget child;

  @override
  State<SecretScreen> createState() => _SecretScreenState();
}

class _SecretScreenState extends State<SecretScreen> {
  static const _channel = MethodChannel('pos_mobile/security');
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    _setEnabled(true);
  }

  @override
  void dispose() {
    _setEnabled(false);
    super.dispose();
  }

  void _setEnabled(bool enabled) {
    if (kDebugMode || kProfileMode || _enabled == enabled) return;
    _enabled = enabled;
    _channel.invokeMethod<void>('setSecretScreen', enabled).ignore();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
