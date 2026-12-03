import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/brand_logo_mark.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 19 — Pedido Confirmado (ilustração de sacola com selo de confirmação).
class OrderConfirmedScreen extends ConsumerWidget {
  const OrderConfirmedScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    final order = state.orders.firstWhere(
      (o) => o.id == orderId,
      orElse: () => state.orders.first,
    );

    return Scaffold(
      backgroundColor: tokens.surface,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) => Scrollbar(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 20, 24, bottomPad + 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - bottomPad - 44).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: BrandLogoMark.confirmedBagIllustration(
                            context: context,
                            size: 126,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Pedido confirmado!',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Recebemos sua compra e já estamos preparando os próximos passos.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 22),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: tokens.canvas,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Column(
                            children: [
                              _RowInfo(
                                label: 'Número do pedido',
                                value: order.orderNumber,
                              ),
                              const SizedBox(height: 8),
                              _RowInfo(
                                label: 'Quantidade de produtos',
                                value: '${order.totalUnits} itens',
                              ),
                              const SizedBox(height: 8),
                              _RowInfo(
                                label: 'Modalidade',
                                value:
                                    order.fulfillmentType ==
                                        FulfillmentType.pickup
                                    ? 'Retirada na loja'
                                    : 'Entrega',
                              ),
                              const SizedBox(height: 8),
                              _RowInfo(
                                label: 'Previsão',
                                value: order.scheduledWindow,
                              ),
                              Divider(height: 20, color: tokens.borderSubtle),
                              _RowInfo(
                                label: 'Valor total',
                                value: Formatters.currency(order.totalAmount),
                                highlight: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.go('/orders/${order.id}');
                            },
                            child: const Text('Acompanhar pedido'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => context.go('/home'),
                            child: const Text('Voltar ao início'),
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
      ),
    );
  }
}

class _RowInfo extends StatelessWidget {
  const _RowInfo({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final style = highlight
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w500,
          );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            label,
            style: (style ?? const TextStyle()).copyWith(
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
              color: highlight ? tokens.textPrimary : tokens.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: (style ?? const TextStyle())
              .copyWith(
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
                color: highlight ? tokens.brandDeep : tokens.textPrimary,
              )
              .tabular,
        ),
      ],
    );
  }
}
