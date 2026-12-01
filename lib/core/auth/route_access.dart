import '../../features/auth/domain/session.dart';

String? sessionRedirect(Session? session, String path) {
  if (session == null) {
    return path == '/login' ||
            path == '/forgot-pin' ||
            path == '/reset-data' ||
            path == '/reset-complete'
        ? null
        : '/login';
  }
  if (session.mustChangePin) {
    return path == '/change-pin' ? null : '/change-pin';
  }
  if (session.mustSaveRecovery) {
    return path == '/recovery-code' ? null : '/recovery-code';
  }
  if (path == '/forgot-pin') {
    return session.isAdmin ? '/settings' : '/cashier';
  }
  if (path == '/recovery-code') {
    return session.isAdmin ? '/home' : '/cashier';
  }
  if (!session.isAdmin &&
      path.startsWith('/settings/') &&
      path != '/settings/printer' &&
      path != '/settings/categories' &&
      path != '/settings/change-pin') {
    return '/settings';
  }
  if (!session.isAdmin &&
      path.startsWith('/inventory/') &&
      !RegExp(r'^/inventory/product/[0-9]+$').hasMatch(path)) {
    return '/inventory';
  }
  if (path == '/login' || path == '/change-pin') return '/cashier';
  return null;
}
