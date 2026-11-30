import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/pin_hash.dart';
import '../../../core/db/app_database.dart';
import '../domain/session.dart';

final _databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final loginUsersProvider = FutureProvider<List<LoginUser>>((ref) async {
  final database = ref.watch(_databaseProvider);
  final rows = await database
      .customSelect(
        'SELECT id, name FROM users WHERE active = 1 ORDER BY name, id',
      )
      .get();
  return [
    for (final row in rows)
      LoginUser(row.read<int>('id'), row.read<String>('name')),
  ];
});

final shopNameProvider = FutureProvider<String>((ref) async {
  final database = ref.watch(_databaseProvider);
  final row = await database
      .customSelect('SELECT shop_name FROM settings WHERE id = 1')
      .getSingle();
  return row.read<String>('shop_name');
});

final sessionProvider = NotifierProvider<SessionController, Session?>(
  SessionController.new,
);

class SessionController extends Notifier<Session?> {
  bool _busy = false;

  AppDatabase get _database => ref.read(_databaseProvider);

  @override
  Session? build() => null;

  Future<bool> login(int userId, String pin) async {
    if (_busy || state != null || !PinHash.isValid(pin)) return false;
    _busy = true;
    try {
      final user = await _database
          .customSelect(
            'SELECT name, role, pin_hash, must_change_pin '
            'FROM users WHERE id = ? AND active = 1',
            variables: [Variable(userId)],
          )
          .getSingleOrNull();
      if (user == null) return false;
      if (!await compute(_verify, (pin, user.read<String>('pin_hash')))) {
        return false;
      }
      state = Session(
        user: LoginUser(userId, user.read<String>('name')),
        role: UserRole.values.byName(user.read<String>('role')),
        mustChangePin: user.read<int>('must_change_pin') == 1,
      );
      return true;
    } finally {
      _busy = false;
    }
  }

  Future<bool> changeInitialPin(String pin) async {
    final session = state;
    if (_busy ||
        session == null ||
        !session.mustChangePin ||
        !PinHash.isValid(pin) ||
        pin == '1234') {
      return false;
    }
    _busy = true;
    try {
      final hash = await compute(PinHash.create, pin);
      final updated = await _database.customUpdate(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0 '
        'WHERE id = ? AND active = 1 AND must_change_pin = 1',
        variables: [Variable(hash), Variable(session.user.id)],
      );
      if (updated != 1) return false;
      if (identical(state, session)) {
        state = Session(
          user: session.user,
          role: session.role,
          mustChangePin: false,
        );
      }
      return true;
    } finally {
      _busy = false;
    }
  }

  void logout() => state = null;
}

bool _verify((String, String) input) => PinHash.matches(input.$1, input.$2);
