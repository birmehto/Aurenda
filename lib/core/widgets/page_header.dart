import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../utils/app_layout.dart';

/// The single top-of-screen title block used by every tab except Home, which
/// leads with the brand mark instead. Keeping one implementation means the
/// screen titles share the same padding, line height and action alignment.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    this.spacing = Space.sm,
    this.padding,
  });

  final String title;
  final String? subtitle;

  /// Trailing controls, laid out right-aligned and vertically centred against
  /// the title block.
  final List<Widget> actions;

  /// Gap between the trailing controls.
  final double spacing;

  /// Overrides the default gutter padding when the parent already insets its
  /// children, as the settings list does.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final theme = Theme.of(context);
    final label = subtitle;
    return Padding(
      padding:
          padding ??
          EdgeInsets.fromLTRB(layout.gutter, Space.md, layout.gutter, Space.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.displaySmall),
                ),
                if (label != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            actions[i],
          ],
        ],
      ),
    );
  }
}
