import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../models/inspiration_item.dart';
import '../../providers/inspiration_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/curved_gradient_header.dart';

class InspirationScreen extends StatefulWidget {
  const InspirationScreen({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<InspirationScreen> createState() => _InspirationScreenState();
}

class _InspirationScreenState extends State<InspirationScreen> {
  static const _filters = [
    (null, 'Todo', 'chip_inspiration_all'),
    ('story', 'Relatos', 'chip_inspiration_story'),
    ('video', 'Videos', 'chip_inspiration_video'),
    ('channel', 'Canales', 'chip_inspiration_channel'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<InspirationProvider>();
        if (provider.items.isEmpty && !provider.isLoading) {
          provider.loadItems();
        }
      });
    }
  }

  Future<void> _handleOpenItem(InspirationItemModel item) async {
    if (item.isStory) {
      context.push('/home/inspiration/${item.id}', extra: item);
      return;
    }

    final rawUrl = (item.url ?? '').trim();
    final uri = Uri.tryParse(rawUrl);
    if (rawUrl.isEmpty || uri == null || !uri.hasScheme) {
      _showFriendlySnackbar('Este recurso todavía no tiene un enlace válido.');
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showFriendlySnackbar(
          'No encontramos una aplicación o navegador para abrir este enlace.',
        );
      }
    } catch (_) {
      if (mounted) {
        _showFriendlySnackbar(
          'No pudimos abrir el enlace en este dispositivo.',
        );
      }
    }
  }

  void _showFriendlySnackbar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InspirationProvider>();
    final textTheme = Theme.of(context).textTheme;
    final featured = provider.featuredItem;
    final regularItems = provider.regularItems;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: [
            // Curved Indigo/Lavender Header
            CurvedGradientHeader(
              padding: const EdgeInsets.fromLTRB(16, 10, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        identifier: 'btn_back_inspiration',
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
                          'Historias y videos',
                          style: textTheme.headlineLarge?.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      'Relatos reales, videos de calma y canales seleccionados para acompañarte.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onPrimary.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Filter Pill Chips
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.lg,
                AppSpacing.pageMargin,
                AppSpacing.sm,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((entry) {
                    final (typeValue, label, semanticsId) = entry;
                    final selected = provider.selectedType == typeValue;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Semantics(
                        identifier: semanticsId,
                        label: 'Filtrar por $label',
                        selected: selected,
                        button: true,
                        child: ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surfaceLowest,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? AppColors.onPrimary
                                : AppColors.onSurface,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.outlineVariant,
                            ),
                          ),
                          onSelected: (_) => provider.selectType(typeValue),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Content Body
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: provider.loadItems,
                child: _buildBody(
                  context,
                  provider: provider,
                  featured: featured,
                  regularItems: regularItems,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required InspirationProvider provider,
    required InspirationItemModel? featured,
    required List<InspirationItemModel> regularItems,
  }) {
    final textTheme = Theme.of(context).textTheme;

    if (provider.isLoading && provider.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (provider.errorMessage != null && provider.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        children: [
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: Column(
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
                  semanticsId: 'btn_retry_inspiration',
                  onPressed: provider.loadItems,
                  fullWidth: false,
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (provider.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        children: [
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_stories_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Aún no hay contenidos en esta categoría',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Vuelve pronto o explora otro filtro para descubrir relatos y recursos.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.sm,
        AppSpacing.pageMargin,
        AppSpacing.section,
      ),
      children: [
        if (featured != null) ...[
          _FeaturedInspirationCard(
            item: featured,
            onTap: () => _handleOpenItem(featured),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (regularItems.isNotEmpty) ...[
          if (featured != null) ...[
            Text('Más para explorar', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
          ],
          ...regularItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _InspirationItemCard(
                item: item,
                onTap: () => _handleOpenItem(item),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FeaturedInspirationCard extends StatelessWidget {
  const _FeaturedInspirationCard({required this.item, required this.onTap});

  final InspirationItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      identifier: 'card_inspiration_${item.id}',
      label: 'Destacado: ${item.title}',
      button: true,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.charcoal, Color(0xFF2D2E46)],
          ),
          borderRadius: BorderRadius.circular(AppRadii.xl),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.xl),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.pageMargin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentLime,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          '★ Destacado · ${item.category ?? item.typeLabel}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.onAccentLime,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        item.isStory
                            ? Icons.menu_book_rounded
                            : Icons.open_in_new_rounded,
                        color: AppColors.accentLime,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    item.title,
                    style: textTheme.headlineMedium?.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                  if (item.summary != null &&
                      item.summary!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      item.summary!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.84),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Semantics(
                        identifier: item.isStory
                            ? 'btn_read_featured_story'
                            : 'btn_open_inspiration_link',
                        label: item.isStory
                            ? 'Leer historia completa'
                            : 'Abrir recurso',
                        button: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.isStory
                                    ? 'Leer historia'
                                    : (item.isVideo
                                          ? 'Ver video'
                                          : 'Abrir canal'),
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.onPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: AppColors.onPrimary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InspirationItemCard extends StatelessWidget {
  const _InspirationItemCard({required this.item, required this.onTap});

  final InspirationItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final (icon, badgeBg, badgeFg) = switch (item.type) {
      'story' => (
        Icons.auto_stories_rounded,
        AppColors.primaryContainer,
        AppColors.onPrimaryContainer,
      ),
      'video' => (
        Icons.play_circle_filled_rounded,
        AppColors.softPeach,
        AppColors.onSecondary,
      ),
      _ => (
        Icons.podcasts_rounded,
        AppColors.softMint,
        AppColors.onAccentLime,
      ),
    };

    return AppCard(
      padding: const EdgeInsets.all(18),
      borderRadius: AppRadii.lg,
      semanticsId: 'card_inspiration_${item.id}',
      semanticsLabel: '${item.typeLabel}: ${item.title}',
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(AppRadii.regular),
            ),
            child: Icon(icon, color: badgeFg),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        item.typeLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: badgeFg,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    if (item.category != null &&
                        item.category!.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          item.category!,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.onTertiaryContainer,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(item.title, style: textTheme.titleMedium),
                if (item.summary != null &&
                    item.summary!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.summary!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      item.isStory
                          ? 'Leer relato completo'
                          : (item.isVideo
                                ? 'Abrir en YouTube'
                                : 'Visitar canal'),
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      item.isStory
                          ? Icons.arrow_forward_rounded
                          : Icons.open_in_new_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
