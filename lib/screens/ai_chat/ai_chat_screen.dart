import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/mascot_widget.dart';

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

  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ChatProvider>().initializeChat();
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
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

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return 'Ahora';
    final local = dateTime.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final user = context.watch<AuthProvider>().user;
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
        children: [
          // Curved Lavender Header with Mascot Avatar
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
                      identifier: 'btn_new_conversation',
                      label: 'Nueva conversación',
                      button: true,
                      child: IconButton(
                        tooltip: 'Nueva conversación',
                        onPressed: chat.isLoading
                            ? null
                            : () => chat.startNewConversation(),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surfaceLowest.withValues(
                            alpha: 0.72,
                          ),
                          foregroundColor: AppColors.onTertiary,
                        ),
                        icon: const Icon(Icons.add_comment_outlined, size: 20),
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
                  padding: const EdgeInsets.only(top: 14, bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.tertiaryContainer,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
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
                              (chat.messages.isEmpty ? 1 : chat.messages.length) +
                              (chat.isSending ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (chat.messages.isEmpty && index == 0) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _AiBubble(
                                    text:
                                        'Hola, ${user?.firstName ?? 'tú'}. Estoy aquí para escucharte sin juicios. ¿Cómo ha estado tu mente hoy?',
                                    timeLabel: 'Ahora',
                                  ),
                                  if (!chat.isSending) ...[
                                    const SizedBox(height: 4),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Text(
                                        'Ideas para empezar:',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: _quickStarters.map((starter) {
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
                                              color: AppColors.outlineVariant,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadii.pill,
                                                  ),
                                            ),
                                            labelStyle: textTheme.labelMedium
                                                ?.copyWith(
                                                  color: AppColors.onSurface,
                                                ),
                                            onPressed: () => _send(label),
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
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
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
