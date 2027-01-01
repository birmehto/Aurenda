import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Calm flat tonal placeholder box used while initial data loads.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.radius = Radii.sm,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.colors.surfaceElevated,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class ChannelRailSkeleton extends StatelessWidget {
  const ChannelRailSkeleton({super.key, this.tileWidth = 200, this.count = 4});

  final double tileWidth;
  final int count;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: tileWidth * 3 / 4,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(width: Space.md),
        itemBuilder: (_, _) => SkeletonBox(
          width: tileWidth,
          height: tileWidth * 3 / 4,
          radius: Radii.md,
        ),
      ),
    );
  }
}

class ChannelListSkeleton extends StatelessWidget {
  const ChannelListSkeleton({super.key, this.itemCount = 10, this.padding});

  final int itemCount;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListView.separated(
      padding: padding ?? EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (_, _) =>
          Divider(height: 1, color: colors.border, indent: 16, endIndent: 16),
      itemBuilder: (_, _) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        child: Row(
          children: [
            SkeletonBox(width: 28, height: 14, radius: Radii.xs),
            SizedBox(width: Space.md),
            SkeletonBox(width: 40, height: 40, radius: Radii.sm),
            SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 140, height: 14, radius: Radii.xs),
                  SizedBox(height: 6),
                  SkeletonBox(width: 80, height: 11, radius: Radii.xs),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChannelGridSkeleton extends StatelessWidget {
  const ChannelGridSkeleton({
    super.key,
    this.titleWidth,
    this.crossAxisCount = 2,
    this.itemCount = 8,
    this.padding,
  });

  final double? titleWidth;
  final int crossAxisCount;
  final int itemCount;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (titleWidth != null) ...[
          Padding(
            padding: padding ?? EdgeInsets.zero,
            child: SkeletonBox(
              width: titleWidth!,
              height: 24,
              radius: Radii.xs,
            ),
          ),
          const SizedBox(height: Space.md),
        ],
        Expanded(
          child: GridView.builder(
            padding: padding ?? EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: Space.sm,
              mainAxisSpacing: Space.sm,
              childAspectRatio: 4 / 3,
            ),
            itemCount: itemCount,
            itemBuilder: (_, _) => const SkeletonBox(radius: Radii.md),
          ),
        ),
      ],
    );
  }
}
