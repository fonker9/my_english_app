import 'package:flutter/material.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';

/// Слово с переводом в словаре или в списке ошибок после занятия.
class WordCard extends StatelessWidget {
  const WordCard.dictionary({
    super.key,
    required this.word,
    required WordStatus this.status,
    this.familiarLabel,
  });

  const WordCard.result({super.key, required this.word})
    : status = null,
      familiarLabel = null;

  final Word word;
  final WordStatus? status;
  final String? familiarLabel;

  @override
  Widget build(BuildContext context) {
    final (accent, label) = switch (status) {
      WordStatus.unseen when familiarLabel != null => (
        AppColors.familiar,
        familiarLabel,
      ),
      WordStatus.unseen => (AppColors.surface, 'Новое слово'),
      WordStatus.learning ||
      WordStatus.review => (AppColors.primary, 'На изучении'),
      WordStatus.mastered => (AppColors.success, 'Изучено'),
      null => (null, null),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: status == null ? 0.6 : 0.45),
        borderRadius: BorderRadius.circular(16),
        border: accent == null
            ? null
            : Border(left: BorderSide(color: accent, width: 4)),
      ),
      child: label == null
          ? Row(
              children: [
                Expanded(
                  child: Text(word.en, style: AppTextStyles.daysOneTitle),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    word.ru,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.wordTranslation,
                  ),
                ),
              ],
            )
          : Semantics(
              container: true,
              label: label,
              child: familiarLabel == null
                  ? _dictionaryEntry()
                  : Row(
                      children: [
                        Expanded(child: _dictionaryEntry()),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.familiar,
                          size: 20,
                        ),
                      ],
                    ),
            ),
    );
  }

  Widget _dictionaryEntry() {
    final meta = [
      if (word.transcription.isNotEmpty) word.transcription,
      if (word.partOfSpeech.isNotEmpty) word.partOfSpeech,
    ].join(' · ');
    // Если перевод не помещается справа, он целиком переходит под слово.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 4,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(word.en, style: AppTextStyles.daysOneTitle),
            if (meta.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(meta, style: AppTextStyles.cardMeta),
            ],
          ],
        ),
        Text(word.ru, style: AppTextStyles.wordTranslation),
      ],
    );
  }
}

/// Учебная карточка для квиза, написания и свайпов.
class StudyWordCard extends StatelessWidget {
  const StudyWordCard({
    super.key,
    required this.title,
    required this.prompt,
    this.transcription = '',
    this.transcriptionGap = 8,
    this.color = AppColors.cardDefault,
    this.actions,
    this.hint,
  });

  final String title;
  final String prompt;
  final String transcription;
  final double transcriptionGap;
  final Color color;
  final Widget? actions;
  final Widget? hint;

  @override
  Widget build(BuildContext context) {
    final hasActions = actions != null;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 24,
        vertical: hasActions ? 18 : 32,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: hasActions
            ? [
                BoxShadow(
                  color: AppColors.shadow.withValues(alpha: 0.05),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: hasActions
                ? AppTextStyles.flashcardLevel
                : AppTextStyles.cardMeta,
          ),
          if (hasActions)
            Expanded(
              child: Align(alignment: const Alignment(0, 0.55), child: hint),
            )
          else
            const SizedBox(height: 16),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                prompt,
                textAlign: TextAlign.center,
                style: AppTextStyles.flashcardWord,
              ),
              if (transcription.isNotEmpty) ...[
                SizedBox(height: transcriptionGap),
                Text(
                  transcription,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.wordTranslation,
                ),
              ],
            ],
          ),
          if (hasActions) const Spacer(),
          ?actions,
        ],
      ),
    );
  }
}
