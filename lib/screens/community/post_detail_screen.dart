import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/post.dart';
import '../../providers/community_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.postId, this.initialPost});

  final int postId;
  final PostModel? initialPost;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _commentController = TextEditingController();
  PostModel? _post;
  bool _isLoading = true;
  bool _isSubmittingComment = false;
  bool _commentAnonymous = false;

  @override
  void initState() {
    super.initState();
    _post = widget.initialPost;
    _loadDetail();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() => _isLoading = true);
    final fetched = await context.read<CommunityProvider>().fetchPostDetail(
      widget.postId,
    );
    if (!mounted) return;
    setState(() {
      if (fetched != null) {
        _post = fetched;
      }
      _isLoading = false;
    });
  }

  Future<void> _sendComment() async {
    FocusScope.of(context).unfocus();
    final content = _commentController.text.trim();
    if (content.isEmpty || _isSubmittingComment) return;

    setState(() => _isSubmittingComment = true);
    final community = context.read<CommunityProvider>();
    final created = await community.addComment(
      postId: widget.postId,
      content: content,
      isAnonymous: _commentAnonymous,
    );
    if (!mounted) return;
    setState(() {
      _isSubmittingComment = false;
      if (created != null && _post != null) {
        _commentController.clear();
        _post = _post!.copyWith(
          commentsCount: _post!.commentsCount + 1,
          comments: [..._post!.comments, created],
        );
      }
    });

    if (created == null && community.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(community.errorMessage!),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }

  Future<void> _toggleReaction() async {
    final result = await context.read<CommunityProvider>().toggleReaction(
      widget.postId,
    );
    if (!mounted || result == null || _post == null) return;
    setState(() {
      final updatedList = result.reacted
          ? {..._post!.myReactions, result.type}.toList()
          : _post!.myReactions.where((t) => t != result.type).toList();
      _post = _post!.copyWith(
        reactedByMe: updatedList.isNotEmpty,
        myReactions: updatedList,
        reactionsCount: result.reactionsCount,
      );
    });
  }

  Future<void> _deletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar historia'),
        content: const Text(
          'Esta acción eliminará tu publicación definitivamente.',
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
    final ok = await context.read<CommunityProvider>().deletePost(
      widget.postId,
    );
    if (!mounted) return;
    if (ok) {
      context.pop();
    }
  }

  Future<void> _reportPost() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _PostDetailReportDialog(),
    );

    if (reason == null || !mounted) return;
    final err = await context.read<CommunityProvider>().reportPost(
      postId: widget.postId,
      reason: reason,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Reporte enviado correctamente.'),
        backgroundColor: err != null ? AppColors.error : AppColors.onSurface,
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
    final textTheme = Theme.of(context).textTheme;
    final post = _post;
    final authorDisplayName = post == null
        ? 'Historia'
        : (post.isAnonymous ? 'Anónimo' : post.author.name);
    final authorInitial = post == null
        ? 'H'
        : (post.isAnonymous ? 'A' : post.author.initial);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
          children: [
            // Curved Indigo -> Lavender Header
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.tertiary],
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
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
                  child: Row(
                    children: [
                      Semantics(
                        identifier: 'btn_back_post_detail',
                        label: 'Volver a Comunidad',
                        button: true,
                        child: IconButton(
                          onPressed: () => context.pop(),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceLowest.withValues(
                              alpha: 0.2,
                            ),
                            foregroundColor: AppColors.onPrimary,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Historia',
                              style: textTheme.headlineMedium?.copyWith(
                                color: AppColors.onPrimary,
                              ),
                            ),
                            if (post != null)
                              Text(
                                'Compartida por $authorDisplayName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.onPrimary.withValues(
                                    alpha: 0.88,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (post != null && post.isMine)
                        Semantics(
                          identifier: 'btn_detail_delete_post',
                          label: 'Eliminar publicación',
                          button: true,
                          child: IconButton(
                            onPressed: _deletePost,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surfaceLowest
                                  .withValues(alpha: 0.2),
                              foregroundColor: AppColors.onPrimary,
                            ),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ),
                      if (post != null && !post.isMine)
                        Semantics(
                          identifier: 'btn_detail_report_post',
                          label: 'Reportar publicación',
                          button: true,
                          child: IconButton(
                            onPressed: _reportPost,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surfaceLowest
                                  .withValues(alpha: 0.2),
                              foregroundColor: AppColors.onPrimary,
                            ),
                            icon: const Icon(Icons.flag_outlined),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            Expanded(
              child: post == null
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: RefreshIndicator(
                            color: AppColors.primary,
                            onRefresh: _loadDetail,
                            child: ListView(
                              padding: const EdgeInsets.all(
                                AppSpacing.pageMargin,
                              ),
                              children: [
                                AppCard(
                                  padding: const EdgeInsets.all(AppSpacing.xl),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 20,
                                            backgroundColor: post.isAnonymous
                                                ? AppColors.primaryContainer
                                                : AppColors.softPeach,
                                            child: Text(
                                              authorInitial,
                                              style: textTheme.labelMedium
                                                  ?.copyWith(
                                                    color: post.isAnonymous
                                                        ? AppColors
                                                              .onPrimaryContainer
                                                        : AppColors.onSecondary,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  authorDisplayName,
                                                  style: textTheme.titleMedium,
                                                ),
                                                Text(
                                                  _relativeTimeEs(
                                                    post.createdAt,
                                                  ),
                                                  style: textTheme.labelSmall
                                                      ?.copyWith(
                                                        color: AppColors
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (post.title != null &&
                                          post.title!.trim().isNotEmpty) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        Text(
                                          post.title!,
                                          style: textTheme.headlineMedium,
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.md),
                                      Text(
                                        post.content,
                                        style: textTheme.bodyLarge,
                                      ),
                                      const SizedBox(height: AppSpacing.lg),
                                      Row(
                                        children: [
                                          Semantics(
                                            identifier: 'btn_detail_react',
                                            label: 'Apoyar historia',
                                            button: true,
                                            child: ActionChip(
                                              onPressed: _toggleReaction,
                                              avatar: Icon(
                                                post.reactedByMe
                                                    ? Icons.favorite_rounded
                                                    : Icons
                                                          .favorite_border_rounded,
                                                size: 18,
                                                color: post.reactedByMe
                                                    ? AppColors.onSecondary
                                                    : AppColors.secondary,
                                              ),
                                              label: Text(
                                                '${post.reactionsCount} apoyos',
                                                style: textTheme.labelMedium
                                                    ?.copyWith(
                                                      color: post.reactedByMe
                                                          ? AppColors
                                                                .onSecondary
                                                          : AppColors.onSurface,
                                                    ),
                                              ),
                                              backgroundColor: post.reactedByMe
                                                  ? AppColors.softPeach
                                                  : AppColors.surface,
                                              side: BorderSide(
                                                color: post.reactedByMe
                                                    ? AppColors.secondary
                                                    : AppColors.outlineVariant,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadii.pill,
                                                    ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.surfaceLow,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadii.pill,
                                                  ),
                                            ),
                                            child: Text(
                                              '${post.commentsCount} comentarios',
                                              style: textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: AppColors
                                                        .onTertiaryContainer,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                Row(
                                  children: [
                                    Text(
                                      'Comentarios de apoyo',
                                      style: textTheme.titleMedium,
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryContainer,
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.pill,
                                        ),
                                      ),
                                      child: Text(
                                        '${post.comments.length}',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                if (_isLoading && post.comments.isEmpty)
                                  const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(16),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                else if (post.comments.isEmpty)
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceLow,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.lg,
                                      ),
                                      border: Border.all(
                                        color: AppColors.outlineVariant,
                                      ),
                                    ),
                                    child: Text(
                                      'Sé la primera persona en dejar palabras de apoyo.',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.onTertiaryContainer,
                                      ),
                                    ),
                                  )
                                else
                                  ...post.comments.map((comment) {
                                    final commentAuthorName =
                                        comment.isAnonymous
                                        ? 'Anónimo'
                                        : comment.author.name;
                                    final commentInitial = comment.isAnonymous
                                        ? 'A'
                                        : comment.author.initial;

                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceLowest,
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.lg,
                                          ),
                                          border: Border.all(
                                            color: AppColors.outlineVariant,
                                            width: 1.2,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: AppColors.softShadow,
                                              blurRadius: 10,
                                              offset: Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                CircleAvatar(
                                                  radius: 15,
                                                  backgroundColor:
                                                      comment.isAnonymous
                                                      ? AppColors
                                                            .primaryContainer
                                                      : AppColors.softPeach,
                                                  child: Text(
                                                    commentInitial,
                                                    style: textTheme.labelSmall
                                                        ?.copyWith(
                                                          color:
                                                              comment
                                                                  .isAnonymous
                                                              ? AppColors
                                                                    .onPrimaryContainer
                                                              : AppColors
                                                                    .onSecondary,
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    commentAuthorName,
                                                    style: textTheme.labelMedium
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                ),
                                                Text(
                                                  _relativeTimeEs(
                                                    comment.createdAt,
                                                  ),
                                                  style: textTheme.labelSmall
                                                      ?.copyWith(
                                                        color: AppColors
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              comment.content,
                                              style: textTheme.bodyMedium
                                                  ?.copyWith(
                                                    color: AppColors.onSurface,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                              ],
                            ),
                          ),
                        ),

                        // Comment composer
                        SafeArea(
                          top: false,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.pageMargin,
                              10,
                              AppSpacing.pageMargin,
                              12,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceLowest,
                              border: Border(
                                top: BorderSide(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Comentar como anónimo',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Semantics(
                                      identifier: 'switch_comment_anonymous',
                                      label: 'Comentar como anónimo',
                                      toggled: _commentAnonymous,
                                      child: Switch(
                                        value: _commentAnonymous,
                                        activeThumbColor: AppColors.onPrimary,
                                        activeTrackColor: AppColors.primary,
                                        onChanged: (v) => setState(
                                          () => _commentAnonymous = v,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Semantics(
                                        identifier: 'input_comment_content',
                                        label:
                                            'Escribe un comentario de apoyo',
                                        textField: true,
                                        child: TextField(
                                          controller: _commentController,
                                          decoration: InputDecoration(
                                            hintText:
                                                'Deja unas palabras de apoyo...',
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 10,
                                                ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadii.pill,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Semantics(
                                      identifier: 'btn_send_comment',
                                      label: 'Enviar comentario',
                                      button: true,
                                      child: IconButton.filled(
                                        onPressed: _isSubmittingComment
                                            ? null
                                            : _sendComment,
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: AppColors.onPrimary,
                                        ),
                                        icon: _isSubmittingComment
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color:
                                                          AppColors.onPrimary,
                                                    ),
                                              )
                                            : const Icon(Icons.send_rounded),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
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

class _PostDetailReportDialog extends StatefulWidget {
  const _PostDetailReportDialog();

  @override
  State<_PostDetailReportDialog> createState() =>
      _PostDetailReportDialogState();
}

class _PostDetailReportDialogState extends State<_PostDetailReportDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.length < 3) return;
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reportar publicación'),
      content: TextField(
        controller: _controller,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'Describe brevemente el motivo del reporte...',
        ),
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
          child: const Text('Reportar'),
        ),
      ],
    );
  }
}
