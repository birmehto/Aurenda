import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../../catalog/domain/entities/channel.dart';

/// Top bar floating over the always-black live video surface.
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
    final accent = context.palette.darkAccent;
    final subtitle = [
      categoryName,
      if (queueLength > 1) '${queueIndex + 1} / $queueLength',
    ].join(' · ');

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
          stops: const [0.0, 0.72, 1.0],
          colors: [
            Colors.black.withValues(alpha: 0.88),
            Colors.black.withValues(alpha: 0.60),
            Colors.transparent,
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            FocusIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              iconColor: AppColors.textPrimary,
              backgroundColor: Colors.black.withValues(alpha: 0.45),
              borderColor: Colors.white.withValues(alpha: 0.16),
              onPressed: onBack,
            ),
            const SizedBox(width: Space.sm),
            ChannelLogo(
              name: channel.name,
              logoUrl: channel.logoUrl,
              size: 38,
              showPlate: channel.hasLogo,
              onDarkSurface: true,
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    channel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const LiveBadge(compact: true, onDarkSurface: true),
                      const SizedBox(width: Space.sm),
                      Flexible(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontFeatures: [FontFeature.tabularFigures()],
                            color: AppColors.textSecondary,
                          ),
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
              iconColor: AppColors.textPrimary,
              backgroundColor: Colors.black.withValues(alpha: 0.45),
              borderColor: Colors.white.withValues(alpha: 0.16),
              onPressed: onToggleLock,
            ),
            const SizedBox(width: Space.xs),
            FocusIconButton(
              icon: isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              tooltip: isFavorite ? 'Remove from saved' : 'Save channel',
              iconColor: isFavorite ? accent : AppColors.textPrimary,
              backgroundColor: Colors.black.withValues(alpha: 0.45),
              borderColor: Colors.white.withValues(alpha: 0.16),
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
    final accent = context.palette.darkAccent;
    final hasCustomSpeed = (playbackRate - 1.0).abs() > 0.01;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    final transport = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TransportButton(
          icon: Icons.skip_previous_rounded,
          tooltip: 'Previous channel',
          onPressed: onPrevious,
        ),
        const SizedBox(width: Space.md),
        _TransportButton(
          icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          tooltip: isPlaying ? 'Pause' : 'Play',
          onPressed: onTogglePlay,
          focusNode: playFocusNode,
          primary: true,
          busy: isBuffering && isPlaying,
        ),
        const SizedBox(width: Space.md),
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
        MetaChip(label: categoryName),
        if (channel.number != null) MetaChip(label: 'CH ${channel.number}'),
        if (resolution != null) MetaChip(label: resolution!),
        if (hasCustomSpeed) MetaChip(label: '$playbackRate×'),
        if (canTryBackup)
          FocusableCard(
            onSelect: onTryBackup,
            borderRadius: Radii.xs,
            semanticLabel: 'Switch to backup stream',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.56),
                borderRadius: BorderRadius.circular(Radii.xs),
                border: Border.all(color: accent.withValues(alpha: 0.65)),
              ),
              child: Text(
                'Backup stream',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ),
          ),
      ],
    );

    final controlBg = Colors.black.withValues(alpha: 0.45);
    final controlBorder = Colors.white.withValues(alpha: 0.16);
    final tools = <Widget>[
      FocusIconButton(
        icon: isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
        tooltip: isMuted ? 'Unmute' : 'Mute',
        iconColor: isMuted ? accent : AppColors.textPrimary,
        backgroundColor: controlBg,
        borderColor: controlBorder,
        onPressed: onToggleMute,
      ),
      const SizedBox(width: Space.xs),
      FocusIconButton(
        icon: Icons.list_rounded,
        tooltip: 'Channel guide',
        iconColor: AppColors.textPrimary,
        backgroundColor: controlBg,
        borderColor: controlBorder,
        onPressed: onGuide,
      ),
      const SizedBox(width: Space.xs),
      FocusIconButton(
        icon: Icons.subtitles_outlined,
        tooltip: 'Audio and subtitles',
        iconColor: AppColors.textPrimary,
        backgroundColor: controlBg,
        borderColor: controlBorder,
        onPressed: onTracks,
      ),
      const SizedBox(width: Space.xs),
      FocusIconButton(
        icon: Icons.speed_rounded,
        tooltip: 'Playback speed',
        iconColor: hasCustomSpeed ? accent : AppColors.textPrimary,
        backgroundColor: controlBg,
        borderColor: controlBorder,
        onPressed: onSpeed,
      ),
      const SizedBox(width: Space.xs),
      FocusableCard(
        onSelect: onCycleAspect,
        borderRadius: Radii.md,
        semanticLabel: 'Aspect ratio: $aspectLabel',
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: Space.md),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: controlBg,
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(color: controlBorder),
          ),
          child: Text(
            aspectLabel,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(
        compact ? Space.md : Space.xl,
        Space.xxxl,
        compact ? Space.md : Space.xl,
        Space.md,
      ),
      decoration: BoxDecoration(
        gradient: landscape
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.45),
                  Colors.black.withValues(alpha: 0.90),
                ],
                stops: const [0, 0.4, 1],
              )
            : null,
        color: landscape ? null : Colors.black,
      ),
      child: SafeArea(
        top: false,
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
            if (!compact && hintLabel != null) ...[
              const SizedBox(height: Space.sm),
              Text(
                hintLabel!,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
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
    final accent = context.palette.darkAccent;
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: FocusableCard(
            onSelect: onUnlock,
            borderRadius: Radii.md,
            semanticLabel: 'Unlock player controls',
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.80),
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(color: accent.withValues(alpha: 0.65)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_rounded, size: 17, color: accent),
                  const SizedBox(width: Space.sm),
                  const Text(
                    'Controls locked · Tap to unlock',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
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
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: AppColors.textPrimary),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 88,
                    width: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Radii.xs),
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          Container(
                            color: Colors.white.withValues(alpha: 0.20),
                          ),
                          FractionallySizedBox(
                            heightFactor: normalized,
                            child: Container(color: context.palette.darkAccent),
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
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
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
    final accent = context.palette.darkAccent;
    return IgnorePointer(
      child: Align(
        alignment: forward ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xxxl),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.lg,
              vertical: Space.md,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!forward) ...[
                  Icon(Icons.skip_previous_rounded, size: 20, color: accent),
                  const SizedBox(width: 6),
                ],
                Text(
                  forward ? 'Next channel' : 'Previous channel',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (forward) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.skip_next_rounded, size: 20, color: accent),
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
    final size = primary ? 56.0 : 48.0;
    final palette = context.palette;
    return FocusableCard(
      onSelect: onPressed,
      focusNode: focusNode,
      borderRadius: size / 2,
      semanticLabel: tooltip,
      focusBorderColor: palette.darkAccent,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary
              ? palette.darkButton
              : Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
          border: primary
              ? null
              : Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: busy
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: palette.onButton,
                ),
              )
            : Icon(
                icon,
                size: primary ? 30 : 24,
                color: primary ? palette.onButton : Colors.white,
              ),
      ),
    );
  }
}

class PlayerBufferingPill extends StatelessWidget {
  const PlayerBufferingPill({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.sm,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(Radii.md),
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
                  color: context.palette.darkAccent,
                ),
              ),
              const SizedBox(width: Space.sm),
              const Text(
                'Buffering…',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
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
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChannelLogo(
            name: channel.name,
            logoUrl: channel.logoUrl,
            size: 64,
            showPlate: channel.hasLogo,
            onDarkSurface: true,
          ),
          const SizedBox(height: Space.lg),
          Text(
            channel.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Sora',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: Space.sm),
          Text(
            tryingBackup ? 'Trying backup stream…' : 'Connecting…',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: Space.lg),
          SizedBox(
            width: 140,
            child: LinearProgressIndicator(
              minHeight: 2,
              color: context.palette.darkAccent,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
            ),
          ),
        ],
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
    return Theme(
      data: Theme.of(context).copyWith(
        extensions: [AirlitColors.dark, AppPaletteTheme(context.palette)],
      ),
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.84),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              margin: const EdgeInsets.all(Space.xl),
              padding: const EdgeInsets.all(Space.xl),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(Radii.lg),
                border: Border.all(color: AppColors.borderStrong),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.wifi_tethering_error_rounded,
                    color: AppColors.danger,
                    size: 28,
                  ),
                  const SizedBox(height: Space.md),
                  const Text(
                    'Stream unavailable',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    '$message\n${channel.name}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: Space.lg),
                  Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.sm,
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
                      AppButton(
                        label: 'Back',
                        primary: false,
                        onPressed: onBack,
                      ),
                    ],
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
          padding: const EdgeInsets.only(bottom: 108),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: Space.sm + 2,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ChannelLogo(
                  name: channel.name,
                  logoUrl: channel.logoUrl,
                  size: 36,
                  showPlate: channel.hasLogo,
                  onDarkSurface: true,
                ),
                const SizedBox(width: Space.md),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel.name,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      channel.number == null
                          ? categoryName
                          : 'CH ${channel.number} · $categoryName',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        fontFeatures: [FontFeature.tabularFigures()],
                        color: AppColors.textSecondary,
                      ),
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
              padding: const EdgeInsets.symmetric(
                horizontal: Space.lg,
                vertical: Space.sm,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.80),
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
              child: Text(
                digits,
                style: const TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 3,
                  fontFeatures: [FontFeature.tabularFigures()],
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
    return Text(
      '$hour:$minute',
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
  }
}
