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
  });

  const WordCard.result({super.key, required this.word}) : status = null;

  final Word word;
  final WordStatus? status;

  @override
  Widget build(BuildContext context) {
    final currentStatus = status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(
          alpha: currentStatus == null ? 0.6 : 0.45,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: currentStatus == null
                ? Text(word.en, style: AppTextStyles.daysOneTitle)
                : _dictionaryEntry(),
          ),
          if (currentStatus == null) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                word.ru,
                textAlign: TextAlign.right,
                style: AppTextStyles.wordTranslation,
              ),
            ),
          ] else
            Icon(
              switch (currentStatus) {
                WordStatus.unseen => Icons.circle_outlined,
                WordStatus.learning ||
                WordStatus.review => Icons.menu_book_rounded,
                WordStatus.mastered => Icons.check_circle_rounded,
              },
              color: currentStatus == WordStatus.mastered
                  ? AppColors.secondary
                  : AppColors.primary,
              size: 22,
            ),
        ],
      ),
    );
  }

  Widget _dictionaryEntry() {
    final meta = [
      if (word.transcription.isNotEmpty) word.transcription,
      if (word.partOfSpeech.isNotEmpty) word.partOfSpeech,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(word.en, style: AppTextStyles.daysOneTitle),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(meta, style: AppTextStyles.cardMeta),
        ],
        const SizedBox(height: 4),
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
  });

  final String title;
  final String prompt;
  final String transcription;
  final double transcriptionGap;
  final Color color;
  final Widget? actions;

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
          if (!hasActions) const SizedBox(height: 16),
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
          ?actions,
        ],
      ),
    );
  }
}
