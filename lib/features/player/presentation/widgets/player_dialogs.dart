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
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Channel guide',
    barrierColor: Colors.black.withValues(alpha: 0.62),
    transitionDuration: AppAnimator.duration(context, AppAnimator.overlay),
    pageBuilder: (context, animation, secondary) => _ChannelGuide(
      controller: controller,
      categoryNameFor: categoryNameFor,
      initialIndex: controller.index,
    ),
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

class _ChannelGuide extends StatefulWidget {
  const _ChannelGuide({
    required this.controller,
    required this.categoryNameFor,
    required this.initialIndex,
  });

  final PlaybackController controller;
  final String Function(int index) categoryNameFor;
  final int initialIndex;

  @override
  State<_ChannelGuide> createState() => _ChannelGuideState();
}

class _ChannelGuideState extends State<_ChannelGuide> {
  final _scroll = ScrollController();
  final _selectedNode = FocusNode(debugLabel: 'guide-selected');
  double _rowHeight = 56;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scaler = MediaQuery.textScalerOf(context);
    // Fixed row height keeps the list cheap and lets us jump straight to the
    // playing channel even in very long queues.
    _rowHeight = math.max(
      56.0,
      18 + scaler.scale(13) * 1.35 + scaler.scale(11) * 1.35,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final count = widget.controller.queue.length;
      if (count == 0) return;
      final initial = widget.initialIndex.clamp(0, count - 1);
      if (_scroll.hasClients) {
        final target = (initial * _rowHeight - Space.sm).clamp(
          0.0,
          _scroll.position.maxScrollExtent,
        );
        if ((_scroll.offset - target).abs() > 0.5) _scroll.jumpTo(target);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_selectedNode.context != null) _selectedNode.requestFocus();
      });
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _selectedNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = math.min(420.0, MediaQuery.sizeOf(context).width * 0.9);
    final queue = widget.controller.queue;
    final initial = queue.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, queue.length - 1);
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
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${queue.length} channels in this list',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      FocusIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Close guide',
                        autofocus: queue.isEmpty,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Expanded(
                  child: queue.isEmpty
                      ? Center(
                          child: Text(
                            'No channels in this list',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          itemExtent: _rowHeight,
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.sm,
                            vertical: Space.sm,
                          ),
                          itemCount: queue.length,
                          itemBuilder: (context, index) {
                            final channel = queue[index];
                            final selected = index == initial;
                            return FocusableCard(
                              onSelect: () {
                                Navigator.of(context).pop();
                                widget.controller.playAt(index);
                              },
                              autofocus: selected,
                              focusNode: selected ? _selectedNode : null,
                              borderRadius: Radii.sm,
                              scale: 1.0,
                              semanticLabel: selected
                                  ? '${channel.name}, playing'
                                  : channel.name,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.surfaceHigh
                                      : null,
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
                                        mainAxisSize: MainAxisSize.min,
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
                                                  ? AppPaletteTheme.of(context)
                                                        .primaryBright
                                                  : AppColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            widget.categoryNameFor(index),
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
  }
}

Future<void> showSpeedSelection(
  BuildContext context,
  PlaybackController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      final rates = PlaybackController.supportedRates;
      final matched = rates.indexWhere(
        (rate) => (controller.playbackRate - rate).abs() < 0.01,
      );
      final focusIndex = matched >= 0 ? matched : 0;
      return Dialog(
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
                for (var i = 0; i < rates.length; i++)
                  _TrackRow(
                    label: rates[i] == 1.0 ? '1×  (Normal)' : '${rates[i]}×',
                    selected: (controller.playbackRate - rates[i]).abs() < 0.01,
                    autofocus: i == focusIndex,
                    onSelect: () {
                      controller.setPlaybackRate(rates[i]);
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ),
        ),
      );
    },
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
                    final selectedAudioIndex = audioTracks.indexWhere(
                      (track) => controller.selectedAudio?.id == track.id,
                    );
                    final subtitlesOff = subtitlesAreOff(
                      controller.selectedSubtitle,
                    );
                    final selectedSubtitleIndex = subtitleTracks.indexWhere(
                      (track) => controller.selectedSubtitle?.id == track.id,
                    );
                    final hasAudio = audioTracks.isNotEmpty;
                    final audioFocusIndex = hasAudio
                        ? (selectedAudioIndex >= 0 ? selectedAudioIndex : 0)
                        : -1;
                    final offFocus =
                        !hasAudio && (subtitlesOff || subtitleTracks.isEmpty);
                    final subtitleFocusIndex = hasAudio || offFocus
                        ? -1
                        : (subtitleTracks.isEmpty
                              ? -1
                              : (selectedSubtitleIndex >= 0
                                    ? selectedSubtitleIndex
                                    : 0));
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
                                autofocus: i == audioFocusIndex,
                                onSelect: () {
                                  controller.selectAudio(audioTracks[i]);
                                  Navigator.of(context).pop();
                                },
                              ),
                          const SizedBox(height: Space.lg),
                          const _SectionLabel('Subtitles'),
                          _TrackRow(
                            label: 'Off',
                            selected: subtitlesOff,
                            autofocus: offFocus,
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
                                autofocus: i == subtitleFocusIndex,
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
    this.autofocus = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelect;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: FocusableCard(
        onSelect: onSelect,
        autofocus: autofocus,
        borderRadius: Radii.sm,
        scale: 1.0,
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
