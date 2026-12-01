import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/route_access.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';

void main() {
  test('first login requires PIN change before accessing a POS tab', () {
    const session = Session(
      user: LoginUser(1, 'Admin'),
      role: UserRole.admin,
      mustChangePin: true,
    );

    expect(sessionRedirect(null, '/cashier'), '/login');
    expect(sessionRedirect(session, '/cashier'), '/change-pin');
    expect(sessionRedirect(session, '/change-pin'), isNull);
  });

  test('cashier cannot navigate to admin settings subpages', () {
    const session = Session(
      user: LoginUser(2, 'Cashier'),
      role: UserRole.cashier,
      mustChangePin: false,
    );

    expect(sessionRedirect(session, '/inventory'), isNull);
    expect(sessionRedirect(session, '/settings/users'), '/settings');
    expect(sessionRedirect(session, '/settings/backup'), '/settings');
    expect(sessionRedirect(session, '/settings/shop-info'), '/settings');
    expect(sessionRedirect(session, '/settings/receipt'), '/settings');
    expect(sessionRedirect(session, '/settings/security'), '/settings');
    expect(sessionRedirect(session, '/settings/audit-log'), '/settings');
  });
}
