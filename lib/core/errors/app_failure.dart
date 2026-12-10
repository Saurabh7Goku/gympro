sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});
  final String message;
  final String? code;
  @override
  String toString() => message;
}

class ConfigurationFailure extends AppFailure {
  const ConfigurationFailure(super.message, {super.code});
}

class AuthenticationFailure extends AppFailure {
  const AuthenticationFailure(super.message, {super.code});
}

class PermissionFailure extends AppFailure {
  const PermissionFailure(super.message, {super.code});
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.code});
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message, {super.code});
}

class ConflictFailure extends AppFailure {
  const ConflictFailure(super.message, {super.code});
}

class UnknownFailure extends AppFailure {
  const UnknownFailure(super.message, {super.code});
}
