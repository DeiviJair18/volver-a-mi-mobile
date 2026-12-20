import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _consentAccepted = false;
  bool _obscurePassword = true;
  bool _showConsentError = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState?.validate() ?? false;
    setState(() => _showConsentError = !_consentAccepted);
    if (!formValid || !_consentAccepted) {
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      passwordConfirmation: _confirmPasswordController.text,
      consentAccepted: _consentAccepted,
    );

    if (!mounted) return;
    if (!ok && auth.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(auth.errorMessage!),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }

  Future<void> _handleGoogleRegister() async {
    FocusScope.of(context).unfocus();
    if (!_consentAccepted) {
      setState(() => _showConsentError = true);
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.loginWithGoogle();
    if (!mounted) return;
    if (!ok && auth.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(auth.errorMessage!),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Curved Indigo/Lavender Header with translucent bubbles
              CurvedGradientHeader(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Semantics(
                          identifier: 'btn_back_login',
                          label: 'Volver al inicio de sesión',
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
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
                                '100% privado',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Crea tu espacio seguro',
                      style: textTheme.headlineLarge?.copyWith(
                        color: AppColors.onPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Empieza tu proceso a tu ritmo y con acompañamiento empático.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onPrimary.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),

              // Elevated Form Body
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.xl,
                  AppSpacing.pageMargin,
                  AppSpacing.section,
                ),
                child: AppCard(
                  padding: const EdgeInsets.all(AppSpacing.pageMargin),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppButton(
                          label: 'Continuar con Google',
                          variant: AppButtonVariant.secondary,
                          semanticsId: 'btn_google_register',
                          onPressed: auth.isLoading
                              ? null
                              : _handleGoogleRegister,
                          leading: Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'G',
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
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
                                'o regístrate con tu correo',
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
                        Text('Tu nombre', style: textTheme.labelMedium),
                        const SizedBox(height: 6),
                        _SoftInputWrapper(
                          child: Semantics(
                            identifier: 'input_name',
                            label: 'Nombre',
                            textField: true,
                            child: TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                hintText: 'Tu nombre o apodo',
                                prefixIcon: Icon(
                                  Icons.person_outline_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              validator: (value) {
                                if ((value ?? '').trim().length < 2) {
                                  return 'Ingresa tu nombre.';
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Correo electrónico',
                          style: textTheme.labelMedium,
                        ),
                        const SizedBox(height: 6),
                        _SoftInputWrapper(
                          child: Semantics(
                            identifier: 'input_register_email',
                            label: 'Correo electrónico de registro',
                            textField: true,
                            child: TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                hintText: 'hola@ejemplo.com',
                                prefixIcon: Icon(
                                  Icons.mail_outline_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              validator: (value) {
                                final email = (value ?? '').trim();
                                if (email.isEmpty || !email.contains('@')) {
                                  return 'Ingresa un correo electrónico válido.';
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text('Contraseña', style: textTheme.labelMedium),
                        const SizedBox(height: 6),
                        _SoftInputWrapper(
                          child: Semantics(
                            identifier: 'input_register_password',
                            label: 'Contraseña de registro',
                            textField: true,
                            child: TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                hintText: 'Mínimo 8 caracteres',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                  color: AppColors.primary,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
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
                                if ((value ?? '').length < 8) {
                                  return 'La contraseña debe tener al menos 8 caracteres.';
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Confirmar contraseña',
                          style: textTheme.labelMedium,
                        ),
                        const SizedBox(height: 6),
                        _SoftInputWrapper(
                          child: Semantics(
                            identifier: 'input_register_password_confirmation',
                            label: 'Confirmar contraseña',
                            textField: true,
                            child: TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                hintText: 'Repite tu contraseña',
                                prefixIcon: Icon(
                                  Icons.lock_outline_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              validator: (value) {
                                if (value != _passwordController.text) {
                                  return 'Las contraseñas no coinciden.';
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Semantics(
                          identifier: 'checkbox_consent',
                          label:
                              'Acepto el consentimiento informado y privacidad',
                          checked: _consentAccepted,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLow,
                              borderRadius: BorderRadius.circular(
                                AppRadii.regular,
                              ),
                              border: Border.all(
                                color: _showConsentError
                                    ? AppColors.error
                                    : AppColors.primaryContainer,
                                width: 1.3,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Checkbox(
                                  value: _consentAccepted,
                                  activeColor: AppColors.primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      _consentAccepted = value ?? false;
                                      if (_consentAccepted) {
                                        _showConsentError = false;
                                      }
                                    });
                                  },
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Text(
                                      'Entiendo que Volver a Mí es un espacio de acompañamiento emocional privado que no reemplaza la terapia profesional, y acepto el cuidado cifrado de mi historia.',
                                      style: textTheme.bodyMedium?.copyWith(
                                        fontSize: 13,
                                        color: AppColors.onTertiaryContainer,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_showConsentError) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Debes aceptar el consentimiento para continuar.',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        AppButton(
                          label: 'Crear cuenta',
                          semanticsId: 'btn_register',
                          isLoading: auth.isLoading,
                          onPressed: _submitRegister,
                        ),
                      ],
                    ),
                  ),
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

class _SoftInputWrapper extends StatelessWidget {
  const _SoftInputWrapper({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E5B5CE6),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
