import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../utils/app_layout.dart';

/// Consistent top-of-screen title block across secondary tabs.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    this.spacing = Space.xs,
    this.padding,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final double spacing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final label = subtitle;
    return Padding(
      padding:
          padding ??
          EdgeInsets.fromLTRB(layout.gutter, Space.lg, layout.gutter, Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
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
