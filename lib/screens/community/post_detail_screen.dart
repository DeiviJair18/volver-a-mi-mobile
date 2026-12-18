import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/post.dart';
import '../../providers/community_provider.dart';
import '../../widgets/app_card.dart';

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
    final created = await context.read<CommunityProvider>().addComment(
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
        content: const Text('Esta acción eliminará tu publicación definitivamente.'),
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
    final ok = await context.read<CommunityProvider>().deletePost(widget.postId);
    if (!mounted) return;
    if (ok) {
      context.pop();
    }
  }

  Future<void> _reportPost() async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reportar publicación'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Describe brevemente el motivo del reporte...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.length < 3) return;
              Navigator.of(ctx).pop(text);
            },
            child: const Text('Reportar'),
          ),
        ],
      ),
    );
    controller.dispose();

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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final post = _post;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Historia'),
        actions: [
          if (post != null && post.isMine)
            Semantics(
              identifier: 'btn_detail_delete_post',
              label: 'Eliminar publicación',
              button: true,
              child: IconButton(
                onPressed: _deletePost,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
              ),
            ),
          if (post != null && !post.isMine)
            Semantics(
              identifier: 'btn_detail_report_post',
              label: 'Reportar publicación',
              button: true,
              child: IconButton(
                onPressed: _reportPost,
                icon: const Icon(Icons.flag_outlined),
              ),
            ),
        ],
      ),
      body: post == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadDetail,
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.pageMargin),
                      children: [
                        AppCard(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: post.isAnonymous
                                        ? AppColors.primaryContainer
                                        : AppColors.secondaryContainer,
                                    child: Text(
                                      post.author.initial,
                                      style: textTheme.labelMedium?.copyWith(
                                        color: post.isAnonymous
                                            ? AppColors.onPrimaryContainer
                                            : AppColors.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      post.author.name,
                                      style: textTheme.titleMedium,
                                    ),
                                  ),
                                ],
                              ),
                              if (post.title != null &&
                                  post.title!.trim().isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.md),
                                Text(post.title!, style: textTheme.headlineMedium),
                              ],
                              const SizedBox(height: AppSpacing.md),
                              Text(post.content, style: textTheme.bodyLarge),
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
                                            : Icons.favorite_border_rounded,
                                        size: 18,
                                        color: AppColors.secondary,
                                      ),
                                      label: Text('${post.reactionsCount} apoyos'),
                                      backgroundColor: AppColors.surface,
                                      side: const BorderSide(
                                        color: AppColors.outlineVariant,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.pill,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    '${post.commentsCount} comentarios',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text('Comentarios', style: textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.md),
                        if (_isLoading && post.comments.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        else if (post.comments.isEmpty)
                          Text(
                            'Sé la primera persona en dejar palabras de apoyo.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          )
                        else
                          ...post.comments.map((comment) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AppCard(
                                padding: const EdgeInsets.all(16),
                                borderRadius: AppRadii.lg,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: comment.isAnonymous
                                              ? AppColors.primaryContainer
                                              : AppColors.secondaryContainer,
                                          child: Text(
                                            comment.author.initial,
                                            style: textTheme.labelSmall,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          comment.author.name,
                                          style: textTheme.labelMedium,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      comment.content,
                                      style: textTheme.bodyMedium,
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
                        top: BorderSide(color: AppColors.outlineVariant),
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
                                onChanged: (v) =>
                                    setState(() => _commentAnonymous = v),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                identifier: 'input_comment_content',
                                label: 'Escribe un comentario de apoyo',
                                textField: true,
                                child: TextField(
                                  controller: _commentController,
                                  decoration: InputDecoration(
                                    hintText: 'Deja unas palabras de apoyo...',
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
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
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.onPrimary,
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
    );
  }
}
