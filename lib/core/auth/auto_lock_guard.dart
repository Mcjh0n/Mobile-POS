import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/authentication.dart';
import '../../features/settings/data/settings_repository.dart';
import '../theme/app_theme.dart';
import 'secure_screen.dart';
import 'lockout.dart';

class AutoLockGuard extends ConsumerStatefulWidget {
  const AutoLockGuard({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutoLockGuard> createState() => _AutoLockGuardState();
}

class _AutoLockGuardState extends ConsumerState<AutoLockGuard>
    with WidgetsBindingObserver {
  Timer? _idleTimer;
  int? _activeUserId;
  int _minutes = 15;
  TrustedInstant? _backgroundInstant;
  bool _obscured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session == null) {
      _activeUserId = null;
      _idleTimer?.cancel();
    } else {
      if (_activeUserId != session.user.id) {
        _activeUserId = session.user.id;
        _schedule();
      }
      ref.listen(autoLockMinutesProvider, (_, next) {
        _minutes = next.asData?.value ?? 15;
        _schedule();
      });
    }

    final content = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _schedule(),
      child: widget.child,
    );
    if (!_obscured) return content;
    return Stack(
      children: [
        content,
        const Positioned.fill(
          child: ColoredBox(
            color: PosStyle.background,
            child: Center(
              child: Icon(Icons.lock_outline, color: PosStyle.blue, size: 40),
            ),
          ),
        ),
      ],
    );
  }

  void _schedule() {
    _idleTimer?.cancel();
    final session = ref.read(sessionProvider);
    if (session == null || _minutes == 0) return;
    _idleTimer = Timer(Duration(minutes: _minutes), () {
      if (mounted && ref.read(sessionProvider) != null) {
        ref.read(sessionProvider.notifier).autoLock();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (ref.read(sessionProvider) != null) {
        ref.read(trustedClockProvider).read().then((instant) {
          _backgroundInstant = instant;
        });
        if (kReleaseMode && hideRecentAppsPreviewInRelease && mounted) {
          setState(() => _obscured = true);
        }
      }
      return;
    }
    if (state != AppLifecycleState.resumed) return;
    final before = _backgroundInstant;
    _backgroundInstant = null;
    if (before == null || ref.read(sessionProvider) == null) {
      if (mounted && _obscured) setState(() => _obscured = false);
      _schedule();
      return;
    }
    ref.read(trustedClockProvider).read().then((after) {
      if (!mounted) return;
      final elapsed = after.elapsedMillis - before.elapsedMillis;
      if (after.bootId != before.bootId || elapsed > 60000) {
        ref.read(sessionProvider.notifier).autoLock();
      }
      setState(() => _obscured = false);
      _schedule();
    });
  }
}
