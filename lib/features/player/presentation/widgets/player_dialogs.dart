import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_animator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../application/playback_controller.dart';
import '../../domain/track_selection.dart';

Future<void> showChannelGuide(
  BuildContext context,
  PlaybackController controller,
  String Function(int index) categoryNameFor,
) {
  final currentIndex = controller.index;
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Channel guide',
    barrierColor: Colors.black.withValues(alpha: 0.62),
    transitionDuration: AppAnimator.duration(context, AppAnimator.overlay),
    pageBuilder: (context, animation, secondary) {
      final width = math.min(420.0, MediaQuery.sizeOf(context).width * 0.9);
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: AppColors.surface,
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.xl,
                      Space.lg,
                      Space.sm,
                      Space.sm,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Channel guide',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${controller.queue.length} channels in this list',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        FocusIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Close guide',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.sm,
                        vertical: Space.sm,
                      ),
                      itemCount: controller.queue.length,
                      itemBuilder: (context, index) {
                        final channel = controller.queue[index];
                        final selected = index == currentIndex;
                        return FocusableCard(
                          onSelect: () {
                            Navigator.of(context).pop();
                            controller.playAt(index);
                          },
                          autofocus: selected,
                          borderRadius: Radii.sm,
                          scale: 1.02,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: selected ? AppColors.surfaceHigh : null,
                              borderRadius: BorderRadius.circular(Radii.sm),
                            ),
                            child: Row(
                              children: [
                                ChannelLogo(
                                  name: channel.name,
                                  logoUrl: channel.logoUrl,
                                  size: 38,
                                  showPlate: channel.hasLogo,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        channel.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: selected
                                              ? AppPaletteTheme.of(context).primaryBright
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        categoryNameFor(index),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                                if (channel.number != null)
                                  Text(
                                    '${channel.number}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                if (selected) ...[
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.graphic_eq_rounded,
                                    size: 16,
                                    color: AppColors.live,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppAnimator.emphasized,
        reverseCurve: AppAnimator.exit,
      );
      return SlideTransition(
        position: Tween(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}

Future<void> showSpeedSelection(
  BuildContext context,
  PlaybackController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(Space.xl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Playback speed',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  FocusIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    size: 38,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: Space.md),
              for (final rate in PlaybackController.supportedRates)
                _TrackRow(
                  label: rate == 1.0 ? '1×  (Normal)' : '$rate×',
                  selected: (controller.playbackRate - rate).abs() < 0.01,
                  onSelect: () {
                    controller.setPlaybackRate(rate);
                    Navigator.of(context).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showTrackSelection(
  BuildContext context,
  PlaybackController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(Space.xl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Audio & subtitles',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  FocusIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    size: 38,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: Space.md),
              Flexible(
                // Rebuild while the dialog is open so tracks that enumerate
                // just after playback starts appear without reopening it.
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) {
                    final audioTracks = selectableAudioTracks(
                      controller.audioTracks,
                    );
                    final subtitleTracks = selectableSubtitleTracks(
                      controller.subtitleTracks,
                    );
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionLabel('Audio'),
                          if (audioTracks.isEmpty)
                            const _TrackNote(
                              'This stream does not expose selectable audio tracks.',
                            )
                          else
                            for (var i = 0; i < audioTracks.length; i++)
                              _TrackRow(
                                label: trackLabel(
                                  language: audioTracks[i].language,
                                  title: audioTracks[i].title,
                                  codec: audioTracks[i].codec,
                                  fallback: 'Audio track ${i + 1}',
                                ),
                                selected:
                                    controller.selectedAudio?.id ==
                                    audioTracks[i].id,
                                onSelect: () {
                                  controller.selectAudio(audioTracks[i]);
                                  Navigator.of(context).pop();
                                },
                              ),
                          const SizedBox(height: Space.lg),
                          const _SectionLabel('Subtitles'),
                          _TrackRow(
                            label: 'Off',
                            selected: subtitlesAreOff(
                              controller.selectedSubtitle,
                            ),
                            onSelect: () {
                              controller.disableSubtitles();
                              Navigator.of(context).pop();
                            },
                          ),
                          if (subtitleTracks.isEmpty)
                            const _TrackNote(
                              'No embedded subtitle tracks in this stream. '
                              'Burn-in captions still show.',
                            )
                          else
                            for (var i = 0; i < subtitleTracks.length; i++)
                              _TrackRow(
                                label: trackLabel(
                                  language: subtitleTracks[i].language,
                                  title: subtitleTracks[i].title,
                                  codec: subtitleTracks[i].codec,
                                  fallback: 'Subtitle track ${i + 1}',
                                ),
                                selected:
                                    controller.selectedSubtitle?.id ==
                                    subtitleTracks[i].id,
                                onSelect: () {
                                  controller.selectSubtitle(subtitleTracks[i]);
                                  Navigator.of(context).pop();
                                },
                              ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TrackNote extends StatelessWidget {
  const _TrackNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Text(message, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.label,
    required this.selected,
    required this.onSelect,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: FocusableCard(
        onSelect: onSelect,
        borderRadius: Radii.sm,
        scale: 1.02,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceHigh : Colors.transparent,
            borderRadius: BorderRadius.circular(Radii.sm),
            border: Border.all(
              color: selected
                  ? AppPaletteTheme.of(context).primary
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: selected
                        ? AppPaletteTheme.of(context).primaryBright
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_rounded,
                  size: 17,
                  color: AppPaletteTheme.of(context).primaryBright,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
