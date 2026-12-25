import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/features/auth/cubit/auth_state.dart';

/// Кубит управления аутентификацией пользователя через [AuthRepository].
class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _authRepository;

  AuthCubit(this._authRepository) : super(const AuthInitial());

  /// Проверяет текущую сессию пользователя при старте приложения.
  void checkAuth() {
    final uid = _authRepository.currentUid;
    debugPrint('Проверка авторизации, uid=$uid');

    if (uid != null) {
      emit(AuthSuccess(uid));
    } else {
      emit(const AuthInitial());
    }
  }

  /// Выполняет вход по email и паролю.
  Future<void> signIn(String email, String password) {
    return _authenticate(() => _authRepository.signIn(email, password));
  }

  /// Регистрирует нового пользователя с никнеймом.
  Future<void> signUp(String email, String password, String nickname) {
    return _authenticate(
      () => _authRepository.signUp(email, password, nickname),
      registrationEmail: email.trim(),
    );
  }

  Future<void> _authenticate(
    Future<String> Function() request, {
    String? registrationEmail,
  }) async {
    emit(const AuthLoading());
    try {
      final uid = await request();
      emit(AuthSuccess(uid));
    } catch (error) {
      emit(
        AuthFailure(
          error is AuthIssue ? error : AuthIssue.unknown,
          registrationEmail: registrationEmail,
        ),
      );
    }
  }

  /// Выполняет выход из текущего аккаунта.
  Future<void> signOut() async {
    await _authRepository.signOut();
    emit(const AuthInitial());
  }
}
