import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_animator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../../catalog/domain/entities/channel.dart';

class PlayerTopBar extends StatelessWidget {
  const PlayerTopBar({
    super.key,
    required this.channel,
    required this.categoryName,
    required this.isFavorite,
    required this.queueIndex,
    required this.queueLength,
    required this.onBack,
    required this.onToggleFavorite,
    required this.onToggleLock,
    this.compact = false,
  });

  final Channel channel;
  final String categoryName;
  final bool isFavorite;
  final int queueIndex;
  final int queueLength;
  final VoidCallback onBack;
  final VoidCallback onToggleFavorite;
  final VoidCallback onToggleLock;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      categoryName,
      if (queueLength > 1) '${queueIndex + 1} / $queueLength',
    ].join('  ·  ');

    return Container(
      padding: EdgeInsets.fromLTRB(
        compact ? Space.md : Space.xl,
        Space.md,
        compact ? Space.md : Space.xl,
        Space.xxl,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: 0.88), Colors.transparent],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            FocusIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              onPressed: onBack,
            ),
            const SizedBox(width: Space.md),
            ChannelLogo(
              name: channel.name,
              logoUrl: channel.logoUrl,
              size: 40,
              showPlate: channel.hasLogo,
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: AppAnimator.duration(context, AppAnimator.normal),
                    child: Text(
                      channel.name,
                      key: ValueKey(channel.id),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const LiveBadge(compact: true),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (!compact) ...[
              const _PlayerClock(),
              const SizedBox(width: Space.md),
            ],
            FocusIconButton(
              icon: Icons.lock_outline_rounded,
              tooltip: 'Lock controls',
              onPressed: onToggleLock,
            ),
            const SizedBox(width: Space.sm),
            FocusIconButton(
              icon: isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              tooltip: isFavorite ? 'Remove favourite' : 'Add favourite',
              iconColor: isFavorite
                  ? AppPaletteTheme.of(context).primaryBright
                  : null,
              onPressed: onToggleFavorite,
            ),
          ],
        ),
      ),
    );
  }
}

class PlayerBottomBar extends StatelessWidget {
  const PlayerBottomBar({
    super.key,
    required this.channel,
    required this.categoryName,
    required this.isPlaying,
    required this.isBuffering,
    required this.isMuted,
    required this.aspectLabel,
    required this.playbackRate,
    required this.resolution,
    required this.canTryBackup,
    required this.playFocusNode,
    required this.onTogglePlay,
    required this.onPrevious,
    required this.onNext,
    required this.onToggleMute,
    required this.onGuide,
    required this.onTracks,
    required this.onSpeed,
    required this.onCycleAspect,
    required this.onTryBackup,
    required this.compact,
    this.hintLabel,
  });

  final Channel channel;
  final String categoryName;
  final bool isPlaying;
  final bool isBuffering;
  final bool isMuted;
  final String aspectLabel;
  final double playbackRate;
  final String? resolution;
  final bool canTryBackup;
  final FocusNode playFocusNode;
  final VoidCallback onTogglePlay;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToggleMute;
  final VoidCallback onGuide;
  final VoidCallback onTracks;
  final VoidCallback onSpeed;
  final VoidCallback onCycleAspect;
  final VoidCallback onTryBackup;
  final bool compact;
  final String? hintLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final hasCustomSpeed = (playbackRate - 1.0).abs() > 0.01;

    final transport = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TransportButton(
          icon: Icons.skip_previous_rounded,
          tooltip: 'Previous channel',
          onPressed: onPrevious,
        ),
        const SizedBox(width: Space.lg),
        _TransportButton(
          icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          tooltip: isPlaying ? 'Pause' : 'Play',
          onPressed: onTogglePlay,
          focusNode: playFocusNode,
          primary: true,
          busy: isBuffering && isPlaying,
        ),
        const SizedBox(width: Space.lg),
        _TransportButton(
          icon: Icons.skip_next_rounded,
          tooltip: 'Next channel',
          onPressed: onNext,
        ),
      ],
    );

    final info = Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        MetaChip(label: categoryName, icon: Icons.live_tv_rounded),
        if (channel.number != null)
          MetaChip(label: 'CH ${channel.number}', icon: Icons.tag_rounded),
        if (resolution != null)
          MetaChip(label: resolution!, icon: Icons.hd_outlined),
        if (hasCustomSpeed)
          MetaChip(label: '$playbackRate×', icon: Icons.speed_rounded),
        if (canTryBackup)
          FocusableCard(
            onSelect: onTryBackup,
            borderRadius: Radii.pill,
            scale: 1.03,
            semanticLabel: 'Switch to backup stream',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppPaletteTheme.of(context).primary
                    .withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.swap_horiz_rounded,
                    size: 13,
                    color: AppColors.primaryBright,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Backup stream',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBright,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );

    final tools = <Widget>[
      FocusIconButton(
        icon: isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
        tooltip: isMuted ? 'Unmute' : 'Mute',
        iconColor: isMuted ? AppPaletteTheme.of(context).primaryBright : null,
        onPressed: onToggleMute,
      ),
      const SizedBox(width: Space.sm),
      FocusIconButton(
        icon: Icons.list_rounded,
        tooltip: 'Channel guide',
        onPressed: onGuide,
      ),
      const SizedBox(width: Space.sm),
      FocusIconButton(
        icon: Icons.subtitles_outlined,
        tooltip: 'Audio and subtitles',
        onPressed: onTracks,
      ),
      const SizedBox(width: Space.sm),
      FocusIconButton(
        icon: Icons.speed_rounded,
        tooltip: 'Playback speed',
        iconColor: hasCustomSpeed
            ? AppPaletteTheme.of(context).primaryBright
            : null,
        onPressed: onSpeed,
      ),
      const SizedBox(width: Space.sm),
      _PillButton(
        label: aspectLabel,
        tooltip: 'Aspect ratio',
        onPressed: onCycleAspect,
      ),
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(
        compact ? Space.md : Space.xxl,
        Space.xxl,
        compact ? Space.md : Space.xxl,
        Space.lg,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: landscape
              ? [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.35),
                  Colors.black.withValues(alpha: 0.88),
                ]
              : [Colors.transparent, Colors.transparent],
          stops: landscape ? const [0.0, 0.35, 1.0] : const [0.0, 1.0],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.md,
            Space.lg,
            Space.md,
          ),
          decoration: BoxDecoration(
            gradient: landscape
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xF2131A26), Color(0xF2070B12)],
                  ),
            color: landscape ? Colors.transparent : null,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(
              color: landscape ? Colors.transparent : AppColors.borderStrong,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              info,
              const SizedBox(height: Space.md),
              if (compact) ...[
                Center(child: transport),
                const SizedBox(height: Space.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: tools),
                ),
              ] else
                Row(children: [transport, const Spacer(), ...tools]),
              if (!compact) ...[
                const SizedBox(height: Space.sm),
                Text(
                  hintLabel ?? 'Double-tap sides or press ◀ ▶ to switch channels  ·  Swipe right edge for volume',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.textFaint,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: FocusableCard(
        onSelect: onPressed,
        borderRadius: Radii.pill,
        scale: 1.04,
        semanticLabel: '$tooltip: $label',
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontSize: 12, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class LockedControlsPill extends StatelessWidget {
  const LockedControlsPill({super.key, required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: FocusableCard(
            onSelect: onUnlock,
            borderRadius: Radii.pill,
            scale: 1.04,
            semanticLabel: 'Unlock player controls',
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(
                  color: AppPaletteTheme.of(context).primary
                      .withValues(alpha: 0.45),
                ),
                boxShadow: Elevation.card,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_rounded,
                    size: 16,
                    color: AppColors.primaryBright,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Locked  ·  Tap to unlock',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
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

class PlayerVolumeHud extends StatelessWidget {
  const PlayerVolumeHud({super.key, required this.volume});

  final double volume;

  @override
  Widget build(BuildContext context) {
    final normalized = (volume / 100).clamp(0.0, 1.0);
    final icon = normalized <= 0
        ? Icons.volume_off_rounded
        : normalized < 0.5
        ? Icons.volume_down_rounded
        : Icons.volume_up_rounded;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.centerRight,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(right: Space.xl),
            child: Container(
              width: 44,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: AppColors.textPrimary),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 92,
                    width: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Radii.pill),
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          Container(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          FractionallySizedBox(
                            heightFactor: normalized,
                            child: Container(
                              color: AppPaletteTheme.of(context).primaryBright,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${volume.round()}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                      color: AppColors.textSecondary,
                    ),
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

class PlayerDoubleTapHud extends StatelessWidget {
  const PlayerDoubleTapHud({super.key, required this.forward});

  final bool forward;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: forward ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xxxl),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(Radii.pill),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!forward) ...[
                  const Icon(
                    Icons.skip_previous_rounded,
                    size: 20,
                    color: AppColors.primaryBright,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  forward ? 'Next channel' : 'Previous channel',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (forward) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.skip_next_rounded,
                    size: 20,
                    color: AppColors.primaryBright,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.primary = false,
    this.focusNode,
    this.busy = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool primary;
  final FocusNode? focusNode;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final size = primary ? 62.0 : 46.0;
    return FocusableCard(
      onSelect: onPressed,
      focusNode: focusNode,
      borderRadius: size / 2,
      scale: 1.07,
      semanticLabel: tooltip,
      focusBorderColor: primary
          ? AppPaletteTheme.of(context).primaryBright
          : null,
      child: AnimatedContainer(
        duration: AppAnimator.normal,
        curve: AppAnimator.emphasized,
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: primary ? AppPaletteTheme.of(context).buttonGradient : null,
          color: primary ? null : Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
          border: Border.all(
            color: primary ? Colors.transparent : AppColors.borderStrong,
          ),
          boxShadow: primary
              ? [
                  BoxShadow(
                    color: AppPaletteTheme.of(context).primary
                        .withValues(alpha: 0.32),
                    blurRadius: 22,
                    spreadRadius: 1,
                  ),
                  ...Elevation.card,
                ]
              : Elevation.card,
        ),
        child: busy
            ? SizedBox(
                width: size * 0.34,
                height: size * 0.34,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: primary
                      ? AppPaletteTheme.of(context).onButton
                      : Colors.white,
                ),
              )
            : Icon(
                icon,
                size: primary ? 32 : 24,
                color: primary
                    ? AppPaletteTheme.of(context).onButton
                    : Colors.white,
              ),
      ),
    );
  }
}

class _TuningRing extends StatefulWidget {
  const _TuningRing();

  @override
  State<_TuningRing> createState() => _TuningRingState();
}

class _TuningRingState extends State<_TuningRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppAnimator.prefersReducedMotion(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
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
        final pulse = Curves.easeInOut.transform(_controller.value);
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 128 + pulse * 12,
              height: 128 + pulse * 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(
                      alpha: 0.10 + pulse * 0.12,
                    ),
                    blurRadius: 34,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(
              width: 136,
              height: 136,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                strokeCap: StrokeCap.round,
                color: AppColors.primaryBright,
                backgroundColor: AppColors.borderStrong,
              ),
            ),
          ],
        );
      },
    );
  }
}

class PlayerBufferingPill extends StatelessWidget {
  const PlayerBufferingPill({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPaletteTheme.of(context);
    return IgnorePointer(
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: palette.primaryBright,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Buffering…',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlayerLoadingOverlay extends StatelessWidget {
  const PlayerLoadingOverlay({
    super.key,
    required this.channel,
    required this.tryingBackup,
  });

  final Channel channel;
  final bool tryingBackup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: AppAnimator.duration(context, AppAnimator.slow),
        curve: AppAnimator.standard,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.scale(scale: 0.96 + (0.04 * value), child: child),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 136,
                height: 136,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const _TuningRing(),
                    Container(
                      width: 104,
                      height: 104,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceHigh,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: ChannelLogo(
                        name: channel.name,
                        logoUrl: channel.logoUrl,
                        size: 72,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Space.xl),
              Text(
                tryingBackup ? 'Trying a backup stream' : 'Tuning in',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.textMuted,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: Space.xs),
              Text(
                channel.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlayerErrorOverlay extends StatelessWidget {
  const PlayerErrorOverlay({
    super.key,
    required this.channel,
    required this.message,
    required this.retryFocusNode,
    required this.onRetry,
    required this.onNext,
    required this.onBack,
    this.canGoNext = true,
    this.canTryBackup = false,
    this.onTryBackup,
  });

  final Channel channel;
  final String message;
  final FocusNode retryFocusNode;
  final VoidCallback onRetry;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final bool canGoNext;
  final bool canTryBackup;
  final VoidCallback? onTryBackup;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.72),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(Space.xl),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(Radii.lg),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 40,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Icon(
                    Icons.wifi_tethering_error_rounded,
                    color: AppColors.danger,
                    size: 26,
                  ),
                ),
                const SizedBox(height: Space.lg),
                Text(
                  'Stream unavailable',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: Space.sm),
                Text(
                  '$message\n${channel.name}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: Space.xl),
                Wrap(
                  spacing: Space.md,
                  runSpacing: Space.md,
                  alignment: WrapAlignment.center,
                  children: [
                    AppButton(
                      label: 'Retry',
                      icon: Icons.refresh_rounded,
                      focusNode: retryFocusNode,
                      autofocus: true,
                      onPressed: onRetry,
                    ),
                    if (canGoNext)
                      AppButton(
                        label: 'Next channel',
                        primary: false,
                        onPressed: onNext,
                      ),
                    if (canTryBackup)
                      AppButton(
                        label: 'Backup stream',
                        primary: false,
                        onPressed: onTryBackup ?? onRetry,
                      ),
                    AppButton(label: 'Back', primary: false, onPressed: onBack),
                  ],
                ),
              ],
            ),
          ).appScaleIn(begin: 0.94),
        ),
      ),
    );
  }
}

class ZapToast extends StatelessWidget {
  const ZapToast({
    super.key,
    required this.channel,
    required this.categoryName,
  });

  final Channel channel;
  final String categoryName;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 120),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(Radii.lg),
              border: Border.all(
                color: AppPaletteTheme.of(context).primary
                    .withValues(alpha: 0.3),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ChannelLogo(
                  name: channel.name,
                  logoUrl: channel.logoUrl,
                  size: 38,
                  showPlate: channel.hasLogo,
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      channel.number == null
                          ? categoryName
                          : 'CH ${channel.number}  •  $categoryName',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ChannelDigitsOverlay extends StatelessWidget {
  const ChannelDigitsOverlay({super.key, required this.digits});

  final String digits;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topRight,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Text(
                digits,
                style: const TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerClock extends StatefulWidget {
  const _PlayerClock();

  @override
  State<_PlayerClock> createState() => _PlayerClockState();
}

class _PlayerClockState extends State<_PlayerClock> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.schedule_rounded,
          size: 14,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: 6),
        Text(
          '$hour:$minute',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
