import 'package:equatable/equatable.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';

/// Базовое состояние аутентификации.
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Начальное состояние (пользователь не авторизован).
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Состояние загрузки при выполнении входа или регистрации.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Состояние успешной аутентификации.
class AuthSuccess extends AuthState {
  final String uid;

  const AuthSuccess(this.uid);

  @override
  List<Object?> get props => [uid];
}

/// Состояние ошибки аутентификации.
class AuthFailure extends AuthState {
  final AuthIssue issue;
  final String? registrationEmail;

  const AuthFailure(this.issue, {this.registrationEmail});

  String get error => switch (issue) {
    AuthIssue.emailInUse => 'Эта почта уже зарегистрирована',
    AuthIssue.invalidEmail => 'Проверьте адрес электронной почты.',
    AuthIssue.invalidCredentials => 'Неверная почта или пароль.',
    AuthIssue.weakPassword => 'Придумайте более надёжный пароль.',
    AuthIssue.userDisabled => 'Этот аккаунт отключён.',
    AuthIssue.tooManyRequests => 'Слишком много попыток. Попробуйте позже.',
    AuthIssue.network =>
      'Проверьте подключение к интернету и повторите попытку.',
    AuthIssue.unknown =>
      registrationEmail == null
          ? 'Не удалось войти. Попробуйте ещё раз.'
          : 'Не удалось зарегистрироваться. Попробуйте ещё раз.',
  };

  @override
  List<Object?> get props => [issue, registrationEmail];
}
