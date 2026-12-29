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
  static const String _instagramCleanCssJs = r'''
    (function() {
      var style = document.getElementById('volverami-ig-clean');
      if (!style) {
        style = document.createElement('style');
        style.id = 'volverami-ig-clean';
        style.textContent = `
          html, body {
            margin: 0 !important;
            padding: 0 !important;
            background: #ffffff !important;
            overflow-x: hidden !important;
          }
          .Embed {
            border: 0 !important;
            border-radius: 0 !important;
            box-shadow: none !important;
            margin: 0 !important;
          }
          .Header, .Footer, .SocialProof, .Feedback, .HoverCard {
            display: none !important;
          }
        `;
        document.head.appendChild(style);
      }
      // Hide only the redundant bottom "View more on Instagram" text bar without touching media.
      var links = document.querySelectorAll('a');
      for (var i = 0; i < links.length; i++) {
        var txt = (links[i].textContent || '').trim().toLowerCase();
        if (
          txt === 'view more on instagram' ||
          txt === 'ver más en instagram' ||
          txt === 'ver mas en instagram'
        ) {
          var parent = links[i].parentElement;
          if (parent && parent.children.length <= 2 && !parent.querySelector('img, video')) {
            parent.style.display = 'none';
          } else {
            links[i].style.display = 'none';
          }
        }
      }
    })();
  ''';

  static const String _mobileChromeUserAgent =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';

  WebViewController? _controller;
  bool _isLoading = true;
  bool _hasLoadedOnce = false;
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

    final isInstagram = widget.item.isInstagram;
    final normalizedEmbedUrl =
        isInstagram && !embedUrl.endsWith('/') ? '$embedUrl/' : embedUrl;
    final uri = Uri.tryParse(normalizedEmbedUrl);
    if (uri == null || !uri.hasScheme) {
      _isLoading = false;
      _hasWebError = true;
      return;
    }

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..enableZoom(false)
      ..setUserAgent(_mobileChromeUserAgent)
      ..setBackgroundColor(isInstagram ? Colors.white : AppColors.charcoal)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            // Allow the initial embed load/redirects. Once loaded, if Meta forces
            // "Watch on Instagram" (no inline video available), open the app externally
            // instead of loading an Instagram login wall inside our WebView.
            if (isInstagram && _hasLoadedOnce && request.isMainFrame) {
              final next = request.url.toLowerCase();
              final isEmbedFrame =
                  next.contains('instagram.com') && next.contains('/embed');
              if (!isEmbedFrame) {
                _openExternalLink();
                return NavigationDecision.prevent;
              }
            }
            return NavigationDecision.navigate;
          },
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = true;
              _hasWebError = false;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            _hasLoadedOnce = true;
            if (isInstagram) {
              _controller?.runJavaScript(_instagramCleanCssJs).catchError((_) {});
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

    if (item.isInstagram) {
      final screenHeight = MediaQuery.sizeOf(context).height;
      final cardHeight = (screenHeight * 0.62).clamp(440.0, 560.0);

      final instagramCard = Container(
        height: cardHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.12),
          ),
          boxShadow: const [
            BoxShadow(
              color: AppColors.softShadow,
              blurRadius: 22,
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
                _buildInstagramFallback(context),
              if (_controller != null && _isLoading && !_hasWebError)
                ColoredBox(
                  color: Colors.white.withValues(alpha: 0.94),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 2.6,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        item.isInstagramPost
                            ? 'Cargando publicación...'
                            : 'Cargando video...',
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

  Widget _buildInstagramFallback(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final item = widget.item;
    final thumbUrl = (item.thumbnailUrl ?? '').trim();
    final isPost = item.isInstagramPost;

    if (thumbUrl.isNotEmpty) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            thumbUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildInstagramMessageFallback(
              textTheme,
              isPost: isPost,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.55),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                _hasWebError
                    ? 'No pudimos cargar el reproductor aquí. Usa el botón de abajo para verlo en Instagram.'
                    : item.title,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return _buildInstagramMessageFallback(textTheme, isPost: isPost);
  }

  Widget _buildInstagramMessageFallback(
    TextTheme textTheme, {
    required bool isPost,
  }) {
    final message = _hasWebError
        ? 'No pudimos cargar esta publicación dentro de la app. Puedes abrirla abajo en Instagram.'
        : (isPost
              ? 'Publicación de Instagram lista para ver aquí.'
              : 'Video de Instagram listo para reproducir aquí.');

    return Container(
      padding: const EdgeInsets.all(24),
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPost ? Icons.photo_outlined : Icons.play_circle_outline_rounded,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.onSurface,
              height: 1.4,
            ),
          ),
        ],
      ),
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
