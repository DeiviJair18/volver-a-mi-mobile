import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme.dart';
import '../../models/inspiration_item.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';

class InspirationPlayerScreen extends StatefulWidget {
  const InspirationPlayerScreen({
    super.key,
    required this.item,
    this.enableWebView = true,
  });

  final InspirationItemModel item;
  final bool enableWebView;

  @override
  State<InspirationPlayerScreen> createState() =>
      _InspirationPlayerScreenState();
}

class _InspirationPlayerScreenState extends State<InspirationPlayerScreen> {
  WebViewController? _controller;
  bool _isLoading = true;
  bool _hasWebError = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  void _initController() {
    // Do not load Instagram's official embed WebView (Meta forces header/footer chrome).
    // Keep embedded WebView strictly for YouTube, YouTube Shorts and TikTok.
    if (widget.item.isInstagram) {
      _isLoading = false;
      return;
    }

    final embedUrl = widget.item.embedUrl?.trim();
    final canUseWebView =
        !kIsWeb &&
        widget.enableWebView &&
        embedUrl != null &&
        embedUrl.isNotEmpty &&
        WebViewPlatform.instance != null;

    if (!canUseWebView) {
      _isLoading = false;
      return;
    }

    final uri = Uri.tryParse(embedUrl);
    if (uri == null || !uri.hasScheme) {
      _isLoading = false;
      _hasWebError = true;
      return;
    }

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..enableZoom(false)
      ..setBackgroundColor(AppColors.charcoal)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = true;
              _hasWebError = false;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            if (error.isForMainFrame == true) {
              setState(() {
                _isLoading = false;
                _hasWebError = true;
              });
            }
          },
        ),
      )
      ..loadRequest(
        uri,
        headers: const {'Referer': 'https://www.volverami.app/'},
      );

    _controller = controller;
  }

  Future<void> _openExternalLink() async {
    final rawUrl = (widget.item.url ?? '').trim();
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
    final textTheme = Theme.of(context).textTheme;
    final item = widget.item;
    final badgeLabel = item.platformLabel ?? item.typeLabel;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              CurvedGradientHeader(
                padding: const EdgeInsets.fromLTRB(16, 10, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Semantics(
                          identifier: 'btn_close_player',
                          label: 'Cerrar reproductor',
                          button: true,
                          child: IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.2,
                              ),
                              foregroundColor: AppColors.onPrimary,
                            ),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: AppColors.accentLime,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                badgeLabel,
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (item.category != null &&
                            item.category!.trim().isNotEmpty)
                          Flexible(
                            child: Text(
                              item.category!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.onPrimary.withValues(
                                  alpha: 0.9,
                                ),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    AppSpacing.lg,
                    AppSpacing.pageMargin,
                    AppSpacing.section,
                  ),
                  child: item.isInstagram
                      ? _buildInstagramCard(context)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildEmbeddedContainer(context),
                            const SizedBox(height: AppSpacing.lg),
                            AppButton(
                              label: item.externalButtonLabel,
                              variant: AppButtonVariant.secondary,
                              semanticsId: 'btn_open_external_media',
                              semanticsLabel: item.externalButtonLabel,
                              leading: const Icon(
                                Icons.open_in_new_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              onPressed: _openExternalLink,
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

  Widget _buildInstagramCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final item = widget.item;
    final thumbUrl = (item.thumbnailUrl ?? '').trim();
    final hasThumbnail = thumbUrl.isNotEmpty;
    final summary = (item.summary ?? '').trim();
    final showSummary =
        summary.isNotEmpty &&
        summary.toLowerCase() != item.title.trim().toLowerCase();

    return Semantics(
      identifier: 'view_embedded_media',
      label: 'Tarjeta de Instagram: ${item.title}',
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF6F1FF),
              AppColors.surface,
            ],
          ),
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.12),
          ),
          boxShadow: const [
            BoxShadow(
              color: AppColors.softShadow,
              blurRadius: 24,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.xl - 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                onTap: _openExternalLink,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 280,
                    maxHeight: 380,
                  ),
                  child: AspectRatio(
                    aspectRatio: 4 / 5,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasThumbnail)
                          Image.network(
                            thumbUrl,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return _buildInstagramPlaceholder(
                                isLoading: true,
                              );
                            },
                            errorBuilder: (_, _, _) =>
                                _buildInstagramPlaceholder(),
                          )
                        else
                          _buildInstagramPlaceholder(),
                        // Subtle gradient scrim for badge and play icon contrast
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(
                                  alpha: hasThumbnail ? 0.24 : 0.04,
                                ),
                                Colors.transparent,
                                Colors.black.withValues(
                                  alpha: hasThumbnail ? 0.28 : 0.06,
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Discrete platform badge
                        Positioned(
                          top: 14,
                          left: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x18000000),
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: AppColors.secondary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Instagram',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Subtle centered play/view emblem
                        Center(
                          child: Container(
                            width: 66,
                            height: 66,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.88),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x265B5CE6),
                                  blurRadius: 18,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: AppColors.primary,
                              size: 36,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      item.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge?.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                        height: 1.28,
                      ),
                    ),
                    if (showSummary) ...[
                      const SizedBox(height: 8),
                      Text(
                        summary,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: item.externalButtonLabel,
                      variant: AppButtonVariant.primary,
                      semanticsId: 'btn_open_external_media',
                      semanticsLabel: item.externalButtonLabel,
                      leading: const Icon(
                        Icons.open_in_new_rounded,
                        size: 18,
                        color: AppColors.onPrimary,
                      ),
                      onPressed: _openExternalLink,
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

  Widget _buildInstagramPlaceholder({bool isLoading = false}) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryContainer,
            Color(0xFFF6ECFF),
            AppColors.softPeach,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -28,
            right: -24,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.28),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -36,
            left: -20,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: AppColors.tertiary.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
            ),
          ),
          if (isLoading)
            const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2.4,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmbeddedContainer(BuildContext context) {
    final item = widget.item;

    final mediaSurface = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.xl),
      child: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.charcoal),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_controller != null && !_hasWebError)
              WebViewWidget(controller: _controller!)
            else
              _buildFallbackPreview(context),
            if (_controller != null && _isLoading && !_hasWebError)
              ColoredBox(
                color: AppColors.charcoal.withValues(alpha: 0.78),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      color: AppColors.accentLime,
                      strokeWidth: 2.6,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Cargando contenido...',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.onPrimary.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );

    final framed = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.xl),
        boxShadow: const [
          BoxShadow(
            color: AppColors.softShadow,
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: item.isVertical
          ? ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 540),
              child: Center(
                child: AspectRatio(aspectRatio: 9 / 16, child: mediaSurface),
              ),
            )
          : AspectRatio(aspectRatio: 16 / 9, child: mediaSurface),
    );

    return Semantics(
      identifier: 'view_embedded_media',
      label: 'Reproductor embebido de ${item.title}',
      child: framed,
    );
  }

  Widget _buildFallbackPreview(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final platform = widget.item.platformLabel ?? 'su plataforma';
    final message = _hasWebError
        ? 'No pudimos cargar el reproductor embebido.'
        : 'Vista previa lista para reproducir en $platform.';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.charcoal, Color(0xFF333457)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.play_circle_outline_rounded,
              color: AppColors.accentLime,
              size: 34,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.92),
            ),
          ),
        ],
      ),
    );
  }
}
