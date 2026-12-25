import 'package:firebase_auth/firebase_auth.dart';
import '../sources/remote/firebase_auth_source.dart';

/// Причины отказа, которые может обработать интерфейс авторизации.
enum AuthIssue implements Exception {
  emailInUse,
  invalidEmail,
  invalidCredentials,
  weakPassword,
  userDisabled,
  tooManyRequests,
  network,
  unknown,
}

/// Репозиторий аутентификации пользователя.
abstract class AuthRepository {
  /// Вход по email и паролю. Возвращает `uid`.
  Future<String> signIn(String email, String password);

  /// Регистрация нового пользователя. Возвращает `uid`.
  Future<String> signUp(String email, String password, String nickname);

  /// Выход из аккаунта.
  Future<void> signOut();

  /// Поток изменений авторизации (`uid` или `null`).
  Stream<String?> authStateChanges();

  /// Идентификатор текущего пользователя.
  String? get currentUid;

  /// Дата регистрации из метаданных аккаунта.
  DateTime? get currentUserCreatedAt;

  /// Никнейм текущего пользователя.
  String? get currentDisplayName;

  /// Email текущего пользователя.
  String? get currentEmail;
}

/// Реализация [AuthRepository] поверх [FirebaseAuthSource].
class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuthSource _authSource;

  AuthRepositoryImpl(this._authSource);

  Future<String> _authenticate(Future<String> Function() request) async {
    try {
      return await request();
    } on FirebaseAuthException catch (error) {
      throw switch (error.code) {
        'email-already-in-use' => AuthIssue.emailInUse,
        'invalid-email' => AuthIssue.invalidEmail,
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => AuthIssue.invalidCredentials,
        'weak-password' => AuthIssue.weakPassword,
        'user-disabled' => AuthIssue.userDisabled,
        'too-many-requests' => AuthIssue.tooManyRequests,
        'network-request-failed' => AuthIssue.network,
        _ => AuthIssue.unknown,
      };
    }
  }

  @override
  Future<String> signIn(String email, String password) {
    return _authenticate(() => _authSource.signIn(email, password));
  }

  @override
  Future<String> signUp(String email, String password, String nickname) {
    return _authenticate(() => _authSource.signUp(email, password, nickname));
  }

  @override
  Future<void> signOut() {
    return _authSource.signOut();
  }

  @override
  Stream<String?> authStateChanges() {
    return _authSource.authStateChanges();
  }

  @override
  String? get currentUid => _authSource.currentUid;

  @override
  DateTime? get currentUserCreatedAt => _authSource.currentUserCreatedAt;

  @override
  String? get currentDisplayName => _authSource.currentDisplayName;

  @override
  String? get currentEmail => _authSource.currentEmail;
}
