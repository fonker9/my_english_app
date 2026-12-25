import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/features/learning/cubit/swipe_state.dart';
import 'package:my_english_app/features/learning/ui/session_widgets.dart';
import 'package:my_english_app/shared/widgets/progress_bar.dart';

/// Дневная цель и распределение карточек за последнее занятие.
class SwipeResultScreen extends StatelessWidget {
  const SwipeResultScreen({super.key, required this.result});

  final SwipeFinished result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _summary(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const SessionHomeButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _summary(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 660;
    final gap = compact ? 12.0 : 24.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: gap),
        const Spacer(),
        SizedBox(
          height: compact ? 90 : 128,
          child: const FittedBox(child: _BookIllustration()),
        ),
        const SizedBox(height: 10),
        Text(
          result.goalReached ? 'Цель выполнена!' : 'Карточки закончились',
          style: AppTextStyles.swipeResultTitle,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: gap),
        _dailyProgress(),
        if (result.hasSession) ...[
          SizedBox(height: gap),
          const Text(
            'За это занятие',
            style: AppTextStyles.sectionTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _CountCard(
                label: 'Знаю',
                count: result.sessionKnowCount,
                icon: Icons.check_circle_outline_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              _CountCard(
                label: 'Учу',
                count: result.sessionLearnCount,
                icon: Icons.menu_book_rounded,
                color: AppColors.secondary,
              ),
            ],
          ),
        ],
        if (result.sessionChecks > 0) ...[
          const SizedBox(height: 10),
          Text(
            'Из них проверочных — ${result.sessionChecks}',
            style: AppTextStyles.wordTranslation,
            textAlign: TextAlign.center,
          ),
        ],
        if (result.sessionLearnCount > 0) ...[
          SizedBox(height: gap),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.schedule_rounded,
                color: AppColors.subtitleText,
                size: 19,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  'Слова уже можно повторить',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.swipeReviewHint,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        const Spacer(flex: 2),
      ],
    );
  }

  Widget _dailyProgress() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 19),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text('Новых слов сегодня', style: AppTextStyles.swipeResultLabel),
              Text(
                '${result.learnedCount} из ${result.dailyGoal}',
                style: AppTextStyles.swipeResultLabel,
              ),
            ],
          ),
          const SizedBox(height: 13),
          ProgressBar(
            current: result.learnedCount,
            total: result.dailyGoal,
            height: 9,
            backgroundColor: AppColors.background,
          ),
        ],
      ),
    );
  }
}

class _BookIllustration extends StatelessWidget {
  const _BookIllustration();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 210,
        height: 128,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SvgPicture.asset(
              'assets/launcher/book.svg',
              width: 155,
              height: 155,
              fit: BoxFit.cover,
            ),
            const Positioned(
              left: 0,
              top: 4,
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 27,
                color: AppColors.secondary,
              ),
            ),
            const Positioned(
              right: 3,
              top: 30,
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 21,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 27),
            const SizedBox(height: 6),
            Text(
              '$count',
              style: AppTextStyles.swipeResultCount.copyWith(color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTextStyles.swipeResultLabel.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
