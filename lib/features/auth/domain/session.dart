import '../../../core/db/app_database.dart';

class LoginUser {
  const LoginUser(this.id, this.name, {this.displayRole});

  final int id;
  final String name;
  final UserRole? displayRole;
}

class Session {
  const Session({
    required this.user,
    required this.role,
    required this.mustChangePin,
    this.pinResetBy,
    this.pinResetAt,
    this.mustSaveRecovery = false,
    this.canRemindRecovery = false,
  });

  final LoginUser user;
  final UserRole role;
  final bool mustChangePin;
  final String? pinResetBy;
  final DateTime? pinResetAt;
  final bool mustSaveRecovery;
  final bool canRemindRecovery;

  bool get isAdmin =>
      role == UserRole.admin && !mustChangePin && !mustSaveRecovery;
}
