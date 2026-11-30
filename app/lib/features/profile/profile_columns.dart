import 'package:commandvibe/core/design/tokens.dart';
import 'package:flutter/material.dart';

/// The profile's cards in two columns when there is room, one after the other when there is not.
class ProfileColumns extends StatelessWidget {
  const ProfileColumns({super.key, required this.left, required this.right});

  final List<Widget> left;
  final List<Widget> right;

  static const _twoColumnsFrom = 760.0;

  Widget _column(List<Widget> cards) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: cards,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < _twoColumnsFrom) {
        return _column([...left, ...right]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Expanded(child: _column(left)),
          Expanded(child: _column(right)),
        ],
      );
    },
  );
}
