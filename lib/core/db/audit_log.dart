import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'database_provider.dart';
import '../../features/auth/data/authentication.dart';
import '../../features/auth/domain/session.dart';

Future<void> writeAuditLog(
  AppDatabase db, {
  required String action,
  String target = '',
  String details = '',
  int? actorId,
  String? actorName,
}) async {
  final safeDetails = details.replaceAll(RegExp(r'[\r\n]'), ' ').trim();
  await db.customStatement(
    'INSERT INTO audit_logs (actor_user_id, actor_name, action, target, details) '
    'VALUES (?, ?, ?, ?, ?)',
    [actorId, actorName ?? 'System', action, target, safeDetails],
  );
}

Future<void> writeSessionAudit(
  AppDatabase db,
  Session? session, {
  required String action,
  String target = '',
  String details = '',
}) => writeAuditLog(
  db,
  actorId: session?.user.id,
  actorName: session?.user.name ?? 'System',
  action: action,
  target: target,
  details: details,
);

final auditLogRepositoryProvider = Provider<AuditLogRepository>(
  (ref) => AuditLogRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
  ),
);

final auditLogUsersProvider = FutureProvider.autoDispose<List<(int, String)>>(
  (ref) => ref.watch(auditLogRepositoryProvider).users(),
);

final auditLogActionsProvider = FutureProvider.autoDispose<List<String>>(
  (ref) => ref.watch(auditLogRepositoryProvider).actions(),
);

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.createdAt,
    required this.actorName,
    required this.action,
    required this.target,
    required this.details,
  });

  final int id;
  final DateTime createdAt;
  final String actorName;
  final String action;
  final String target;
  final String details;
}

class AuditLogRepository {
  const AuditLogRepository(this._db, this._session);

  final AppDatabase _db;
  final Session? Function() _session;

  Future<List<AuditLogEntry>> list({
    DateTime? start,
    DateTime? endExclusive,
    int? userId,
    String? action,
    String? search,
    int limit = 50,
    int offset = 0,
  }) async {
    if (limit < 1 || limit > 100 || offset < 0) {
      throw ArgumentError('Audit log page size or offset is invalid.');
    }
    final session = _requireAdmin();
    final query = _auditQuery(
      start: start,
      endExclusive: endExclusive,
      userId: userId,
      action: action,
      search: search,
    );
    final variables = [...query.variables, Variable(limit), Variable(offset)];
    final rows = await _db
        .customSelect(
          'SELECT id, created_at, actor_name, action, target, details '
          'FROM audit_logs ${query.whereClause} '
          'ORDER BY created_at DESC, id DESC LIMIT ? OFFSET ?',
          variables: variables,
        )
        .get();
    if (!identical(_session(), session)) {
      throw const AuditLogException('Your session changed.');
    }
    return [
      for (final row in rows)
        AuditLogEntry(
          id: row.read<int>('id'),
          createdAt: DateTime.parse('${row.read<String>('created_at')}Z')
              .toLocal(),
          actorName: row.read<String>('actor_name'),
          action: row.read<String>('action'),
          target: row.read<String>('target'),
          details: row.read<String>('details'),
        ),
    ];
  }

  Future<int> count({
    DateTime? start,
    DateTime? endExclusive,
    int? userId,
    String? action,
    String? search,
  }) async {
    final session = _requireAdmin();
    final query = _auditQuery(
      start: start,
      endExclusive: endExclusive,
      userId: userId,
      action: action,
      search: search,
    );
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS count FROM audit_logs ${query.whereClause}',
          variables: query.variables,
        )
        .getSingle();
    if (!identical(_session(), session)) {
      throw const AuditLogException('Your session changed.');
    }
    return row.read<int>('count');
  }

  Session _requireAdmin() {
    final session = _session();
    if (session == null || !session.isAdmin) {
      throw const AuditLogException(
        'Only an administrator can view the audit log.',
      );
    }
    return session;
  }

  Future<List<(int, String)>> users() async {
    final session = _session();
    if (session == null || !session.isAdmin) {
      throw const AuditLogException(
        'Only an administrator can view the audit log.',
      );
    }
    final rows = await _db
        .customSelect('SELECT id, name FROM users ORDER BY name COLLATE NOCASE')
        .get();
    if (!identical(_session(), session)) {
      throw const AuditLogException('Your session changed.');
    }
    return [
      for (final row in rows) (row.read<int>('id'), row.read<String>('name')),
    ];
  }

  Future<List<String>> actions() async {
    final session = _session();
    if (session == null || !session.isAdmin) {
      throw const AuditLogException(
        'Only an administrator can view the audit log.',
      );
    }
    final rows = await _db
        .customSelect('SELECT DISTINCT action FROM audit_logs ORDER BY action')
        .get();
    return [for (final row in rows) row.read<String>('action')];
  }
}

class _AuditQuery {
  const _AuditQuery(this.clauses, this.variables);

  final List<String> clauses;
  final List<Variable<Object>> variables;

  String get whereClause =>
      clauses.isEmpty ? '' : 'WHERE ${clauses.join(' AND ')}';
}

_AuditQuery _auditQuery({
  DateTime? start,
  DateTime? endExclusive,
  int? userId,
  String? action,
  String? search,
}) {
  final clauses = <String>[];
  final variables = <Variable<Object>>[];
  if (start != null) {
    clauses.add('created_at >= ?');
    variables.add(Variable(_auditSqlDate(start)));
  }
  if (endExclusive != null) {
    clauses.add('created_at < ?');
    variables.add(Variable(_auditSqlDate(endExclusive)));
  }
  if (userId != null) {
    clauses.add('actor_user_id = ?');
    variables.add(Variable(userId));
  }
  if (action != null && action.isNotEmpty) {
    clauses.add('action = ?');
    variables.add(Variable(action));
  }
  final query = search?.trim().toLowerCase() ?? '';
  if (query.isNotEmpty) {
    clauses.add(
      '(lower(actor_name) LIKE ? OR lower(action) LIKE ? OR lower(target) LIKE ? OR lower(details) LIKE ?)',
    );
    final pattern = Variable('%$query%');
    variables.addAll([pattern, pattern, pattern, pattern]);
  }
  return _AuditQuery(clauses, variables);
}

String _auditSqlDate(DateTime date) {
  final value = date.toUtc();
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  return '${value.year}-${twoDigits(value.month)}-${twoDigits(value.day)} '
      '${twoDigits(value.hour)}:${twoDigits(value.minute)}:${twoDigits(value.second)}';
}

class AuditLogException implements Exception {
  const AuditLogException(this.message);
  final String message;
}
