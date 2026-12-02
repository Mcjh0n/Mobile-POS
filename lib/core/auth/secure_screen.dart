import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Protects the recovery-code screen from screenshots and recent-app previews.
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
    if (_enabled == enabled) return;
    _enabled = enabled;
    _channel.invokeMethod<void>('setSecretScreen', enabled).ignore();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
