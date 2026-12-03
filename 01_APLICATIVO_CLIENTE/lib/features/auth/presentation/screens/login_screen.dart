import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/brand_logo_mark.dart';
import '../controllers/app_state_controller.dart';

/// TELA 03 — Login (Telefone/e-mail + senha, código OTP e cadastro).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.isSignUpMode = false});

  final bool isSignUpMode;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactController = TextEditingController(
    text: 'rodrigo.almeida@exemplo.com.br',
  );
  final _passwordController = TextEditingController(text: '••••••••');
  bool _obscurePassword = true;
  late bool _signUpMode = widget.isSignUpMode;

  @override
  void dispose() {
    _contactController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submitPasswordLogin() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    ref.read(appStateProvider.notifier).completeLogin(
          phoneOrEmail: _contactController.text.trim(),
        );
    context.go('/select-store');
  }

  void _openForgotPasswordSheet() {
    showCraftBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          MediaQuery.viewInsetsOf(sheetCtx).bottom + 28,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Recuperar acesso',
              style: Theme.of(sheetCtx).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Podemos enviar um código único de acesso para seu telefone ou e-mail cadastrado.',
              style: Theme.of(sheetCtx).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () {
                Navigator.pop(sheetCtx);
                context.push(
                  '/verify-otp?contact=${Uri.encodeComponent(_contactController.text.trim())}',
                );
              },
              child: const Text('Receber código de acesso'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/onboarding'),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Scrollbar(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(24, 8, 24, bottomPad + 28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      BrandLogoMark(size: 36),
                      SizedBox(width: 12),
                      BrandWordmark(compact: true),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _signUpMode
                        ? 'Crie sua conta em segundos'
                        : 'Bom ter você por aqui!',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Entre para aproveitar uma experiência de compras mais inteligente.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _contactController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [
                      AutofillHints.email,
                      AutofillHints.telephoneNumber,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Telefone ou e-mail',
                      hintText: '(11) 98765-4321 ou nome@exemplo.com',
                      prefixIcon: Icon(LucideIcons.user, size: 19),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 5) {
                        return 'Informe seu telefone com DDD ou e-mail válido.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submitPasswordLogin(),
                    decoration: InputDecoration(
                      labelText: 'Senha',
                      hintText: 'Mínimo 6 caracteres',
                      prefixIcon: const Icon(LucideIcons.lock, size: 19),
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? 'Mostrar senha'
                            : 'Ocultar senha',
                        icon: Icon(
                          _obscurePassword
                              ? LucideIcons.eye
                              : LucideIcons.eyeOff,
                          size: 19,
                        ),
                        onPressed: () =>
                            setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 6) {
                        return 'Informe uma senha com pelo menos 6 caracteres.';
                      }
                      return null;
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _openForgotPasswordSheet,
                      child: const Text('Esqueci minha senha'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _submitPasswordLogin,
                    child: Text(_signUpMode ? 'Criar conta e continuar' : 'Entrar'),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(child: Divider(color: tokens.borderSubtle)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          'ou',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: tokens.borderSubtle)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      HapticFeedback.lightImpact();
                      context.push(
                        '/verify-otp?contact=${Uri.encodeComponent(_contactController.text.trim())}',
                      );
                    },
                    icon: const Icon(LucideIcons.messageSquareCode, size: 18),
                    label: const Text('Continuar com código de acesso'),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _signUpMode ? 'Já possui conta?' : 'Ainda não tem conta?',
                        style: theme.textTheme.bodyMedium,
                      ),
                      TextButton(
                        onPressed: () =>
                            setState(() => _signUpMode = !_signUpMode),
                        child: Text(_signUpMode ? 'Entrar' : 'Cadastre-se'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: tokens.brandSoft.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.shieldCheck,
                          size: 18,
                          color: tokens.brandDeep,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Acesso protegido. Seus dados seguem a LGPD e você escolhe suas preferências.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.textPrimary,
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
        ),
      ),
    );
  }
}
