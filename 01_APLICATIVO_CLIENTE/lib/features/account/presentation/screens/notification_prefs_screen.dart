import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 23 — Preferências de Notificações (controles independentes + teto semanal).
class NotificationPrefsScreen extends ConsumerStatefulWidget {
  const NotificationPrefsScreen({super.key});

  @override
  ConsumerState<NotificationPrefsScreen> createState() =>
      _NotificationPrefsScreenState();
}

class _NotificationPrefsScreenState
    extends ConsumerState<NotificationPrefsScreen> {
  late PrivacyAndNotificationPrefs _draft;
  bool _initialized = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    if (!_initialized) {
      _draft = state.prefs;
      _initialized = true;
    }

    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/account'),
        ),
        title: const Text('Suas notificações'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              children: [
                Text(
                  'Você escolhe o que deseja receber.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                _NotifSwitchTile(
                  title: 'Lembretes de reposição',
                  subtitle:
                      'Avisos discretos quando itens recorrentes podem estar perto da hora de repor.',
                  value: _draft.replenishmentAlerts,
                  onChanged: (v) => setState(
                    () => _draft = _draft.copyWith(replenishmentAlerts: v),
                  ),
                ),
                _NotifSwitchTile(
                  title: 'Ofertas personalizadas',
                  subtitle:
                      'Oportunidades válidas na sua loja para produtos que você já consome.',
                  value: _draft.promotionalCommsEnabled,
                  onChanged: (v) => setState(
                    () => _draft = _draft.copyWith(promotionalCommsEnabled: v),
                  ),
                ),
                _NotifSwitchTile(
                  title: 'Atualizações de pedidos',
                  subtitle:
                      'Status de separação, retirada, entrega e aprovação de substituições.',
                  value: _draft.orderUpdates,
                  onChanged: (v) =>
                      setState(() => _draft = _draft.copyWith(orderUpdates: v)),
                ),
                _NotifSwitchTile(
                  title: 'Avisos de compras programadas',
                  subtitle:
                      'Lembrete na data agendada para você revisar e confirmar a cesta.',
                  value: _draft.scheduledReminders,
                  onChanged: (v) => setState(
                    () => _draft = _draft.copyWith(scheduledReminders: v),
                  ),
                ),
                _NotifSwitchTile(
                  title: 'Novidades da loja',
                  subtitle:
                      'Comunicados gerais, horários especiais e campanhas da unidade.',
                  value: _draft.storeNews,
                  onChanged: (v) =>
                      setState(() => _draft = _draft.copyWith(storeNews: v)),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Limite de comunicações por semana',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Respeitamos seu tempo: notificações promocionais não ultrapassam este limite.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 1, label: Text('1 / sem')),
                          ButtonSegment(value: 2, label: Text('2 / sem')),
                          ButtonSegment(value: 3, label: Text('3 / sem')),
                        ],
                        selected: {_draft.maxWeeklyNotifications},
                        onSelectionChanged: (sel) {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _draft = _draft.copyWith(
                              maxWeeklyNotifications: sel.first,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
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
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  await ref
                      .read(appStateProvider.notifier)
                      .updatePrivacyPrefs(_draft);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Preferências salvas.')),
                  );
                  context.pop();
                },
                child: const Text('Salvar preferências'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotifSwitchTile extends StatelessWidget {
  const _NotifSwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tokens.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(title, style: Theme.of(context).textTheme.titleSmall),
            subtitle: Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            value: value,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ),
      ),
    );
  }
}
