import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/conversation.dart';
import '../../models/message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../services/haptics_service.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/mascot_widget.dart';
import '../sos/sos_pause_screen.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  static const _quickStarters = [
    ('chip_chat_starter_write', 'Tengo ganas de escribirle'),
    ('chip_chat_starter_sleep', 'No puedo dormir pensando'),
    ('chip_chat_starter_social', 'Hoy la vi en redes'),
    ('chip_chat_starter_focus', 'Quiero enfocarme en mí'),
  ];

  static const _shortMonthsEs = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  int? _lastSyncedConversationId;
  int _lastSyncedMessageCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await context.read<ChatProvider>().initializeChat();
        if (!mounted) return;
        _scrollToBottom(immediate: true);
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollToBottom(immediate: true);
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool immediate = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (immediate) {
        _scrollController.jumpTo(target);
        // Second post-frame check ensures variable-height ListView.builder
        // settles at the exact bottom when loading long conversations.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scrollController.hasClients) return;
          final refinedTarget = _scrollController.position.maxScrollExtent;
          if ((refinedTarget - _scrollController.offset).abs() > 1.0) {
            _scrollController.jumpTo(refinedTarget);
          }
        });
      } else {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? presetText]) async {
    final text = (presetText ?? _messageController.text).trim();
    if (text.isEmpty) return;

    if (presetText == null) {
      _messageController.clear();
    }
    final chat = context.read<ChatProvider>();
    _scrollToBottom();
    final ok = await chat.sendMessage(text);
    _scrollToBottom();

    if (!ok && mounted && chat.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(chat.errorMessage!),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _openHistorySheet() {
    final chat = context.read<ChatProvider>();
    if (widget.autoLoad) {
      chat.refreshConversations();
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChatHistorySheet(
        formatDateTime: _formatHistoryDate,
        onSelectConversation: (conversation) async {
          Navigator.of(context).pop();
          if (chat.activeConversation?.id == conversation.id) return;
          await chat.selectConversation(conversation.id);
          if (!mounted) return;
          _scrollToBottom(immediate: true);
        },
        onStartNew: () async {
          Navigator.of(context).pop();
          await chat.startNewConversation();
        },
      ),
    );
  }

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return 'Ahora';
    final local = dateTime.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatHistoryDate(DateTime? dateTime) {
    if (dateTime == null) return 'Reciente';
    final local = dateTime.toLocal();
    final now = DateTime.now();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');

    final isToday =
        local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    if (isToday) {
      return 'Hoy · $h:$m';
    }

    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday =
        local.year == yesterday.year &&
        local.month == yesterday.month &&
        local.day == yesterday.day;
    if (isYesterday) {
      return 'Ayer · $h:$m';
    }

    return '${local.day} ${_shortMonthsEs[local.month - 1]} · $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final user = context.watch<AuthProvider>().user;
    final textTheme = Theme.of(context).textTheme;

    final activeConversationId = chat.activeConversation?.id;
    final messageCount = chat.messages.length;
    if (messageCount == 0) {
      _lastSyncedConversationId = activeConversationId;
      _lastSyncedMessageCount = 0;
    } else if (_lastSyncedConversationId != activeConversationId ||
        _lastSyncedMessageCount == 0) {
      _lastSyncedConversationId = activeConversationId;
      _lastSyncedMessageCount = messageCount;
      _scrollToBottom(immediate: true);
    } else if (_lastSyncedMessageCount != messageCount) {
      _lastSyncedMessageCount = messageCount;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              // Curved Lavender Header with Mascot Avatar + History & New Chat actions
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.tertiary, AppColors.primaryContainer],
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
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceLowest,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.softShadow,
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const MascotWidget(
                            variant: MascotVariant.chatAvatar,
                            size: 42,
                            animate: false,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Acompañante IA',
                                style: textTheme.headlineMedium?.copyWith(
                                  color: AppColors.onTertiary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.accentLime,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Disponible para ti',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.onTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Semantics(
                          identifier: 'btn_chat_history',
                          label: 'Historial de conversaciones',
                          button: true,
                          child: IconButton(
                            tooltip: 'Historial de conversaciones',
                            onPressed: _openHistorySheet,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surfaceLowest
                                  .withValues(alpha: 0.72),
                              foregroundColor: AppColors.onTertiary,
                            ),
                            icon: const Icon(Icons.history_rounded, size: 20),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Semantics(
                          identifier: 'btn_new_conversation',
                          label: 'Nueva conversación',
                          button: true,
                          child: IconButton(
                            tooltip: 'Nueva conversación',
                            onPressed: chat.isLoading
                                ? null
                                : () => chat.startNewConversation(),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surfaceLowest
                                  .withValues(alpha: 0.72),
                              foregroundColor: AppColors.onTertiary,
                            ),
                            icon: const Icon(
                              Icons.add_comment_outlined,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Context Indicator + Messages
              Expanded(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        14,
                        AppSpacing.pageMargin,
                        8,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tertiaryContainer,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 16,
                                  color: AppColors.onTertiaryContainer,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Te acompaño según tu historia',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.onTertiaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Semantics(
                            identifier: 'btn_chat_sos',
                            label: 'Abrir Pausa SOS antes de escribirle',
                            button: true,
                            child: Material(
                              color: AppColors.softPeach,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                                onTap: () {
                                  HapticsService.instance.lightImpact();
                                  final router = GoRouter.maybeOf(context);
                                  if (router != null) {
                                    router.push('/home/sos');
                                  } else {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const SosPauseScreen(),
                                      ),
                                    );
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.pause_circle_outline_rounded,
                                        size: 15,
                                        color: AppColors.onSecondary,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'Pausa SOS',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.onSecondary,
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
                    ),
                    Expanded(
                      child: chat.isLoading && chat.messages.isEmpty
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.pageMargin,
                                AppSpacing.sm,
                                AppSpacing.pageMargin,
                                AppSpacing.md,
                              ),
                              itemCount:
                                  (chat.messages.isEmpty
                                      ? 1
                                      : chat.messages.length) +
                                  (chat.isSending ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (chat.messages.isEmpty && index == 0) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _AiBubble(
                                        text:
                                            'Hola, ${user?.firstName ?? 'tú'}. Estoy aquí para escucharte sin juicios. ¿Cómo ha estado tu mente hoy?',
                                        timeLabel: 'Ahora',
                                      ),
                                      if (!chat.isSending) ...[
                                        const SizedBox(height: 4),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: Text(
                                            'Ideas para empezar:',
                                            style: textTheme.labelSmall
                                                ?.copyWith(
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: _quickStarters.map((
                                            starter,
                                          ) {
                                            final (id, label) = starter;
                                            return Semantics(
                                              identifier: id,
                                              label: label,
                                              button: true,
                                              child: ActionChip(
                                                label: Text(label),
                                                avatar: const Icon(
                                                  Icons.auto_awesome_rounded,
                                                  size: 16,
                                                  color: AppColors.primary,
                                                ),
                                                backgroundColor:
                                                    AppColors.surfaceLowest,
                                                side: const BorderSide(
                                                  color:
                                                      AppColors.outlineVariant,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppRadii.pill,
                                                      ),
                                                ),
                                                labelStyle: textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      color:
                                                          AppColors.onSurface,
                                                    ),
                                                onPressed: () {
                                                  HapticsService.instance
                                                      .selectionClick();
                                                  _send(label);
                                                },
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ],
                                  );
                                }

                                final messageCount = chat.messages.isEmpty
                                    ? 1
                                    : chat.messages.length;

                                if (chat.isSending && index == messageCount) {
                                  return const _TypingBubble();
                                }

                                final msg = chat.messages[index];
                                final shouldTypewrite =
                                    msg.isAssistant &&
                                    chat.animatingMessageId == msg.id;

                                if (shouldTypewrite) {
                                  return _TypewriterAiBubble(
                                    key: ValueKey('typewriter_${msg.id}'),
                                    fullText: msg.content,
                                    timeLabel: _formatTime(msg.createdAt),
                                    onTick: () =>
                                        _scrollToBottom(immediate: false),
                                    onComplete: () =>
                                        chat.markAnimationComplete(msg.id),
                                  );
                                }

                                return _MessageTile(
                                  message: msg,
                                  timeLabel: _formatTime(msg.createdAt),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),

              // Bottom Input Dock with Lime Send Button
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.xs,
                  AppSpacing.pageMargin,
                  AppSpacing.md,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLowest,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(color: AppColors.outlineVariant),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.softShadow,
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          identifier: 'input_chat_message',
                          label: 'Escribe cómo te sientes',
                          textField: true,
                          child: TextField(
                            key: const Key('input_chat_message'),
                            controller: _messageController,
                            textInputAction: TextInputAction.send,
                            minLines: 1,
                            maxLines: 4,
                            onSubmitted: (_) => _send(),
                            decoration: const InputDecoration(
                              hintText: 'Escribe cómo te sientes...',
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        identifier: 'btn_send_chat',
                        label: 'Enviar mensaje',
                        button: true,
                        child: Material(
                          color: AppColors.accentLime,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: chat.isSending ? null : _send,
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: 42,
                              height: 42,
                              child: Icon(
                                Icons.arrow_upward_rounded,
                                color: AppColors.onAccentLime,
                              ),
                            ),
                          ),
                        ),
                      ),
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

class _ChatHistorySheet extends StatelessWidget {
  const _ChatHistorySheet({
    required this.formatDateTime,
    required this.onSelectConversation,
    required this.onStartNew,
  });

  final String Function(DateTime?) formatDateTime;
  final Future<void> Function(ConversationModel) onSelectConversation;
  final Future<void> Function() onStartNew;

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final textTheme = Theme.of(context).textTheme;
    final conversations = chat.conversations;
    final activeId = chat.activeConversation?.id;

    return Semantics(
      identifier: 'sheet_chat_history',
      label: 'Historial de conversaciones con IA',
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.74,
        ),
        decoration: const BoxDecoration(
          gradient: AppTheme.sheetGradient,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.xl),
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          AppSpacing.md,
          AppSpacing.pageMargin,
          MediaQuery.of(context).padding.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: const Icon(
                    Icons.history_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Historial de charlas',
                        style: textTheme.headlineMedium,
                      ),
                      Text(
                        '${conversations.length} ${conversations.length == 1 ? 'conversación guardada' : 'conversaciones guardadas'}',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (chat.isLoadingHistory && conversations.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (conversations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    const MascotWidget(
                      variant: MascotVariant.welcome,
                      mood: MascotMood.sleepy,
                      size: 72,
                      animate: false,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Aún no tienes conversaciones guardadas.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.icon(
                      onPressed: onStartNew,
                      icon: const Icon(Icons.add_comment_outlined, size: 18),
                      label: const Text('Empezar una conversación'),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: conversations.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final conv = conversations[index];
                    final isActive = conv.id == activeId;
                    final preview = conv.latestMessage?.content.trim() ?? '';
                    final dateLabel = formatDateTime(
                      conv.updatedAt ?? conv.createdAt,
                    );

                    return Semantics(
                      identifier: 'item_conversation_${conv.id}',
                      label:
                          '${conv.displayTitle}${isActive ? ', conversación activa' : ''}',
                      selected: isActive,
                      button: true,
                      child: Material(
                        color: isActive
                            ? AppColors.primaryContainer.withValues(alpha: 0.72)
                            : AppColors.surfaceLowest,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          onTap: () => onSelectConversation(conv),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppRadii.lg),
                              border: Border.all(
                                color: isActive
                                    ? AppColors.primary
                                    : AppColors.outlineVariant,
                                width: isActive ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? AppColors.primary
                                        : AppColors.surfaceLow,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    size: 18,
                                    color: isActive
                                        ? AppColors.onPrimary
                                        : AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              conv.displayTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: textTheme.titleMedium
                                                  ?.copyWith(fontSize: 15),
                                            ),
                                          ),
                                          if (isActive) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.accentLime,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadii.pill,
                                                    ),
                                              ),
                                              child: Text(
                                                'Activa',
                                                style: textTheme.labelSmall
                                                    ?.copyWith(
                                                      color: AppColors
                                                          .onAccentLime,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      if (preview.isNotEmpty &&
                                          preview != conv.displayTitle) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          preview,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.bodyMedium?.copyWith(
                                            fontSize: 13,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Text(
                                        dateLabel,
                                        style: AppTheme.monoStyle(
                                          fontSize: 11,
                                          color: AppColors.outline,
                                        ),
                                      ),
                                    ],
                                  ),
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
      ),
    );
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({required this.message, required this.timeLabel});

  final MessageModel message;
  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    if (message.isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppRadii.lg),
                      topRight: Radius.circular(AppRadii.sm),
                      bottomLeft: Radius.circular(AppRadii.lg),
                      bottomRight: Radius.circular(AppRadii.lg),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.softShadow,
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    message.content,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(timeLabel, style: AppTheme.monoStyle()),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return _AiBubble(text: message.content, timeLabel: timeLabel);
  }
}

class _TypewriterAiBubble extends StatefulWidget {
  const _TypewriterAiBubble({
    super.key,
    required this.fullText,
    required this.timeLabel,
    required this.onTick,
    required this.onComplete,
  });

  final String fullText;
  final String timeLabel;
  final VoidCallback onTick;
  final VoidCallback onComplete;

  @override
  State<_TypewriterAiBubble> createState() => _TypewriterAiBubbleState();
}

class _TypewriterAiBubbleState extends State<_TypewriterAiBubble> {
  static const int _wordsPerTick = 2;
  static const Duration _tickInterval = Duration(milliseconds: 55);

  late final List<String> _tokens;
  Timer? _timer;
  int _visibleTokens = 0;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _tokens = RegExp(
      r'\S+\s*',
    ).allMatches(widget.fullText).map((m) => m.group(0) ?? '').toList();
    if (_tokens.isEmpty) {
      _completed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onComplete();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_completed || _timer != null) return;

    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _visibleTokens = _tokens.length;
      _completed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onComplete();
      });
      return;
    }

    _visibleTokens = _wordsPerTick.clamp(0, _tokens.length);
    _timer = Timer.periodic(_tickInterval, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_visibleTokens >= _tokens.length) {
        _finish();
        return;
      }
      setState(() {
        _visibleTokens = (_visibleTokens + _wordsPerTick).clamp(
          0,
          _tokens.length,
        );
      });
      widget.onTick();
      if (_visibleTokens >= _tokens.length) {
        _finish();
      }
    });
  }

  void _finish() {
    if (_completed) return;
    _timer?.cancel();
    _timer = null;
    _completed = true;
    if (mounted) {
      setState(() => _visibleTokens = _tokens.length);
      widget.onTick();
      widget.onComplete();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final displayed = _completed || _visibleTokens >= _tokens.length
        ? widget.fullText
        : _tokens.take(_visibleTokens).join();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _completed ? null : _finish,
      child: _AiBubble(
        text: displayed,
        timeLabel: _completed
            ? widget.timeLabel
            : '${widget.timeLabel} · toca para ver completo',
      ),
    );
  }
}

class _AiBubble extends StatelessWidget {
  const _AiBubble({required this.text, required this.timeLabel});

  final String text;
  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.84,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(AppRadii.sm),
                    topRight: Radius.circular(AppRadii.lg),
                    bottomLeft: Radius.circular(AppRadii.lg),
                    bottomRight: Radius.circular(AppRadii.lg),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.softShadow,
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(timeLabel, style: AppTheme.monoStyle()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dotsController;

  @override
  void initState() {
    super.initState();
    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          identifier: 'indicator_ai_typing',
          label: 'Acompañante IA escribiendo respuesta',
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppRadii.sm),
                topRight: Radius.circular(AppRadii.lg),
                bottomLeft: Radius.circular(AppRadii.lg),
                bottomRight: Radius.circular(AppRadii.lg),
              ),
              border: Border.all(color: AppColors.outlineVariant),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.softShadow,
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceLowest,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const MascotWidget(
                    variant: MascotVariant.chatAvatar,
                    size: 30,
                    animate: true,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Escribiendo',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                AnimatedBuilder(
                  animation: _dotsController,
                  builder: (context, _) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (i) {
                        final phase = (_dotsController.value * 3 - i) % 3;
                        final active = phase >= 0 && phase < 1;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primary
                                : AppColors.tertiary.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                        );
                      }),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
