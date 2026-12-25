import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/features/learning/cubit/swipe_cubit.dart';
import 'package:my_english_app/features/learning/cubit/swipe_state.dart';
import 'package:my_english_app/features/learning/ui/flip_hint.dart';
import 'package:my_english_app/features/learning/ui/swipe_result_screen.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';
import 'package:my_english_app/shared/widgets/word_card.dart';

/// Экран свайп-карточек для знакомства с новыми словами.
class SwipeScreen extends StatefulWidget {
  const SwipeScreen({super.key});

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen> {
  final CardSwiperController _swiperController = CardSwiperController();
  bool _checkedHint = false;
  bool _dismissedHint = false;
  bool _showHint = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkHint());
  }

  Future<void> _checkHint() async {
    if (!mounted || _checkedHint || _dismissedHint) return;
    final cubit = context.read<SwipeCubit>();
    if (cubit.state is! SwipeLoaded ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    _checkedHint = true;
    final show = await cubit.claimFlipHint();
    if (mounted && show && !_dismissedHint) setState(() => _showHint = true);
  }

  void _dismissHint() {
    _dismissedHint = true;
    if (_showHint) setState(() => _showHint = false);
  }

  void _swipe(CardSwiperDirection direction) {
    _dismissHint();
    _swiperController.swipe(direction);
  }

  @override
  void dispose() {
    _swiperController.dispose();
    super.dispose();
  }

  Widget _buildCard(SwipeLoaded state, int index, int percentX) {
    final word = state.words[index];
    final check = state.checkIds.contains(word.id);
    final color = switch (percentX) {
      > 10 => AppColors.cardSwipeRight,
      < -10 => AppColors.cardSwipeLeft,
      _ => check ? AppColors.familiarCard : AppColors.cardDefault,
    };

    return GestureDetector(
      onTap: () {
        _dismissHint();
        context.read<SwipeCubit>().toggleCardSide();
      },
      child: StudyWordCard(
        title: check
            ? 'Проверка · ${word.level.toUpperCase()}'
            : '${word.level.toUpperCase()} Level',
        prompt: state.isFront ? word.en : word.ru,
        transcription: state.isFront ? word.transcription : '',
        color: color,
        hint: index == state.currentIndex ? FlipHint(visible: _showHint) : null,
        actions: Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Знаю',
                textStyle: AppTextStyles.cardActionButton,
                padding: const EdgeInsets.symmetric(vertical: 14),
                onPressed: () => _swipe(CardSwiperDirection.left),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: AppButton(
                label: 'Учу',
                color: AppColors.secondary,
                textStyle: AppTextStyles.cardActionButton,
                padding: const EdgeInsets.symmetric(vertical: 14),
                onPressed: () => _swipe(CardSwiperDirection.right),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SwipeCubit, SwipeState>(
      // При последнем свайпе передаём снимок занятия до обновления кубита.
      listener: (context, state) {
        if (state is SwipeFinished && state.hasSession) {
          context.pushReplacement('/learning/result', extra: state);
        } else if (state is SwipeLoaded && !_checkedHint) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _checkHint());
        }
      },
      buildWhen: (_, state) => state is! SwipeFinished || !state.hasSession,
      builder: (context, state) {
        // Повторный вход после выполнения цели, без нового занятия.
        if (state is SwipeFinished) return SwipeResultScreen(result: state);
        return _buildScreen(context, state);
      },
    );
  }

  Widget _buildScreen(BuildContext context, SwipeState state) {
    final canPop = context.canPop();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            if (canPop)
              Padding(
                padding: const EdgeInsets.fromLTRB(8.0, 8.0, 20.0, 0.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios,
                        color: AppColors.primary,
                      ),
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 4),
                    const Text('Карточки', style: AppTextStyles.sectionHeader),
                  ],
                ),
              ),
            Expanded(child: _buildContent(context, state)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, SwipeState state) {
    if (state is SwipeLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
        ),
      );
    }

    if (state is SwipeError) {
      return Center(
        child: Text(
          state.message,
          textAlign: TextAlign.center,
          style: AppTextStyles.statusMessage,
        ),
      );
    }

    if (state is SwipeLoaded) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 42),

            Text(
              state.isCheck
                  ? 'Знаете это слово?'
                  : 'Здравствуйте, ${state.nickname}',
              textAlign: TextAlign.center,
              style: AppTextStyles.greetingTitle,
            ),

            const SizedBox(height: 2),

            Text(
              state.isCheck
                  ? 'Не входит в дневной лимит'
                  : 'Готовы изучать новые слова?',
              textAlign: TextAlign.center,
              style: AppTextStyles.inputLabel,
            ),

            const SizedBox(height: 8),

            Text(
              'Новых сегодня: ${state.learnedCount} из ${state.dailyGoal}',
              style: AppTextStyles.dailyCounter,
            ),

            Expanded(
              child: CardSwiper(
                key: ValueKey(state.words.map((w) => w.id).join(',')),
                controller: _swiperController,
                cardsCount: state.words.length,
                initialIndex: state.currentIndex,
                numberOfCardsDisplayed: state.words.length < 2 ? 1 : 2,
                isLoop: false,
                allowedSwipeDirection: const AllowedSwipeDirection.only(
                  left: true,
                  right: true,
                ),
                maxAngle: 30,
                threshold: 30,
                duration: const Duration(milliseconds: 400),
                onSwipeDirectionChange: (horizontal, _) {
                  if (horizontal != CardSwiperDirection.none) _dismissHint();
                },
                onSwipe: (previousIndex, currentIndex, direction) {
                  _dismissHint();
                  if (direction == CardSwiperDirection.left) {
                    context.read<SwipeCubit>().knowWord();
                  } else if (direction == CardSwiperDirection.right) {
                    context.read<SwipeCubit>().notKnowWord();
                  }
                  return true;
                },
                onUndo: (previousIndex, currentIndex, direction) => true,
                cardBuilder: (_, index, percentX, _) =>
                    _buildCard(state, index, percentX),
              ),
            ),
          ],
        ),
      );
    }

    if (state is SwipeEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Новые карточки закончились.\n\nМожно изменить стартовый уровень в настройках или повторить слова из раздела «На изучении».',
            textAlign: TextAlign.center,
            style: AppTextStyles.emptyLearningMessage,
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
