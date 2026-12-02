import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/authentication.dart';
import '../../features/settings/data/settings_repository.dart';
import 'auto_lock_activity.dart';
import 'lockout.dart';

class AutoLockGuard extends ConsumerStatefulWidget {
  const AutoLockGuard({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutoLockGuard> createState() => _AutoLockGuardState();
}

class _AutoLockGuardState extends ConsumerState<AutoLockGuard>
    with WidgetsBindingObserver {
  static const _backgroundGrace = Duration(minutes: 2);

  Timer? _idleTimer;
  final Stopwatch _idleStopwatch = Stopwatch();
  Duration _idleElapsed = Duration.zero;
  int? _activeUserId;
  int _minutes = 0;
  int _activityCount = 0;
  bool _appPaused = false;
  Future<TrustedInstant>? _backgroundInstant;
  late final AutoLockActivityController _autoLockActivity;

  @override
  void initState() {
    super.initState();
    _autoLockActivity = ref.read(autoLockActivityProvider);
    _activityCount = _autoLockActivity.count;
    _autoLockActivity.addListener(_onActivityChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _idleStopwatch.stop();
    _autoLockActivity.removeListener(_onActivityChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final lockSetting = ref.watch(autoLockMinutesProvider);
    final activityCount = _autoLockActivity.count;
    final newMinutes = lockSetting.asData?.value ?? 0;
    final minutesChanged = newMinutes != _minutes;
    final activityChanged = activityCount != _activityCount;
    _minutes = newMinutes;
    _activityCount = activityCount;

    if (session == null) {
      _activeUserId = null;
      _resetIdleTime();
    } else if (_activeUserId != session.user.id) {
      _activeUserId = session.user.id;
      _schedule(reset: true);
    }
    if (minutesChanged || activityChanged) _schedule(reset: false);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _schedule(reset: true),
      child: widget.child,
    );
  }

  void _resetIdleTime() {
    _idleTimer?.cancel();
    _idleTimer = null;
    _idleStopwatch
      ..stop()
      ..reset();
    _idleElapsed = Duration.zero;
  }

  void _captureElapsed() {
    _idleTimer?.cancel();
    _idleTimer = null;
    if (_idleStopwatch.isRunning) {
      _idleElapsed += _idleStopwatch.elapsed;
      _idleStopwatch
        ..stop()
        ..reset();
    }
  }

  void _onActivityChanged() {
    scheduleMicrotask(() {
      if (!mounted) return;
      final nextCount = _autoLockActivity.count;
      if (nextCount == _activityCount) return;
      _activityCount = nextCount;
      _schedule(reset: false);
    });
  }

  void _schedule({bool reset = false}) {
    _captureElapsed();
    if (reset) _idleElapsed = Duration.zero;
    if (_appPaused ||
        _activityCount > 0 ||
        _minutes <= 0 ||
        ref.read(sessionProvider) == null) {
      return;
    }

    final remaining = Duration(minutes: _minutes) - _idleElapsed;
    if (remaining <= Duration.zero) {
      _expire();
      return;
    }
    _idleStopwatch.start();
    _idleTimer = Timer(remaining, _expire);
  }

  void _expire() {
    _captureElapsed();
    final session = ref.read(sessionProvider);
    if (!mounted ||
        _appPaused ||
        _activityCount > 0 ||
        _minutes <= 0 ||
        session == null ||
        session.mustSaveRecovery) {
      return;
    }
    ref.read(sessionProvider.notifier).autoLock();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_appPaused) return;
      _appPaused = true;
      _captureElapsed();
      _backgroundInstant =
          ref.read(sessionProvider) != null && _activityCount == 0
          ? ref.read(trustedClockProvider).read()
          : null;
      return;
    }
    if (state == AppLifecycleState.resumed && _appPaused) {
      _appPaused = false;
      unawaited(_resumeFromBackground());
    }
  }

  Future<void> _resumeFromBackground() async {
    final beforeFuture = _backgroundInstant;
    _backgroundInstant = null;
    if (beforeFuture != null &&
        ref.read(sessionProvider) != null &&
        _activityCount == 0) {
      try {
        final before = await beforeFuture;
        final after = await ref.read(trustedClockProvider).read();
        if (before.bootId == after.bootId) {
          final elapsedMillis = after.elapsedMillis - before.elapsedMillis;
          if (elapsedMillis >= _backgroundGrace.inMilliseconds) {
            _idleElapsed += Duration(milliseconds: elapsedMillis);
          } else {
            // A short app switch should not lock the register on return.
            _idleElapsed = Duration.zero;
          }
        } else {
          _idleElapsed = Duration.zero;
        }
      } catch (_) {
        // A failed monotonic clock read must not hide the app or log the user
        // out while they return from another app.
        _idleElapsed = Duration.zero;
      }
    }
    if (mounted) _schedule(reset: false);
  }
}
