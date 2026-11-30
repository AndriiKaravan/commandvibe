import 'package:commandvibe/core/design/tokens.dart';
import 'package:flutter/material.dart';

/// One column of an [AppTable]: a fixed [width], or a share ([flex]) of what is left.
class AppTableColumn {
  const AppTableColumn({
    required this.label,
    this.flex = 1,
    this.width,
    this.alignEnd = false,
    this.hideOnMobile = false,
  });

  final String label;
  final int flex;
  final double? width;
  final bool alignEnd;

  /// Dropped where the table is narrower than a tablet, so the rest stays readable.
  final bool hideOnMobile;
}

/// A table of widgets with a header, for rankings and journals.
///
/// The columns are chosen by the width the table is given, not by the screen: a narrow card on a large
/// screen drops its side columns too.
class AppTable extends StatelessWidget {
  const AppTable({
    super.key,
    required this.columns,
    required this.rows,
    this.highlightedRow,
  }) : assert(columns.length > 0, 'A table needs columns');

  final List<AppTableColumn> columns;

  /// One list of cells per row, in the order of [columns].
  final List<List<Widget>> rows;

  /// The row of the person looking.
  final int? highlightedRow;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final text = Theme.of(context).textTheme;
    assert(
      rows.every((row) => row.length == columns.length),
      'Every row needs one cell per column',
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < AppBreakpoints.tablet;
        final shown = [
          for (var i = 0; i < columns.length; i++)
            if (!(narrow && columns[i].hideOnMobile)) i,
        ];
        Widget cell(int column, Widget child) {
          final spec = columns[column];
          final aligned = Align(
            alignment: spec.alignEnd
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: child,
          );
          return spec.width == null
              ? Expanded(flex: spec.flex, child: aligned)
              : SizedBox(width: spec.width, child: aligned);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  for (final column in shown)
                    cell(
                      column,
                      Text(
                        columns[column].label,
                        style: text.bodySmall?.copyWith(
                          color: glass.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (var r = 0; r < rows.length; r++)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: r == highlightedRow
                      ? glass.accentFill.withValues(alpha: 0.5)
                      : null,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: r == highlightedRow
                      ? null
                      : Border(top: BorderSide(color: glass.border)),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        for (final column in shown)
                          cell(column, rows[r][column]),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
