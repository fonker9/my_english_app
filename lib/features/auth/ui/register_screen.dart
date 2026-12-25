import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/features/auth/cubit/auth_cubit.dart';
import 'package:my_english_app/features/auth/cubit/auth_state.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  // Создаём контроллеры для полей ввода
  final _nicknameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();

  // Освобождаем память при закрытии экрана
  @override
  void dispose() {
    _nicknameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  Future<void> _onAuthState(BuildContext context, AuthState state) async {
    if (state is! AuthFailure || ModalRoute.isCurrentOf(context) != true) return;
    final email = state.registrationEmail;
    if (email == null || email != _emailController.text.trim()) return;

    final messenger = ScaffoldMessenger.of(context)..removeCurrentSnackBar();
    if (state.issue != AuthIssue.emailInUse) {
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primary,
          content: Text(state.error, style: AppTextStyles.snackbar),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    final signIn = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.background,
        scrollable: true,
        icon: const Icon(Icons.email_outlined, color: AppColors.primary, size: 36),
        title: Text(state.error, style: AppTextStyles.sectionTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Если это ваш аккаунт, войдите в него. Для регистрации укажите другую почту.',
              textAlign: TextAlign.center,
              style: AppTextStyles.wordTranslation,
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Войти',
              onPressed: () => dialogContext.pop(true),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => dialogContext.pop(false),
              child: const Text('Изменить почту', style: AppTextStyles.inputLabel),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted) return;
    if (signIn == true) {
      if (context.canPop()) {
        context.pop(email);
      } else {
        context.go('/login');
      }
    } else if (signIn == false) {
      _emailFocus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 150.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Надпись Регистрация
                const Text(
                  'Регистрация',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.authTitle,
                ),

                const SizedBox(height: 16),

                // Надпись Уже есть аккаунт?
                const Text(
                  'Уже есть аккаунт?',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.prostoBodyLarge,
                ),

                const SizedBox(height: 4),

                // Кликабельная надпись Войдите
                GestureDetector(
                  onTap: () {
                    // Возвращаемся назад на экран логина
                    context.pop();
                  },
                  child: const Text(
                    'Войдите',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.authLink,
                  ),
                ),

                const SizedBox(height: 40),

                // Надпись Никнейм
                const Text(
                  'Никнейм',
                  textAlign: TextAlign.left,
                  style: AppTextStyles.inputLabel,
                ),

                const SizedBox(height: 8),

                // Форма ввода "Никнейм"
                TextFormField(
                  controller: _nicknameController,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Пожалуйста, придумайте никнейм';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText: 'Придумайте никнейм',
                    hintStyle: AppTextStyles.inputHint,
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Надпись Логин
                const Text(
                  'Логин',
                  textAlign: TextAlign.left,
                  style: AppTextStyles.inputLabel,
                ),

                const SizedBox(height: 8),

                // Форма ввода Почта
                TextFormField(
                  controller: _emailController,
                  focusNode: _emailFocus,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Пожалуйста, введите свою почту';
                    }
                    if (!value.contains('@')) {
                      return 'Некорректный формат почты';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText: 'Введите свою почту',
                    hintStyle: AppTextStyles.inputHint,
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Надпись Пароль
                const Text(
                  'Пароль',
                  textAlign: TextAlign.left,
                  style: AppTextStyles.inputLabel,
                ),
                const SizedBox(height: 8),

                // Форма ввода Пароль
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword, // Скрываем пароль
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Пожалуйста, придумайте пароль';
                    }
                    if (value.length < 6) {
                      return 'Пароль должен быть не менее 6 символов';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText: 'Придумайте пароль',
                    hintStyle: AppTextStyles.inputHint,
                    filled: true,
                    fillColor: AppColors.surface,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off : Icons.visibility,
                        color: AppColors.hintText,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // Кнопка Зарегистрироваться
                Center(
                  child: SizedBox(
                    width: 240,
                    child: BlocConsumer<AuthCubit, AuthState>(
                      listener: _onAuthState,
                      builder: (context, state) {
                        return AppButton(
                          label: 'Зарегистрироваться',
                          maxLines: 1,
                          isLoading: state is AuthLoading,
                          onPressed: () {
                            if (_formKey.currentState!.validate()) {
                              context.read<AuthCubit>().signUp(
                                _emailController.text,
                                _passwordController.text,
                                _nicknameController.text,
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
