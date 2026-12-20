import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/story_chapter.dart';
import '../../providers/story_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';

class StoryBookScreen extends StatefulWidget {
  const StoryBookScreen({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<StoryBookScreen> createState() => _StoryBookScreenState();
}

class _StoryBookScreenState extends State<StoryBookScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<StoryProvider>().loadChapters();
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (!_pageController.hasClients) {
      setState(() => _currentPage = index);
      return;
    }
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _openChapterIndex(List<StoryChapterModel> chapters) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.68,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            final textTheme = Theme.of(context).textTheme;
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.md,
                AppSpacing.pageMargin,
                AppSpacing.pageMargin,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Índice de capítulos', style: textTheme.headlineMedium),
                      Text(
                        '${chapters.length} capítulos',
                        style: AppTheme.monoStyle(color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      itemCount: chapters.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final chapter = chapters[index];
                        final selected = index == _currentPage;
                        return Semantics(
                          identifier:
                              'story_chapter_item_${chapter.chapterNumber}',
                          label:
                              'Capítulo ${chapter.chapterNumber}: ${chapter.title}',
                          selected: selected,
                          button: true,
                          child: Material(
                            color: selected
                                ? AppColors.primaryContainer
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(AppRadii.md),
                              onTap: () {
                                Navigator.of(sheetCtx).pop();
                                _goToPage(index);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.surfaceLowest,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.primary
                                              : AppColors.outlineVariant,
                                        ),
                                      ),
                                      child: Text(
                                        '${chapter.chapterNumber}',
                                        style: textTheme.labelMedium?.copyWith(
                                          color: selected
                                              ? AppColors.onPrimary
                                              : AppColors.onSurface,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        chapter.title,
                                        style: textTheme.titleMedium?.copyWith(
                                          fontSize: 15,
                                          color: selected
                                              ? AppColors.onPrimaryContainer
                                              : AppColors.onSurface,
                                        ),
                                      ),
                                    ),
                                    if (chapter.highlightQuote != null &&
                                        chapter.highlightQuote!
                                            .trim()
                                            .isNotEmpty)
                                      const Icon(
                                        Icons.format_quote_rounded,
                                        size: 18,
                                        color: AppColors.secondary,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StoryProvider>();
    final chapters = provider.chapters;
    final textTheme = Theme.of(context).textTheme;

    final total = chapters.length;
    final safePage = total > 0 ? _currentPage.clamp(0, total - 1) : 0;
    final progress = total > 0 ? (safePage + 1) / total : 0.0;
    final currentNumber = total > 0 ? chapters[safePage].chapterNumber : 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
          children: [
            // Curved Indigo/Lavender Book Header
            CurvedGradientHeader(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        identifier: 'btn_back_story',
                        label: 'Volver a Inicio',
                        button: true,
                        child: IconButton(
                          onPressed: () => context.pop(),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.2,
                            ),
                            foregroundColor: AppColors.onPrimary,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Historia del creador',
                          style: textTheme.headlineLarge?.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                      if (chapters.isNotEmpty)
                        Semantics(
                          identifier: 'btn_story_index',
                          label: 'Abrir índice de capítulos',
                          button: true,
                          child: Material(
                            color: AppColors.accentLime,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                              onTap: () => _openChapterIndex(chapters),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.menu_book_rounded,
                                      size: 16,
                                      color: AppColors.onAccentLime,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Índice',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: AppColors.onAccentLime,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (chapters.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Semantics(
                                identifier: 'story_progress_label',
                                label: 'Capítulo $currentNumber de $total',
                                child: Text(
                                  'Capítulo $currentNumber de $total',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.onPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                '${(progress * 100).round()}%',
                                style: AppTheme.monoStyle(
                                  color: AppColors.accentLime,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 7,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.24,
                              ),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.accentLime,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Book Pages
            Expanded(
              child: _buildBody(
                context,
                provider: provider,
                chapters: chapters,
              ),
            ),

            // Bottom Book Navigation Controls (Anterior / Siguiente)
            if (chapters.isNotEmpty)
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.surfaceLowest,
                  border: Border(
                    top: BorderSide(color: AppColors.outlineVariant),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      12,
                      AppSpacing.pageMargin,
                      12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Anterior',
                            variant: AppButtonVariant.secondary,
                            semanticsId: 'btn_story_prev',
                            leading: const Icon(
                              Icons.arrow_back_rounded,
                              size: 18,
                            ),
                            onPressed: safePage > 0
                                ? () => _goToPage(safePage - 1)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppButton(
                            label: safePage < total - 1
                                ? 'Siguiente'
                                : 'Al inicio',
                            semanticsId: 'btn_story_next',
                            leading: Icon(
                              safePage < total - 1
                                  ? Icons.arrow_forward_rounded
                                  : Icons.replay_rounded,
                              size: 18,
                            ),
                            onPressed: () {
                              if (safePage < total - 1) {
                                _goToPage(safePage + 1);
                              } else {
                                _goToPage(0);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required StoryProvider provider,
    required List<StoryChapterModel> chapters,
  }) {
    final textTheme = Theme.of(context).textTheme;

    if (provider.isLoading && chapters.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (provider.errorMessage != null && chapters.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 38,
                  color: AppColors.error,
                ),
                const SizedBox(height: 12),
                Text(
                  provider.errorMessage!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Reintentar',
                  semanticsId: 'btn_retry_story',
                  onPressed: () => provider.loadChapters(force: true),
                  fullWidth: false,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (chapters.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          child: Text(
            'Aún no hay capítulos publicados.',
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return PageView.builder(
      controller: _pageController,
      itemCount: chapters.length,
      onPageChanged: (index) => setState(() => _currentPage = index),
      itemBuilder: (context, index) {
        final chapter = chapters[index];
        final paragraphs = chapter.paragraphs;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            AppSpacing.xl,
            AppSpacing.pageMargin,
            AppSpacing.section,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Chapter Header Pill & Title
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      'Capítulo ${chapter.chapterNumber}',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(chapter.title, style: textTheme.headlineLarge),
              const SizedBox(height: AppSpacing.lg),

              // Highlight Quote Card (lavender/peach warm journal accent)
              if (chapter.highlightQuote != null &&
                  chapter.highlightQuote!.trim().isNotEmpty) ...[
                Semantics(
                  identifier: 'card_story_quote_${chapter.chapterNumber}',
                  label: chapter.highlightQuote!,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.surfaceLow, AppColors.softPeach],
                      ),
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      border: Border.all(color: AppColors.primaryContainer),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 4,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.format_quote_rounded,
                                color: AppColors.primary,
                                size: 22,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                chapter.highlightQuote!,
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.onSurface,
                                  fontStyle: FontStyle.italic,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],

              // Chapter Reading Paper Card
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.pageMargin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < paragraphs.length; i++) ...[
                      Text(
                        paragraphs[i],
                        style: textTheme.bodyLarge?.copyWith(
                          height: 1.72,
                          color: AppColors.onSurface,
                        ),
                      ),
                      if (i < paragraphs.length - 1) const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
