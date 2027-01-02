import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Shared single-controller shimmer scope so every nested [SkeletonBox] sweeps
/// smoothly in sync using one animation ticker. Automatically stays static when
/// the user enables reduced motion.
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  );

  bool _running = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable && _running) {
      _controller.stop();
      _running = false;
    } else if (!disable && !_running) {
      _controller.repeat();
      _running = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = colors.surfaceElevated;
    final highlightColor = isDark
        ? Color.alphaBlend(Colors.white.withValues(alpha: 0.08), baseColor)
        : Color.alphaBlend(Colors.white.withValues(alpha: 0.72), baseColor);

    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = -1.4 + (_controller.value * 2.8);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(slide - 0.8, -0.2),
            end: Alignment(slide + 0.8, 0.2),
            colors: [baseColor, highlightColor, baseColor],
            stops: const [0.15, 0.5, 0.85],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

/// Tonal placeholder box used while initial data loads.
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
  const ChannelRailSkeleton({super.key, this.tileWidth = 176, this.count = 3});

  final double tileWidth;
  final int count;

  @override
  Widget build(BuildContext context) {
    final stageHeight = tileWidth * 9 / 16;
    return SizedBox(
      height: stageHeight + 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(width: Space.md),
        itemBuilder: (_, _) => SizedBox(
          width: tileWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(
                width: tileWidth,
                height: stageHeight,
                radius: Radii.md,
              ),
              const SizedBox(height: Space.sm),
              SkeletonBox(width: tileWidth * 0.72, height: 13, radius: Radii.xs),
              const SizedBox(height: 6),
              SkeletonBox(width: tileWidth * 0.44, height: 10, radius: Radii.xs),
            ],
          ),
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
    return SkeletonShimmer(
      child: ListView.separated(
        padding: padding ?? EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, _) =>
            Divider(height: 1, color: colors.border, indent: 16, endIndent: 16),
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Space.lg,
            vertical: Space.md,
          ),
          child: Row(
            children: [
              SkeletonBox(width: 28, height: 14, radius: Radii.xs),
              SizedBox(width: Space.md),
              SkeletonBox(width: 56, height: 36, radius: Radii.sm),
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
    return SkeletonShimmer(
      child: Column(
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
                crossAxisSpacing: Space.md,
                mainAxisSpacing: Space.lg,
                childAspectRatio: 16 / 12,
              ),
              itemCount: itemCount,
              itemBuilder: (_, _) => const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: SkeletonBox(radius: Radii.md)),
                  SizedBox(height: Space.sm),
                  SkeletonBox(width: 108, height: 13, radius: Radii.xs),
                  SizedBox(height: 6),
                  SkeletonBox(width: 68, height: 10, radius: Radii.xs),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
