import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/mascot_widget.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok = await auth.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    if (!ok && auth.errorMessage != null) {
      _showMessage(auth.errorMessage!, isError: true);
    }
  }

  Future<void> _handleGoogleLogin() async {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final ok = await auth.loginWithGoogle();

    if (!mounted) return;
    if (!ok && auth.errorMessage != null) {
      _showMessage(auth.errorMessage!, isError: false);
    }
  }

  void _showMessage(String message, {required bool isError}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.onSurface,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkStatusBar,
      child: Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Soft lavender top hero with mascot and brand pill
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.primaryContainer, AppColors.surface],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.section,
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                ),
                child: Column(
                  children: [
                    const MascotWidget(variant: MascotVariant.welcome),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLowest,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(color: AppColors.outlineVariant),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.softShadow,
                            blurRadius: 14,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _BrandCloudIcon(),
                          const SizedBox(width: 8),
                          Text(
                            'Volver a Mí',
                            style: textTheme.headlineLarge?.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Text(
                        'Tu espacio seguro para empezar de nuevo',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Auth form card
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.sm,
                  AppSpacing.pageMargin,
                  AppSpacing.section,
                ),
                child: Column(
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.pageMargin),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppButton(
                            label: 'Continuar con Google',
                            variant: AppButtonVariant.secondary,
                            semanticsId: 'btn_google_login',
                            semanticsLabel: 'Continuar con Google',
                            isLoading: false,
                            onPressed: auth.isLoading
                                ? null
                                : _handleGoogleLogin,
                            leading: const _GoogleGIcon(),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(color: AppColors.outlineVariant),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  'o con tu correo',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(color: AppColors.outlineVariant),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Correo electrónico',
                                  style: textTheme.labelMedium,
                                ),
                                const SizedBox(height: 6),
                                Semantics(
                                  identifier: 'input_email',
                                  label: 'Correo electrónico',
                                  textField: true,
                                  child: TextFormField(
                                    key: const Key('input_email'),
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    decoration: const InputDecoration(
                                      hintText: 'hola@ejemplo.com',
                                      prefixIcon: Icon(
                                        Icons.mail_outline_rounded,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                    validator: (value) {
                                      final email = (value ?? '').trim();
                                      if (email.isEmpty) {
                                        return 'Ingresa tu correo electrónico.';
                                      }
                                      if (!email.contains('@') ||
                                          !email.contains('.')) {
                                        return 'Ingresa un correo electrónico válido.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Text(
                                  'Contraseña',
                                  style: textTheme.labelMedium,
                                ),
                                const SizedBox(height: 6),
                                Semantics(
                                  identifier: 'input_password',
                                  label: 'Contraseña',
                                  textField: true,
                                  child: TextFormField(
                                    key: const Key('input_password'),
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    onFieldSubmitted: (_) => _submitLogin(),
                                    decoration: InputDecoration(
                                      hintText: '••••••••',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline_rounded,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Mostrar contraseña'
                                            : 'Ocultar contraseña',
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    validator: (value) {
                                      if ((value ?? '').isEmpty) {
                                        return 'Ingresa tu contraseña.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                AppButton(
                                  label: 'Iniciar sesión',
                                  semanticsId: 'btn_login',
                                  semanticsLabel: 'Iniciar sesión',
                                  isLoading: auth.isLoading,
                                  onPressed: _submitLogin,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '¿Aún no tienes cuenta? ',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        Semantics(
                          identifier: 'btn_go_register',
                          label: 'Regístrate aquí',
                          button: true,
                          child: InkWell(
                            onTap: () => context.push('/register'),
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 4,
                              ),
                              child: Text(
                                'Regístrate aquí',
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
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
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _BrandCloudIcon extends StatelessWidget {
  const _BrandCloudIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(28, 20),
      painter: _BrandCloudPainter(),
    );
  }
}

class _BrandCloudPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cloudPaint = Paint()..color = AppColors.primaryContainer;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(2, 9, 23, 9),
          const Radius.circular(5),
        ),
      )
      ..addOval(Rect.fromCircle(center: const Offset(13, 9), radius: 7))
      ..addOval(Rect.fromCircle(center: const Offset(20, 11), radius: 5));
    canvas.drawPath(path, cloudPaint);

    final star = Path()
      ..moveTo(23, 1.5)
      ..lineTo(24, 4.2)
      ..lineTo(26.5, 5)
      ..lineTo(24, 5.8)
      ..lineTo(23, 8.5)
      ..lineTo(22, 5.8)
      ..lineTo(19.5, 5)
      ..lineTo(22, 4.2)
      ..close();
    canvas.drawPath(star, Paint()..color = AppColors.accentLime);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GoogleGIcon extends StatelessWidget {
  const _GoogleGIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: AppColors.primaryContainer,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        'G',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
