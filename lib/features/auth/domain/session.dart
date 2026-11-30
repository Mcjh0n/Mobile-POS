import '../../../core/db/app_database.dart';

class LoginUser {
  const LoginUser(this.id, this.name);

  final int id;
  final String name;
}

class Session {
  const Session({
    required this.user,
    required this.role,
    required this.mustChangePin,
  });

  final LoginUser user;
  final UserRole role;
  final bool mustChangePin;

  bool get isAdmin => role == UserRole.admin && !mustChangePin;
}
