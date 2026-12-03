import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../controllers/app_state_controller.dart';

/// TELA 04 — Verificação de Acesso (OTP 6 dígitos com foco automático e temporizador).
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key, required this.contact});

  final String contact;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  int _secondsLeft = 45;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 45);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _confirmCode() {
    final code = _codeController.text.trim();
    if (code.length < 6) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Digite os 6 dígitos do código de verificação.'),
        ),
      );
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.mediumImpact();
    ref.read(appStateProvider.notifier).completeLogin(phoneOrEmail: widget.contact);
    context.go('/select-store');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;
    final digits = _codeController.text;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/login'),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) => Scrollbar(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(24, 8, 24, bottomPad + 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - bottomPad - 32).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 52,
                            height: 52,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: tokens.brandSoft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              LucideIcons.shieldCheck,
                              size: 26,
                              color: tokens.brandDeep,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Vamos confirmar seu acesso.',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Enviamos um código de verificação para ${widget.contact.orPlaceholder("seu contato informado")}.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          height: 56,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              IgnorePointer(
                                child: ExcludeSemantics(
                                  child: Row(
                                    children: List.generate(6, (index) {
                                      final char = index < digits.length
                                          ? digits[index]
                                          : '';
                                      final isActive =
                                          index == digits.length.clamp(0, 5);
                                      return Expanded(
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          margin: EdgeInsets.only(
                                            right: index < 5 ? 8 : 0,
                                          ),
                                          height: 56,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: tokens.surface,
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            border: Border.all(
                                              color: isActive
                                                  ? tokens.brandPrimary
                                                  : tokens.borderSubtle,
                                              width: isActive ? 2.0 : 1.2,
                                            ),
                                          ),
                                          child: Text(
                                            char,
                                            style:
                                                (theme
                                                            .textTheme
                                                            .headlineMedium ??
                                                        const TextStyle())
                                                    .tabular,
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: Semantics(
                                  textField: true,
                                  label: 'Código de verificação de 6 dígitos',
                                  excludeSemantics: true,
                                  child: TextField(
                                    controller: _codeController,
                                    focusNode: _focusNode,
                                    autofocus: true,
                                    maxLength: 6,
                                    showCursor: false,
                                    enableInteractiveSelection: false,
                                    style: const TextStyle(
                                      color: Colors.transparent,
                                      fontSize: 20,
                                    ),
                                    keyboardType: TextInputType.number,
                                    autofillHints: const [
                                      AutofillHints.oneTimeCode,
                                    ],
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(6),
                                    ],
                                    onChanged: (v) {
                                      setState(() {});
                                      if (v.length == 6) {
                                        HapticFeedback.selectionClick();
                                      }
                                    },
                                    decoration: const InputDecoration(
                                      filled: false,
                                      counterText: '',
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Não recebeu o código?',
                              style: theme.textTheme.bodyMedium,
                            ),
                            _secondsLeft > 0
                                ? Text(
                                    'Reenviar em 00:${_secondsLeft.toString().padLeft(2, '0')}',
                                    style:
                                        (theme.textTheme.bodySmall ??
                                                const TextStyle())
                                            .tabular,
                                  )
                                : TextButton(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      _startTimer();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text('Novo código enviado!'),
                                        ),
                                      );
                                    },
                                    child: const Text('Enviar novamente'),
                                  ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              _codeController.text = '482910';
                              setState(() {});
                            },
                            icon: const Icon(LucideIcons.wandSparkles, size: 15),
                            label: const Text(
                              'Preencher código de demonstração',
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: FilledButton(
                        onPressed: _confirmCode,
                        child: const Text('Confirmar código'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
