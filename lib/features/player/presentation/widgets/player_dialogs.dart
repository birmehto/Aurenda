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

const _sheetBg = Color(0xFF101117);
const _dialogBg = Color(0xFF14151E);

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
    transitionDuration: AppAnimator.duration(context, Motion.overlay),
    pageBuilder: (context, animation, secondary) => _ChannelGuide(
      controller: controller,
      categoryNameFor: categoryNameFor,
      initialIndex: controller.index,
    ),
    transitionBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Motion.curve,
        reverseCurve: Motion.exit,
      );
      return SlideTransition(
        position: Tween(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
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
  double _rowHeight = 64;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scaler = MediaQuery.textScalerOf(context);
    _rowHeight = math.max(
      64.0,
      20 + scaler.scale(14) * 1.25 + scaler.scale(11.5) * 1.25,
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
    final width = math.min(410.0, MediaQuery.sizeOf(context).width * 0.88);
    final queue = widget.controller.queue;
    final initial = queue.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, queue.length - 1);
    final accent = context.palette.darkAccent;

    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: _sheetBg,
        elevation: 16,
        shadowColor: Colors.black,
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
                    Space.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Channel guide',
                              style: TextStyle(
                                fontFamily: 'Sora',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${queue.length} live channels',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontFeatures: [FontFeature.tabularFigures()],
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close guide',
                        autofocus: queue.isEmpty,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: queue.isEmpty
                      ? const Center(
                          child: Text(
                            'No channels in this list',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          addAutomaticKeepAlives: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.sm,
                            vertical: Space.xs,
                          ),
                          itemExtent: _rowHeight,
                          itemCount: queue.length,
                          itemBuilder: (context, index) {
                            final channel = queue[index];
                            final selected = index == initial;
                            return RepaintBoundary(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: FocusableCard(
                                  onSelect: () {
                                    Navigator.of(context).pop();
                                    widget.controller.playAt(index);
                                  },
                                  autofocus: selected,
                                  focusNode: selected ? _selectedNode : null,
                                  borderRadius: Radii.md,
                                  focusBorderColor: accent,
                                  semanticLabel: selected
                                      ? '${channel.name}, playing'
                                      : channel.name,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? accent.withValues(alpha: 0.14)
                                          : null,
                                      borderRadius: BorderRadius.circular(
                                        Radii.md,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 3,
                                          height: selected ? 28 : 0,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? accent
                                                : Colors.transparent,
                                            borderRadius:
                                                const BorderRadius.only(
                                                  topRight: Radius.circular(3),
                                                  bottomRight: Radius.circular(
                                                    3,
                                                  ),
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: Space.sm + 2),
                                        ChannelLogo(
                                          name: channel.name,
                                          logoUrl: channel.logoUrl,
                                          width: 56,
                                          height: 36,
                                          borderRadius: Radii.xs,
                                          showPlate: channel.hasLogo,
                                          onDarkSurface: true,
                                          imagePaddingFactor: 0.14,
                                        ),
                                        const SizedBox(width: Space.md),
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
                                                  fontSize: 14,
                                                  fontWeight: selected
                                                      ? FontWeight.w600
                                                      : FontWeight.w500,
                                                  color: selected
                                                      ? AppColors.textPrimary
                                                      : AppColors.textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 1),
                                              Text(
                                                [
                                                  if (channel.number != null)
                                                    '${channel.number}',
                                                  widget.categoryNameFor(index),
                                                ].join(' · '),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontSize: 11.5,
                                                  fontFeatures: [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (selected)
                                          const Padding(
                                            padding: EdgeInsets.only(
                                              right: Space.md,
                                            ),
                                            child: Icon(
                                              Icons.graphic_eq_rounded,
                                              size: 18,
                                              color: AppColors.live,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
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
        backgroundColor: _dialogBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
        insetPadding: const EdgeInsets.all(Space.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Padding(
            padding: const EdgeInsets.all(Space.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.md,
                    Space.xs,
                    0,
                    Space.xs,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Playback speed',
                          style: TextStyle(
                            fontFamily: 'Sora',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                for (var i = 0; i < rates.length; i++)
                  _TrackRow(
                    label: rates[i] == 1.0 ? '1× (Normal)' : '${rates[i]}×',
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
      backgroundColor: _dialogBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
      insetPadding: const EdgeInsets.all(Space.xl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(Space.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.md,
                  Space.xs,
                  0,
                  Space.xs,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Audio & subtitles',
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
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
                      padding: const EdgeInsets.only(
                        top: Space.xs,
                        bottom: Space.xs,
                      ),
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
                          const SizedBox(height: Space.md),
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
                              'No embedded subtitle tracks in this stream.',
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Space.md,
      vertical: Space.sm,
    ),
    child: Text(
      message,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        color: AppColors.textMuted,
      ),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.md, Space.xs),
    child: Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.7,
        color: AppColors.textMuted,
      ),
    ),
  );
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
    final accent = context.palette.darkAccent;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: FocusableCard(
        onSelect: onSelect,
        autofocus: autofocus,
        borderRadius: Radii.md,
        focusBorderColor: accent,
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.14) : null,
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? accent : AppColors.textPrimary,
                  ),
                ),
              ),
              if (selected) Icon(Icons.check_rounded, size: 18, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}
