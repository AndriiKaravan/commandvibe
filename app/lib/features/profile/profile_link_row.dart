import 'package:commandvibe/core/design/tokens.dart';
import 'package:flutter/material.dart';

/// A line of a card that opens a page: icon, name and an arrow.
class ProfileLinkRow extends StatelessWidget {
  const ProfileLinkRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(AppRadius.sm),
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
      child: Row(
        spacing: AppSpacing.sm + 4,
        children: [
          Icon(icon, color: context.glass.accent),
          Expanded(child: Text(label)),
          Icon(Icons.chevron_right, color: context.glass.textSecondary),
        ],
      ),
    ),
  );
}
