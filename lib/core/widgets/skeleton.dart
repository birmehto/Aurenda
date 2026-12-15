import 'package:material_ui/material_ui.dart';

import '../../features/catalog/presentation/widgets/channel_tile.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// A slow, low-contrast shimmer that makes skeletons feel intentional rather
/// than broken. Disabled automatically when the platform asks for reduced
/// motion.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _controller.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce || !widget.enabled) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (!_controller.isAnimating) return child!;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [
              Color(0x00FFFFFF),
              Color(0x14FFFFFF),
              Color(0x00FFFFFF),
            ],
            stops: const [0.3, 0.5, 0.7],
            transform: _SlidingGradient(_controller.value),
          ).createShader(bounds),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SlidingGradient extends GradientTransform {
  const _SlidingGradient(this.progress);
  final double progress;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(
      bounds.width * (progress * 2.4 - 1.2),
      0,
      0,
    );
  }
}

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
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
      ),
    );
  }
}

class ChannelRailSkeleton extends StatelessWidget {
  const ChannelRailSkeleton({super.key, this.tileWidth = 236, this.count = 4});

  final double tileWidth;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: SizedBox(
        height: tileWidth * 3 / 4 + 12,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(width: Space.md),
          itemBuilder: (context, index) =>
              SkeletonBox(width: tileWidth, height: tileWidth * 3 / 4),
        ),
      ),
    );
  }
}

/// Placeholder for a screen whose channel grid is still loading: an optional
/// title bar followed by a shimmering grid of tiles.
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
    return Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titleWidth != null) ...[
            Padding(
              padding: padding ?? EdgeInsets.zero,
              child: SkeletonBox(width: titleWidth!, height: 30),
            ),
            const SizedBox(height: Space.lg),
          ],
          Expanded(
            child: GridView.builder(
              padding: padding ?? EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: Space.md,
                mainAxisSpacing: Space.md,
                childAspectRatio: 4 / 3,
              ),
              itemCount: itemCount,
              itemBuilder: (_, _) => const ChannelTileSkeleton(),
            ),
          ),
        ],
      ),
    );
  }
}
