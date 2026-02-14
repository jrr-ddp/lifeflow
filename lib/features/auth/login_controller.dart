import '../../data/repositories/auth_repository.dart';

class LoginController {
  LoginController({AuthRepository? authRepository})
    : _authRepository = authRepository ?? AuthRepository();

  final AuthRepository _authRepository;

  Future<void> login() => _authRepository.login();
}
