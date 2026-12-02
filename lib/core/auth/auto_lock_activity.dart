import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final autoLockActivityProvider = Provider<AutoLockActivityController>((ref) {
  final controller = AutoLockActivityController();
  ref.onDispose(controller.dispose);
  return controller;
});

class AutoLockActivityController extends ChangeNotifier {
  final Set<Object> _activeActivities = <Object>{};
  int get count => _activeActivities.length;

  Object begin() {
    final token = Object();
    _activeActivities.add(token);
    notifyListeners();
    return token;
  }

  void end(Object token) {
    if (_activeActivities.remove(token)) {
      notifyListeners();
    }
  }
}

/// Pauses idle lock while a transient activity (such as a payment sheet or
/// barcode scanner) must remain available to finish its current operation.
class AutoLockPause extends ConsumerStatefulWidget {
  const AutoLockPause({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutoLockPause> createState() => _AutoLockPauseState();
}

class _AutoLockPauseState extends ConsumerState<AutoLockPause> {
  late final AutoLockActivityController _controller;
  late final Object _token;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(autoLockActivityProvider);
    _token = _controller.begin();
  }

  @override
  void dispose() {
    _controller.end(_token);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
