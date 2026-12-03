import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/state_triad.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 18 — Checkout ("Finalizar compra") organizado nos 5 blocos canônicos.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String _selectedWindow = 'Hoje, 17h00 – 18h00';
  SubstitutionRule _substitutionRule = SubstitutionRule.chooseCaseByCase;
  PaymentOption? _selectedPaymentOption;

  static const _windows = [
    'Hoje, 17h00 – 18h00',
    'Hoje, 18h30 – 19h30',
    'Amanhã, 09h00 – 10h00',
  ];

  PaymentOption _effectivePaymentOption(StoreLocation store) {
    final current = _selectedPaymentOption;
    if (current != null) {
      if (store.supportsOnlinePayment &&
          (current == PaymentOption.pix || current == PaymentOption.card)) {
        return current;
      }
      if (store.supportsPayOnPickup && current == PaymentOption.payOnPickup) {
        return current;
      }
    }
    return store.supportsOnlinePayment
        ? PaymentOption.pix
        : PaymentOption.payOnPickup;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/cart'),
        ),
        title: const Text('Finalizar compra'),
      ),
      body: state.totalCartItems == 0
          ? AppEmptyState(
              icon: LucideIcons.shoppingBag,
              title: 'Sua sacola está vazia',
              subtitle:
                  'Adicione itens antes de escolher horário, substituição e pagamento.',
              ctaLabel: 'Ver ofertas da loja',
              onCta: () => context.go('/offers'),
            )
          : Column(
              children: [
                Expanded(
                  child: Scrollbar(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        // 1. Local de recebimento
                        _CheckoutSection(
                          number: '1',
                          title: 'Local de recebimento',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    state.fulfillmentType ==
                                            FulfillmentType.pickup
                                        ? LucideIcons.store
                                        : LucideIcons.mapPin,
                                    size: 20,
                                    color: tokens.brandDeep,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          state.fulfillmentType ==
                                                  FulfillmentType.pickup
                                              ? 'Retirada em ${state.activeStore.name}'
                                              : 'Entrega no seu endereço',
                                          style: theme.textTheme.titleSmall,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          state.fulfillmentType ==
                                                  FulfillmentType.pickup
                                              ? state.activeStore.address
                                              : state.deliveryAddress,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (state.activeStore.supportsPickup &&
                                  state.activeStore.supportsDelivery) ...[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Retirar na loja'),
                                      selected: state.fulfillmentType ==
                                          FulfillmentType.pickup,
                                      onSelected: (_) {
                                        HapticFeedback.selectionClick();
                                        notifier.setFulfillmentType(
                                          FulfillmentType.pickup,
                                        );
                                      },
                                    ),
                                    ChoiceChip(
                                      label: const Text('Receber em casa'),
                                      selected: state.fulfillmentType ==
                                          FulfillmentType.delivery,
                                      onSelected: (_) {
                                        HapticFeedback.selectionClick();
                                        notifier.setFulfillmentType(
                                          FulfillmentType.delivery,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                  const SizedBox(height: 14),

                  // 2. Data e horário
                  _CheckoutSection(
                    number: '2',
                    title: 'Data e horário',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _windows.map((w) {
                        return ChoiceChip(
                          label: Text(w),
                          selected: _selectedWindow == w,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedWindow = w);
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Substituição de produtos
                  _CheckoutSection(
                    number: '3',
                    title: 'Substituição de produtos',
                    child: RadioGroup<SubstitutionRule>(
                      groupValue: _substitutionRule,
                      onChanged: (v) {
                        if (v != null) {
                          HapticFeedback.selectionClick();
                          setState(() => _substitutionRule = v);
                        }
                      },
                      child: Column(
                        children: [
                          RadioListTile<SubstitutionRule>(
                            contentPadding: EdgeInsets.zero,
                            value: SubstitutionRule.authorizeSubstitute,
                            activeColor: tokens.brandDeep,
                            title: const Text('Autorizar substitutos'),
                            subtitle: const Text(
                              'Substituir por equivalente com valor próximo e avisar.',
                            ),
                          ),
                          RadioListTile<SubstitutionRule>(
                            contentPadding: EdgeInsets.zero,
                            value: SubstitutionRule.chooseCaseByCase,
                            activeColor: tokens.brandDeep,
                            title: const Text('Quero escolher caso a caso'),
                            subtitle: const Text(
                              'Receba aviso para aprovar ou remover em até 10 min.',
                            ),
                          ),
                          RadioListTile<SubstitutionRule>(
                            contentPadding: EdgeInsets.zero,
                            value: SubstitutionRule.removeUnavailable,
                            activeColor: tokens.brandDeep,
                            title: const Text('Remover item indisponível'),
                            subtitle: const Text(
                              'Ajusta o valor final automaticamente se faltar.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 4. Pagamento
                  _CheckoutSection(
                    number: '4',
                    title: 'Pagamento',
                    child: RadioGroup<PaymentOption>(
                      groupValue: _effectivePaymentOption(state.activeStore),
                      onChanged: (v) {
                        if (v != null) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedPaymentOption = v);
                        }
                      },
                      child: Column(
                        children: [
                          if (state.activeStore.supportsOnlinePayment) ...[
                            RadioListTile<PaymentOption>(
                              contentPadding: EdgeInsets.zero,
                              value: PaymentOption.pix,
                              activeColor: tokens.brandDeep,
                              title: const Text('Pix (código na confirmação)'),
                            ),
                            RadioListTile<PaymentOption>(
                              contentPadding: EdgeInsets.zero,
                              value: PaymentOption.card,
                              activeColor: tokens.brandDeep,
                              title: const Text('Cartão de crédito ou débito'),
                            ),
                          ],
                          if (state.activeStore.supportsPayOnPickup)
                            RadioListTile<PaymentOption>(
                              contentPadding: EdgeInsets.zero,
                              value: PaymentOption.payOnPickup,
                              activeColor: tokens.brandDeep,
                              title: const Text('Pagar na retirada'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 5. Resumo final
                  _CheckoutSection(
                    number: '5',
                    title: 'Resumo final',
                    child: Column(
                      children: [
                        _RowLine(
                          label: 'Itens (${state.totalCartItems})',
                          value: Formatters.currency(state.cartSubtotal),
                        ),
                        const SizedBox(height: 6),
                        _RowLine(
                          label: 'Descontos',
                          value: '- ${Formatters.currency(state.cartDiscount)}',
                        ),
                        Divider(height: 20, color: tokens.borderSubtle),
                        _RowLine(
                          label: 'Total estimado',
                          value: Formatters.currency(state.cartTotal),
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Você verá todos os valores antes de confirmar.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPad + 16),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.borderSubtle)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: state.totalCartItems == 0
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        final created = notifier.confirmOrder(
                          fulfillmentType: state.fulfillmentType,
                          scheduledWindow: _selectedWindow,
                          substitutionRule: _substitutionRule,
                          paymentOption:
                              _effectivePaymentOption(state.activeStore),
                        );
                        context.go('/order-confirmed/${created.id}');
                      },
                child: const Text(
                  'Confirmar pedido',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutSection extends StatelessWidget {
  const _CheckoutSection({
    required this.number,
    required this.title,
    required this.child,
  });

  final String number;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tokens.brandSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    number,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tokens.brandDeep,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 2,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _RowLine extends StatelessWidget {
  const _RowLine({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: style),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: (style ?? const TextStyle())
              .copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w600)
              .tabular,
        ),
      ],
    );
  }
}
