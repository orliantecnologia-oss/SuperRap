import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 14 — Compra Programada (lembrete e revisão, zero cobrança automática).
class ScheduledPurchaseScreen extends ConsumerStatefulWidget {
  const ScheduledPurchaseScreen({super.key});

  @override
  ConsumerState<ScheduledPurchaseScreen> createState() =>
      _ScheduledPurchaseScreenState();
}

class _ScheduledPurchaseScreenState
    extends ConsumerState<ScheduledPurchaseScreen> {
  late ScheduleFrequency _frequency;
  late String _weekday;
  late int _customDays;
  late bool _isPaused;
  bool _initialized = false;

  static const _weekdays = [
    'Segunda',
    'Terça',
    'Quarta',
    'Quinta',
    'Sexta',
    'Sábado',
    'Domingo',
  ];

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final routine = state.scheduledRoutines.first;

    if (!_initialized) {
      _frequency = routine.frequency;
      _weekday = routine.preferredWeekday;
      _customDays = routine.customDays;
      _isPaused = routine.isPaused;
      _initialized = true;
    }

    final catalogMap = {for (final p in state.catalog) p.id: p};
    final basketProducts = routine.productIds
        .map((id) => catalogMap[id])
        .whereType<GroceryProduct>()
        .toList();
    final estTotal = basketProducts.fold(0.0, (s, p) => s + p.effectivePrice);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: const Text('Programe suas compras'),
      ),
      body: ListView(
        padding: edgeToEdgeListPadding(context, horizontal: 20, top: 6),
        children: [
          Text(
            'Organize sua rotina e receba um lembrete na hora certa.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          // Compliance rule banner (zero automatic charge)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.brandSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: tokens.brandPrimary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.shieldCheck, size: 19, color: tokens.brandDeep),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Nenhuma compra será realizada ou cobrada automaticamente. Você sempre revisa e confirma antes.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Cesta selecionada', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              children: [
                for (final p in basketProducts) ...[
                  Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: AppMediaFrame(
                          assetPath: p.image,
                          aspectRatio: 1,
                          borderRadius: 10,
                          excludeFromSemantics: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: theme.textTheme.titleSmall),
                            Text(
                              p.sizeLabel,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        Formatters.currency(p.effectivePrice),
                        style: (theme.textTheme.titleSmall ?? const TextStyle())
                            .tabular,
                      ),
                    ],
                  ),
                  if (p != basketProducts.last)
                    Divider(height: 18, color: tokens.borderSubtle),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Frequência do lembrete', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Semanal'),
                selected: _frequency == ScheduleFrequency.weekly,
                onSelected: (_) =>
                    setState(() => _frequency = ScheduleFrequency.weekly),
              ),
              ChoiceChip(
                label: const Text('Quinzenal'),
                selected: _frequency == ScheduleFrequency.biweekly,
                onSelected: (_) =>
                    setState(() => _frequency = ScheduleFrequency.biweekly),
              ),
              ChoiceChip(
                label: const Text('Mensal'),
                selected: _frequency == ScheduleFrequency.monthly,
                onSelected: (_) =>
                    setState(() => _frequency = ScheduleFrequency.monthly),
              ),
              ChoiceChip(
                label: Text('A cada $_customDays dias'),
                selected: _frequency == ScheduleFrequency.custom,
                onSelected: (_) =>
                    setState(() => _frequency = ScheduleFrequency.custom),
              ),
            ],
          ),
          if (_frequency == ScheduleFrequency.custom) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Intervalo em dias:'),
                Expanded(
                  child: Slider(
                    value: _customDays.toDouble(),
                    min: 5,
                    max: 45,
                    divisions: 40,
                    label: '$_customDays dias',
                    onChanged: (v) => setState(() => _customDays = v.round()),
                  ),
                ),
                Text(
                  '$_customDays d',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Semantics(
            header: true,
            child: Text('Dia preferido', style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _weekdays.map((day) {
              return ChoiceChip(
                label: Text(day),
                selected: _weekday == day,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _weekday = day);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          // Store & Summary Card
          Material(
            color: tokens.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: tokens.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.calendarCheck,
                        size: 18,
                        color: tokens.brandDeep,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Resumo da programação',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Loja: ${state.activeStore.name}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Próximo lembrete: ${_isPaused ? "Pausado" : "${Formatters.shortDate(routine.nextReminderAt)} ($_weekday)"}',
                    style: theme.textTheme.bodyMedium?.tabular,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Valor estimado hoje: ${Formatters.currency(estTotal)}',
                    style: (theme.textTheme.titleSmall ?? const TextStyle())
                        .copyWith(color: tokens.brandDeep)
                        .tabular,
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pausar lembretes temporariamente'),
                    value: _isPaused,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      setState(() => _isPaused = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              notifier.saveScheduledRoutine(
                id: routine.id,
                frequency: _frequency,
                customDays: _customDays,
                weekday: _weekday,
                isPaused: _isPaused,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Programação salva! Enviaremos seu lembrete para revisão.',
                  ),
                ),
              );
            },
            child: const Text('Salvar programação'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              for (final p in basketProducts) {
                notifier.addToCart(p.id);
              }
              context.go('/cart');
            },
            child: const Text('Revisar cesta e adicionar à sacola agora'),
          ),
        ],
      ),
    );
  }
}
