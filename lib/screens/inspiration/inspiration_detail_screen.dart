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
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';

class InspirationDetailScreen extends StatefulWidget {
  const InspirationDetailScreen({
    super.key,
    required this.itemId,
    this.initialItem,
  });

  final int itemId;
  final InspirationItemModel? initialItem;

  @override
  State<InspirationDetailScreen> createState() =>
      _InspirationDetailScreenState();
}

class _InspirationDetailScreenState extends State<InspirationDetailScreen> {
  InspirationItemModel? _item;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _item = widget.initialItem;
    if (_item == null ||
        (_item!.isStory && (_item!.content ?? '').trim().isEmpty)) {
      _loadDetail();
    }
  }

  Future<void> _loadDetail() async {
    setState(() => _isLoading = true);
    final fetched = await context.read<InspirationProvider>().fetchDetail(
      widget.itemId,
    );
    if (!mounted) return;
    setState(() {
      if (fetched != null) _item = fetched;
      _isLoading = false;
    });
  }

  Future<void> _openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !uri.hasScheme) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El enlace de este recurso no es válido.')),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No pudimos abrir el enlace en este dispositivo.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No pudimos abrir el enlace en este dispositivo.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final item = _item;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
          children: [
            CurvedGradientHeader(
              padding: const EdgeInsets.fromLTRB(16, 10, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        identifier: 'btn_back_inspiration_detail',
                        label: 'Volver a Historias y videos',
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
                      if (item?.category != null &&
                          item!.category!.trim().isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentLime,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            item.category!,
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.onAccentLime,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      item?.title ?? 'Lectura',
                      style: textTheme.headlineLarge?.copyWith(
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                  if (item?.authorName != null) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        'Por ${item!.authorName}',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.onPrimary.withValues(alpha: 0.88),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _isLoading && item == null
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : item == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.pageMargin),
                        child: Text(
                          'No pudimos encontrar este relato.',
                          style: textTheme.bodyLarge,
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(AppSpacing.pageMargin),
                      children: [
                        if (item.summary != null &&
                            item.summary!.trim().isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLow,
                              borderRadius: BorderRadius.circular(AppRadii.lg),
                              border: Border.all(
                                color: AppColors.primaryContainer,
                              ),
                            ),
                            child: Text(
                              item.summary!,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.onTertiaryContainer,
                                height: 1.45,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        AppCard(
                          padding: const EdgeInsets.all(AppSpacing.pageMargin),
                          child: Text(
                            (item.content ?? '').trim().isNotEmpty
                                ? item.content!.trim()
                                : (item.summary ??
                                      'Este relato aún no tiene contenido detallado.'),
                            style: textTheme.bodyLarge?.copyWith(height: 1.7),
                          ),
                        ),
                        if (item.url != null &&
                            item.url!.trim().isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xl),
                          AppButton(
                            label: 'Abrir enlace recomendado',
                            semanticsId: 'btn_open_inspiration_link',
                            leading: const Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                            ),
                            onPressed: () => _openExternalUrl(item.url!),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
