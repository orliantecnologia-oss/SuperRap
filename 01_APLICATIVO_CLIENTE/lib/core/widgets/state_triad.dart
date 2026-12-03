import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../theme/app_tokens.dart';

/// Skeleton loading card grid mirroring final product card geometry.
class AppProductSkeletonGrid extends StatelessWidget {
  const AppProductSkeletonGrid({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: Skeletonizer(
        enabled: true,
        ignorePointers: true,
        effect: reduceMotion
            ? SolidColorEffect(color: tokens.borderSubtle)
            : ShimmerEffect(
                baseColor: tokens.borderSubtle.withValues(alpha: 0.45),
                highlightColor: tokens.surface,
              ),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemBuilder: (context, index) => Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AspectRatio(
                    aspectRatio: 1.25,
                    child: Bone.square(),
                  ),
                  const SizedBox(height: 10),
                  const Bone.text(words: 2),
                  const SizedBox(height: 6),
                  const Bone.text(words: 1, fontSize: 12),
                  const Spacer(),
                  Bone.button(
                    height: 36,
                    borderRadius: BorderRadius.circular(10),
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

/// Empathetic illustrated empty state with subtle breathing animation + single CTA.
class AppEmptyState extends StatefulWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.ctaLabel,
    this.onCta,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? ctaLabel;
  final VoidCallback? onCta;

  @override
  State<AppEmptyState> createState() => _AppEmptyStateState();
}

class _AppEmptyStateState extends State<AppEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final dy = reduceMotion
                    ? 0.0
                    : math.sin(_controller.value * 2 * math.pi) * 4.0;
                return Transform.translate(offset: Offset(0, dy), child: child);
              },
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: tokens.brandSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(widget.icon, size: 40, color: tokens.brandDeep),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              widget.subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (widget.ctaLabel != null && widget.onCta != null) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: widget.onCta,
                child: Text(widget.ctaLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Humanized error recovery view (never shows raw exceptions or stack traces).
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.retryLabel = 'Tentar novamente',
  });

  final String message;
  final VoidCallback onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: tokens.dangerSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.wifiOff,
                size: 32,
                color: tokens.danger,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Não foi possível concluir agora',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(LucideIcons.refreshCw, size: 18),
              label: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
