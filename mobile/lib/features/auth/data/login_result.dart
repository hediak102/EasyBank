class LoginResult {
  final bool isSuccess;
  final String message;
  final String? role;

  const LoginResult._({
    required this.isSuccess,
    required this.message,
    this.role,
  });

  factory LoginResult.success(String role) {
    return LoginResult._(
      isSuccess: true,
      message: 'Connexion réussie.',
      role: role,
    );
  }

  factory LoginResult.failure(String message) {
    return LoginResult._(isSuccess: false, message: message);
  }
}
