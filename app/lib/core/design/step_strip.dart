import 'package:commandvibe/core/design/tokens.dart';
import 'package:flutter/material.dart';

enum StepProgress { done, current, todo }

class StepItem {
  const StepItem({
    required this.title,
    required this.caption,
    required this.icon,
    required this.state,
    this.onTap,
    this.wrap,
  });

  final String title;
  final String caption;
  final IconData icon;
  final StepProgress state;
  final VoidCallback? onTap;

  /// Wraps the finished card, such as in the target of a tutorial bubble.
  final Widget Function(Widget card)? wrap;
}

/// The setup steps side by side from a tablet up, one under another on a phone.
class StepStrip extends StatelessWidget {
  const StepStrip({super.key, required this.steps});

  final List<StepItem> steps;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final cards = [
        for (final step in steps)
          step.wrap?.call(_StepCard(step: step)) ?? _StepCard(step: step),
      ];
      if (constraints.maxWidth < AppBreakpoints.tablet) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: cards,
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [for (final card in cards) Expanded(child: card)],
        ),
      );
    },
  );
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.step});

  final StepItem step;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final text = Theme.of(context).textTheme;
    final (fill, border, mark) = switch (step.state) {
      StepProgress.done => (
        glass.success.withValues(alpha: 0.12),
        glass.success,
        Icon(Icons.check, size: 18, color: glass.success),
      ),
      StepProgress.current => (
        glass.accentFill.withValues(alpha: 0.6),
        glass.accent,
        null,
      ),
      StepProgress.todo => (glass.solidFill, glass.border, null),
    };
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: step.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: border),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(step.icon, color: border),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      step.title,
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      step.caption,
                      style: text.bodySmall?.copyWith(
                        color: glass.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              ?mark,
            ],
          ),
        ),
      ),
    );
  }
}
