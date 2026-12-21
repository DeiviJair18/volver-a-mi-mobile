import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/post.dart';
import '../../providers/community_provider.dart';
import '../../services/haptics_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/mascot_widget.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final _composerController = TextEditingController();
  bool _isAnonymous = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final community = context.read<CommunityProvider>();
      if (community.posts.isEmpty && !community.isLoading) {
        community.loadPosts();
      }
    });
  }

  @override
  void dispose() {
    _composerController.dispose();
    super.dispose();
  }

  Future<void> _publishPost() async {
    FocusScope.of(context).unfocus();
    final content = _composerController.text.trim();
    if (content.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escribe al menos 5 caracteres para compartir.'),
        ),
      );
      return;
    }

    final community = context.read<CommunityProvider>();
    final ok = await community.publishPost(
      content: content,
      isAnonymous: _isAnonymous,
    );

    if (!mounted) return;
    if (ok) {
      HapticsService.instance.mediumImpact();
      _composerController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tu historia se compartió en la comunidad.')),
      );
    } else if (community.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(community.errorMessage!),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _confirmDelete(PostModel post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar historia'),
        content: const Text(
          '¿Seguro que deseas eliminar esta publicación de la comunidad?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await context.read<CommunityProvider>().deletePost(post.id);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Publicación eliminada.')),
      );
    }
  }

  Future<void> _openReportDialog(PostModel post) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _ReportPostDialog(),
    );

    if (reason == null || !mounted) return;
    final error = await context.read<CommunityProvider>().reportPost(
      postId: post.id,
      reason: reason,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? 'Gracias. Reporte registrado para revisión.',
        ),
        backgroundColor: error != null ? AppColors.error : AppColors.onSurface,
      ),
    );
  }

  String _relativeTimeEs(DateTime? dateTime) {
    if (dateTime == null) return 'Ahora';
    final diff = DateTime.now().difference(dateTime.toLocal());
    if (diff.inMinutes < 1) return 'Hace un momento';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    if (diff.inDays == 1) return 'Hace 1 día';
    return 'Hace ${diff.inDays} días';
  }

  @override
  Widget build(BuildContext context) {
    final community = context.watch<CommunityProvider>();
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              // Curved Indigo -> Lavender Gradient Header
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.indigoMid],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(AppRadii.header),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.softShadow,
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                  AppSpacing.pageMargin,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Comunidad',
                      style: textTheme.headlineLarge?.copyWith(
                        color: AppColors.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Historias reales de personas que también están sanando.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onPrimary.withValues(alpha: 0.92),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: community.loadPosts,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                  AppSpacing.pageMargin,
                  AppSpacing.section,
                ),
                children: [
                  // Pill Segmented Tabs ("Todas" / "Mis historias")
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Row(
                      children: [
                        _ScopeTab(
                          label: 'Todas',
                          selected: community.scope == 'all',
                          semanticsId: 'tab_posts_all',
                          onTap: () {
                            HapticsService.instance.selectionClick();
                            community.setScope('all');
                          },
                        ),
                        const SizedBox(width: 4),
                        _ScopeTab(
                          label: 'Mis historias',
                          selected: community.scope == 'mine',
                          semanticsId: 'tab_posts_mine',
                          onTap: () {
                            HapticsService.instance.selectionClick();
                            community.setScope('mine');
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Quick Share Composer Card
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Comparte lo que sientes',
                                style: textTheme.titleMedium,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Anónimo',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Semantics(
                                  identifier: 'switch_anonymous',
                                  label: 'Publicar como anónimo',
                                  toggled: _isAnonymous,
                                  child: Switch(
                                    value: _isAnonymous,
                                    activeThumbColor: AppColors.onPrimary,
                                    activeTrackColor: AppColors.primary,
                                    onChanged: (v) =>
                                        setState(() => _isAnonymous = v),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                identifier: 'input_post_content',
                                label: 'Escribe tu historia',
                                textField: true,
                                child: TextField(
                                  controller: _composerController,
                                  minLines: 1,
                                  maxLines: 3,
                                  decoration: InputDecoration(
                                    hintText:
                                        'Hoy me sentí un poco más ligero/a porque...',
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                      borderSide: const BorderSide(
                                        color: AppColors.outlineVariant,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                      borderSide: const BorderSide(
                                        color: AppColors.outlineVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Semantics(
                              identifier: 'btn_publish_post',
                              label: 'Publicar historia',
                              button: true,
                              child: Material(
                                color: AppColors.primary,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  onTap: community.isPublishing
                                      ? null
                                      : _publishPost,
                                  customBorder: const CircleBorder(),
                                  child: SizedBox(
                                    width: 42,
                                    height: 42,
                                    child: community.isPublishing
                                        ? const Padding(
                                            padding: EdgeInsets.all(11),
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.onPrimary,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.send_rounded,
                                            color: AppColors.onPrimary,
                                            size: 20,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  if (community.isLoading && community.posts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else if (community.posts.isEmpty)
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
                          const SizedBox(height: 12),
                          Text(
                            community.scope == 'mine'
                                ? 'Aún no has compartido historias'
                                : 'Todavía no hay historias por aquí',
                            textAlign: TextAlign.center,
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Cuando te sientas listo/a, puedes compartir cómo vas hoy.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    ...community.posts.map((post) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _PostCard(
                          post: post,
                          timeLabel: _relativeTimeEs(post.createdAt),
                          onOpenDetail: () => context.push(
                            '/community/post/${post.id}',
                            extra: post,
                          ),
                          onToggleReaction: () {
                            HapticsService.instance.lightImpact();
                            community.toggleReaction(post.id);
                          },
                          onDelete: post.isMine
                              ? () => _confirmDelete(post)
                              : null,
                          onReport: () => _openReportDialog(post),
                        ),
                      );
                    }),
                    if (community.hasMore)
                      TextButton(
                        onPressed: community.isLoadingMore
                            ? null
                            : community.loadMore,
                        child: community.isLoadingMore
                            ? const CircularProgressIndicator(strokeWidth: 2)
                            : const Text('Cargar más historias'),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}

class _ScopeTab extends StatelessWidget {
  const _ScopeTab({
    required this.label,
    required this.selected,
    required this.semanticsId,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String semanticsId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        identifier: semanticsId,
        label: label,
        selected: selected,
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.surfaceLowest : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              boxShadow: selected
                  ? const [
                      BoxShadow(
                        color: AppColors.softShadow,
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected
                    ? AppColors.onSurface
                    : AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.timeLabel,
    required this.onOpenDetail,
    required this.onToggleReaction,
    required this.onReport,
    this.onDelete,
  });

  final PostModel post;
  final String timeLabel;
  final VoidCallback onOpenDetail;
  final VoidCallback onToggleReaction;
  final VoidCallback onReport;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final avatarBg = post.isAnonymous
        ? AppColors.primaryContainer
        : AppColors.secondaryContainer;
    final avatarFg = post.isAnonymous
        ? AppColors.onPrimaryContainer
        : AppColors.onSecondaryContainer;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      onTap: onOpenDetail,
      semanticsId: 'card_post_${post.id}',
      semanticsLabel: 'Historia de ${post.author.name}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: avatarBg,
                child: Text(
                  post.author.initial,
                  style: textTheme.labelMedium?.copyWith(color: avatarFg),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author.name,
                      style: textTheme.labelMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      timeLabel,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                Semantics(
                  identifier: 'btn_delete_post_${post.id}',
                  label: 'Eliminar publicación',
                  button: true,
                  child: IconButton(
                    tooltip: 'Eliminar publicación',
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: AppColors.error,
                    ),
                  ),
                ),
              if (!post.isMine)
                Semantics(
                  identifier: 'btn_report_post_${post.id}',
                  label: 'Reportar publicación',
                  button: true,
                  child: IconButton(
                    tooltip: 'Reportar publicación',
                    onPressed: onReport,
                    icon: const Icon(
                      Icons.flag_outlined,
                      size: 20,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          if (post.title != null && post.title!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(post.title!, style: textTheme.titleMedium),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(post.content, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Semantics(
                identifier: 'btn_react_post_${post.id}',
                label: 'Apoyar publicación',
                button: true,
                child: InkWell(
                  onTap: onToggleReaction,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          post.reactedByMe
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 20,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${post.reactionsCount}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Semantics(
                identifier: 'btn_open_comments_${post.id}',
                label: 'Ver comentarios',
                button: true,
                child: InkWell(
                  onTap: onOpenDetail,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 19,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${post.commentsCount}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReportPostDialog extends StatefulWidget {
  const _ReportPostDialog();

  @override
  State<_ReportPostDialog> createState() => _ReportPostDialogState();
}

class _ReportPostDialogState extends State<_ReportPostDialog> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _reasonController.text.trim();
    if (text.length < 3) return;
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reportar publicación'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cuéntanos brevemente por qué esta publicación podría afectar el espacio seguro.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Ej. Contenido irrespetuoso o spam...',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            Navigator.of(context).pop();
          },
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Enviar reporte'),
        ),
      ],
    );
  }
}
