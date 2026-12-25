import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_cubit.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_state.dart';
import 'package:my_english_app/features/dictionary/ui/dictionary_main_screen.dart';
import 'package:my_english_app/shared/widgets/word_card.dart';

/// Экран списка слов выбранного уровня или темы с вкладками по статусам.
class DictionaryLevelScreen extends StatefulWidget {
  final String level;

  const DictionaryLevelScreen({super.key, required this.level});

  @override
  State<DictionaryLevelScreen> createState() => _DictionaryLevelScreenState();
}

class _DictionaryLevelScreenState extends State<DictionaryLevelScreen> {
  @override
  void initState() {
    super.initState();
    context.read<DictionaryCubit>().selectCategory(widget.level);
  }

  @override
  void didUpdateWidget(covariant DictionaryLevelScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level) {
      context.read<DictionaryCubit>().selectCategory(widget.level);
    }
  }

  String _screenTitle() {
    final normalized = widget.level.trim().toLowerCase();
    if (DictionaryCubit.cefrLevels.contains(normalized)) {
      return 'Уровень ${normalized.toUpperCase()}';
    }
    return DictionaryMainScreen.topicDisplayName(widget.level);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocBuilder<DictionaryCubit, DictionaryState>(
          builder: (context, state) {
            if (state is! DictionaryLoaded) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              );
            }

            return _WordTabs(
              key: ValueKey(widget.level),
              title: _screenTitle(),
              state: state,
            );
          },
        ),
      ),
    );
  }
}

class _WordTabs extends StatefulWidget {
  const _WordTabs({super.key, required this.title, required this.state});

  final String title;
  final DictionaryLoaded state;

  List<List<Word>> get groups => [
    state.learningWordsFiltered,
    state.masteredWordsFiltered,
    state.newWordsFiltered,
  ];

  int get firstNonEmpty {
    final index = groups.indexWhere((words) => words.isNotEmpty);
    return index < 0 ? 0 : index;
  }

  @override
  State<_WordTabs> createState() => _WordTabsState();
}

class _WordTabsState extends State<_WordTabs>
    with SingleTickerProviderStateMixin {
  static const _titles = ['На изучении', 'Изучено', 'Новые'];
  late final TabController _tabs;
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: _titles.length,
      initialIndex: widget.firstNonEmpty,
      vsync: this,
    );
    _search = TextEditingController(text: widget.state.searchQuery);
  }

  @override
  void didUpdateWidget(_WordTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    final query = widget.state.searchQuery;
    // Если совпадения есть только в другой вкладке, сразу показываем их.
    if (query != oldWidget.state.searchQuery &&
        query.trim().isNotEmpty &&
        widget.groups[_tabs.index].isEmpty &&
        widget.groups.any((words) => words.isNotEmpty)) {
      _tabs.index = widget.firstNonEmpty;
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final groups = widget.groups;
    final query = state.searchQuery.trim().toLowerCase();
    final compact = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, compact ? 0 : 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios,
                  color: AppColors.primary,
                ),
                onPressed: () => context.pop(),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(widget.title, style: AppTextStyles.sectionHeader),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${state.masteredWordsInSelection} / ${state.totalWordsInSelection}',
                style: AppTextStyles.daysOneTitle,
              ),
            ],
          ),
          SizedBox(height: compact ? 4 : 20),
          TextField(
            controller: _search,
            onChanged: context.read<DictionaryCubit>().searchWords,
            style: AppTextStyles.searchInput,
            decoration: InputDecoration(
              hintText: 'Найти слово...',
              hintStyle: AppTextStyles.searchHint,
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              suffixIcon: state.searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Очистить поиск',
                      icon: const Icon(Icons.close, color: AppColors.primary),
                      onPressed: () {
                        _search.clear();
                        context.read<DictionaryCubit>().searchWords('');
                      },
                    ),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          SizedBox(height: compact ? 8 : 16),
          _buildTabs(groups),
          SizedBox(height: compact ? 8 : 16),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                for (var i = 0; i < groups.length; i++)
                  _buildWordList(groups[i], i, query),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(List<List<Word>> groups) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListenableBuilder(
        listenable: _tabs,
        builder: (context, _) => Row(
          children: [
            for (var i = 0; i < groups.length; i++)
              Expanded(
                flex: i == 0 ? 13 : 10,
                child: _buildTab(i, groups[i].length),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(int index, int count) {
    final selected = _tabs.index == index;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: () => _tabs.animateTo(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.transparent,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _titles[index],
                  style: selected
                      ? AppTextStyles.segmentSelected
                      : AppTextStyles.segmentUnselected,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$count',
                style: selected
                    ? AppTextStyles.dictionaryTabCountSelected
                    : AppTextStyles.daysOneTitle,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWordList(List<Word> words, int index, String query) {
    if (words.isEmpty) {
      return Center(
        child: Text(
          query.isEmpty ? 'Список пуст' : 'Ничего не найдено',
          style: AppTextStyles.emptyList,
        ),
      );
    }

    return ListView.separated(
      // У каждой вкладки своя позиция. Поиск не сбивает основной список.
      key: PageStorageKey((widget.title, index, query)),
      primary: false,
      padding: const EdgeInsets.only(bottom: 16),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: words.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final word = words[index];
        return WordCard.dictionary(
          word: word,
          status: widget.state.statusOf(word.id),
        );
      },
    );
  }
}
