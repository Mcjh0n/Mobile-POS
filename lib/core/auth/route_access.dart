import '../../features/auth/domain/session.dart';

String? sessionRedirect(Session? session, String path) {
  if (session == null) return path == '/login' ? null : '/login';
  if (session.mustChangePin) {
    return path == '/change-pin' ? null : '/change-pin';
  }
  if (!session.isAdmin &&
      path.startsWith('/settings/') &&
      path != '/settings/printer') {
    return '/settings';
  }
  if (!session.isAdmin && path.startsWith('/inventory/')) return '/inventory';
  if (path == '/login' || path == '/change-pin') return '/cashier';
  return null;
}
