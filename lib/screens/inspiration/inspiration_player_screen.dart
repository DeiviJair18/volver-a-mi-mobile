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
      ..setBackgroundColor(
        widget.item.isInstagram ? Colors.white : AppColors.charcoal,
      )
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
            if (widget.item.isInstagram) {
              _controller
                  ?.runJavaScript(
                    "document.documentElement.style.margin='0';"
                    "document.body.style.margin='0';"
                    "document.body.style.padding='0';"
                    "document.body.style.background='#ffffff';"
                    "document.body.style.overflowX='hidden';",
                  )
                  .catchError((_) {});
            }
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
                  child: Column(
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

  Widget _buildEmbeddedContainer(BuildContext context) {
    final item = widget.item;
    final isInstagram = item.isInstagram;

    if (isInstagram) {
      final screenHeight = MediaQuery.sizeOf(context).height;
      final cardHeight = (screenHeight * 0.62).clamp(460.0, 580.0);

      final instagramCard = Container(
        height: cardHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.7),
          ),
          boxShadow: const [
            BoxShadow(
              color: AppColors.softShadow,
              blurRadius: 20,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.xl - 1),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_controller != null && !_hasWebError)
                WebViewWidget(controller: _controller!)
              else
                _buildFallbackPreview(context),
              if (_controller != null && _isLoading && !_hasWebError)
                ColoredBox(
                  color: Colors.white.withValues(alpha: 0.92),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 2.6,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Cargando publicación...',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );

      return Semantics(
        identifier: 'view_embedded_media',
        label: 'Reproductor embebido de ${item.title}',
        child: instagramCard,
      );
    }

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
    final isInstagram = widget.item.isInstagram;
    final platform = widget.item.platformLabel ?? 'su plataforma';
    final message = _hasWebError
        ? 'No pudimos cargar el reproductor embebido.'
        : 'Vista previa lista para reproducir en $platform.';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: isInstagram
          ? const BoxDecoration(color: Colors.white)
          : const BoxDecoration(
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
              color: isInstagram
                  ? AppColors.primaryContainer
                  : Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.play_circle_outline_rounded,
              color: isInstagram ? AppColors.primary : AppColors.accentLime,
              size: 34,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: isInstagram
                  ? AppColors.onSurfaceVariant
                  : AppColors.onPrimary.withValues(alpha: 0.92),
            ),
          ),
        ],
      ),
    );
  }
}
