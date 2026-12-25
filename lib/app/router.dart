import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/repositories/settings_repository.dart';
import 'package:my_english_app/features/auth/cubit/auth_cubit.dart';
import 'package:my_english_app/features/auth/cubit/auth_state.dart';
import 'package:my_english_app/features/auth/ui/login_screen.dart';
import 'package:my_english_app/features/auth/ui/register_screen.dart';
import 'package:my_english_app/features/dictionary/ui/dictionary_level_screen.dart';
import 'package:my_english_app/features/dictionary/ui/dictionary_main_screen.dart';
import 'package:my_english_app/features/home/ui/home_screen.dart';
import 'package:my_english_app/features/learning/cubit/swipe_state.dart';
import 'package:my_english_app/features/learning/ui/learning_hub_screen.dart';
import 'package:my_english_app/features/learning/ui/quiz_screen.dart';
import 'package:my_english_app/features/learning/ui/session_result_screen.dart';
import 'package:my_english_app/features/learning/ui/swipe_result_screen.dart';
import 'package:my_english_app/features/learning/ui/swipe_screen.dart';
import 'package:my_english_app/features/learning/ui/writing_screen.dart';
import 'package:my_english_app/features/main_tabs_screen.dart';
import 'package:my_english_app/features/placement/ui/placement_screen.dart';
import 'package:my_english_app/features/profile/ui/profile_screen.dart';
import 'package:my_english_app/features/profile/ui/settings_screen.dart';

/// Адаптер потока состояний Cubit в [ChangeNotifier] для обновления [GoRouter].
class _GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  _GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Создаёт конфигурацию маршрутов приложения на базе [GoRouter].
GoRouter createAppRouter(AuthCubit authCubit, {SettingsRepository? settings}) {
  return GoRouter(
    initialLocation: '/home',
    // При загрузке и ошибке сохраняем стек форм и результат push.
    refreshListenable: _GoRouterRefreshStream(
      authCubit.stream.where(
        (state) => state is AuthSuccess || state is AuthInitial,
      ),
    ),
    redirect: (context, state) {
      final auth = authCubit.state;
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (auth is! AuthSuccess) return isAuthRoute ? null : '/login';
      if (settings != null && settings.cardPlan(auth.uid) == null) {
        return state.matchedLocation == '/placement' ? null : '/placement';
      }
      if (isAuthRoute) return '/home';
      return null;
    },
    routes: [
      // --- Auth ---
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/placement',
        builder: (_, _) => const PlacementScreen(),
      ),

      // --- Main (Shell with Bottom Nav) ---
      ShellRoute(
        builder: (_, _, child) => MainTabsScreen(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const HomeScreen(),
          ),
          GoRoute(
            path: '/dictionary',
            builder: (_, _) => const DictionaryMainScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const ProfileScreen(),
          ),
        ],
      ),

      // --- Dictionary detail ---
      GoRoute(
        path: '/dictionary/:level',
        builder: (_, state) => DictionaryLevelScreen(
          level: Uri.decodeComponent(state.pathParameters['level']!),
        ),
      ),

      // --- Learning ---
      GoRoute(
        path: '/learning',
        builder: (_, _) => const LearningHubScreen(),
      ),
      GoRoute(
        path: '/learning/swipe',
        builder: (_, _) => const SwipeScreen(),
      ),
      GoRoute(
        path: '/learning/quiz',
        builder: (_, state) => QuizScreen(mistakes: state.extra as List<Word>?),
      ),
      GoRoute(
        path: '/learning/writing',
        builder: (_, state) => WritingScreen(mistakes: state.extra as List<Word>?),
      ),
      GoRoute(
        path: '/learning/result',
        redirect: (_, state) =>
            state.extra is SessionResult || state.extra is SwipeFinished
                ? null
                : '/learning',
        builder: (_, state) {
          final result = state.extra;
          if (result is SwipeFinished) return SwipeResultScreen(result: result);
          return SessionResultScreen(extra: result as SessionResult);
        },
      ),

      // --- Settings ---
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
      ),
    ],
  );
}
