import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_english_app/app/router.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/data/sources/remote/firebase_auth_source.dart';
import 'package:my_english_app/features/auth/cubit/auth_cubit.dart';
import 'package:my_english_app/features/auth/cubit/auth_state.dart';

class _FailingAuthSource extends FirebaseAuthSource {
  _FailingAuthSource(this.error);

  final Exception error;

  @override
  Future<String> signUp(String email, String password, String nickname) async {
    throw error;
  }

  @override
  Future<String> signIn(String email, String password) async => throw error;
}

void main() {
  const email = 'student@example.com';
  const password = 'sample-password';

  Future<void> registerWithExistingEmail(WidgetTester tester) async {
    final source = _FailingAuthSource(
      FirebaseAuthException(
        code: 'email-already-in-use',
        message: 'The email address is already in use by another account.',
      ),
    );
    final cubit = AuthCubit(AuthRepositoryImpl(source));
    final router = createAppRouter(cubit);
    addTearDown(cubit.close);
    addTearDown(router.dispose);
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Зарегистрируйтесь'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ученик');
    await tester.enterText(fields.at(1), email);
    await tester.enterText(fields.at(2), password);
    final submit = find.text('Зарегистрироваться');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Эта почта уже зарегистрирована'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.textContaining('email-already-in-use'), findsNothing);
  }

  testWidgets(
    'При смене почты фокус возвращается в поле и данные сохраняются',
    (tester) async {
      await registerWithExistingEmail(tester);
      await tester.tap(find.text('Изменить почту'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      final fields = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .toList();
      expect(fields[1].focusNode.hasFocus, isTrue);
      expect(fields.map((field) => field.controller.text), [
        'Ученик',
        email,
        password,
      ]);
    },
  );

  testWidgets('При переходе ко входу заполняется только почта', (tester) async {
    await registerWithExistingEmail(tester);
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(find.text('Вход'), findsOneWidget);
    final fields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    expect(fields.map((field) => field.controller.text), [email, '']);
    expect(fields.last.focusNode.hasFocus, isTrue);
    expect(find.byType(SnackBar), findsNothing);
  });

  test('При входе ошибки сервиса не попадают в текст сообщения', () async {
    for (final (error, expected) in [
      (
        FirebaseAuthException(code: 'invalid-credential'),
        'Неверная почта или пароль.',
      ),
      (
        FirebaseAuthException(code: 'network-request-failed'),
        'Проверьте подключение к интернету и повторите попытку.',
      ),
      (
        FirebaseAuthException(code: 'unknown-code'),
        'Не удалось войти. Попробуйте ещё раз.',
      ),
      (Exception('Internal error'), 'Не удалось войти. Попробуйте ещё раз.'),
    ]) {
      final cubit = AuthCubit(AuthRepositoryImpl(_FailingAuthSource(error)));
      addTearDown(cubit.close);
      await cubit.signIn(email, password);
      expect((cubit.state as AuthFailure).error, expected);
    }
  });
}
