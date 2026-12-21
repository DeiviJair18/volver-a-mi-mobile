import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../models/inspiration_item.dart';
import '../../providers/inspiration_provider.dart';
import '../../services/haptics_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';
import '../../widgets/mascot_widget.dart';
import 'inspiration_player_screen.dart';

class InspirationScreen extends StatefulWidget {
  const InspirationScreen({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<InspirationScreen> createState() => _InspirationScreenState();
}

class _InspirationScreenState extends State<InspirationScreen> {
  static const _filters = [
    (null, 'Todo', 'chip_inspiration_all'),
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

  Future<void> _handleItemTap(InspirationItemModel item) async {
    if (item.hasEmbed) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        await router.push('/home/inspiration/player', extra: item);
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => InspirationPlayerScreen(item: item),
          ),
        );
      }
      return;
    }

    await _openExternalLink(item);
  }

  Future<void> _openExternalLink(InspirationItemModel item) async {
    final rawUrl = (item.url ?? '').trim();
    final uri = Uri.tryParse(rawUrl);
    if (rawUrl.isEmpty || uri == null || !uri.hasScheme) {
      _showFriendlySnackbar('Este recurso todavía no tiene un enlace válido.');
      return;
    }

    try {
      var launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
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
    final items = provider.items
        .where((i) => i.isVideo || i.isChannel)
        .toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
          children: [
            // Curved Indigo/Lavender Header with Mascot
            CurvedGradientHeader(
              padding: const EdgeInsets.fromLTRB(16, 10, 18, 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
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
                                'Canales y Videos',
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
                            'Videos, TikToks y cuentas recomendadas para acompañarte.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.onPrimary.withValues(
                                alpha: 0.92,
                              ),
                            ),
                          ),
                        ),
                        if (items.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                              child: Text(
                                '${items.length} ${items.length == 1 ? 'recurso recomendado' : 'recursos recomendados'}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const MascotWidget(
                    variant: MascotVariant.homeCorner,
                    mood: MascotMood.happy,
                    size: 66,
                    animate: false,
                  ),
                ],
              ),
            ),

            // Filter Pill Chips (Todo / Videos / Canales)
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
                          onSelected: (_) {
                            HapticsService.instance.selectionClick();
                            provider.selectType(typeValue);
                          },
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: provider.loadItems,
                child: _buildBody(context, provider: provider, items: items),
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
    required InspirationProvider provider,
    required List<InspirationItemModel> items,
  }) {
    final textTheme = Theme.of(context).textTheme;

    if (provider.isLoading && items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (provider.errorMessage != null && items.isEmpty) {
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

    if (items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        children: [
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: Column(
              children: [
                const MascotWidget(
                  variant: MascotVariant.welcome,
                  mood: MascotMood.empty,
                  size: 76,
                  animate: false,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Aún no hay videos o canales en este filtro',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Agrega enlaces desde el Panel Admin para verlos aquí automáticamente.',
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

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.sm,
        AppSpacing.pageMargin,
        AppSpacing.section,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final item = items[index];
        return _MediaResourceCard(
          item: item,
          onTap: () => _handleItemTap(item),
        );
      },
    );
  }
}

class _MediaResourceCard extends StatelessWidget {
  const _MediaResourceCard({required this.item, required this.onTap});

  final InspirationItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isVideo = item.isVideo;

    final badgeBg = isVideo ? AppColors.softPeach : AppColors.softMint;
    final badgeFg = isVideo ? AppColors.onSecondary : AppColors.onAccentLime;
    final platform = item.platformLabel;
    final hasThumb =
        item.thumbnailUrl != null && item.thumbnailUrl!.trim().isNotEmpty;

    return AppCard(
      padding: EdgeInsets.zero,
      borderRadius: AppRadii.xl,
      semanticsId: 'card_inspiration_${item.id}',
      semanticsLabel: '${item.typeLabel}: ${item.title}',
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Thumbnail Header (real image or graceful gradient placeholder)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.xl),
            ),
            child: SizedBox(
              height: 156,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasThumb)
                    Image.network(
                      item.thumbnailUrl!.trim(),
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.35),
                      errorBuilder: (_, _, _) => _ThumbnailPlaceholder(
                        isVideo: isVideo,
                        platform: platform,
                      ),
                    )
                  else
                    _ThumbnailPlaceholder(
                      isVideo: isVideo,
                      platform: platform,
                    ),
                  // Subtle bottom scrim for clean visual depth
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.12),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.28),
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    ),
                  ),
                  if (item.hasEmbed)
                    Center(
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.charcoal.withValues(alpha: 0.72),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.accentLime.withValues(alpha: 0.85),
                            width: 1.6,
                          ),
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: AppColors.accentLime,
                          size: 30,
                        ),
                      ),
                    ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            item.typeLabel,
                            style: textTheme.labelSmall?.copyWith(
                              color: badgeFg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (platform != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLowest.withValues(
                                alpha: 0.92,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                            child: Text(
                              platform,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (item.isFeatured)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.charcoal,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          '★ Destacado',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.accentLime,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Card Body
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.category != null &&
                    item.category!.trim().isNotEmpty) ...[
                  Text(
                    item.category!,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(item.title, style: textTheme.titleMedium),
                const SizedBox(height: 12),
                Semantics(
                  identifier: 'btn_open_inspiration_link',
                  label: item.hasEmbed ? 'Ver aquí' : item.actionLabel,
                  button: true,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.hasEmbed ? 'Ver aquí' : item.actionLabel,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              item.hasEmbed
                                  ? Icons.play_arrow_rounded
                                  : Icons.open_in_new_rounded,
                              size: 14,
                              color: AppColors.onPrimaryContainer,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThumbnailPlaceholder extends StatelessWidget {
  const _ThumbnailPlaceholder({required this.isVideo, this.platform});

  final bool isVideo;
  final String? platform;

  @override
  Widget build(BuildContext context) {
    final icon = switch (platform) {
      'TikTok' => Icons.music_note_rounded,
      'Instagram' => Icons.camera_alt_outlined,
      'Spotify' => Icons.podcasts_rounded,
      _ => isVideo ? Icons.play_arrow_rounded : Icons.podcasts_rounded,
    };

    final gradientColors = switch (platform) {
      'TikTok' => const [Color(0xFF1F1B2E), Color(0xFF472C66)],
      'Instagram' => const [Color(0xFF6B2D8F), Color(0xFFE07A5F)],
      'Spotify' => const [Color(0xFF1A3C34), Color(0xFF2B6B57)],
      _ => isVideo
          ? const [AppColors.primary, AppColors.tertiary]
          : const [AppColors.charcoal, Color(0xFF3E4074)],
    };

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -18,
            right: -12,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -24,
            left: -14,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.accentLime.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                ),
              ),
              child: Icon(icon, color: AppColors.accentLime, size: 30),
            ),
          ),
        ],
      ),
    );
  }
}
