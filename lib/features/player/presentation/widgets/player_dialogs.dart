import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../application/playback_controller.dart';

Future<void> showChannelGuide(
  BuildContext context,
  PlaybackController controller,
  String Function(int index) categoryNameFor,
) {
  final currentIndex = controller.index;
  return showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Channel guide',
    barrierColor: Colors.black.withValues(alpha: 0.6),
    transitionDuration: const Duration(milliseconds: 240),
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
                                              ? AppColors.primaryBright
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
        curve: Curves.easeOutCubic,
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
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionLabel('Audio'),
                      if (controller.audioTracks.length <= 1)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: Space.sm,
                          ),
                          child: Text(
                            'This stream exposes a single audio track.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        )
                      else
                        for (final track in controller.audioTracks)
                          _TrackRow(
                            label: _trackLabel(
                              track.language,
                              track.label,
                              track.codec,
                            ),
                            selected: controller.selectedAudio?.id == track.id,
                            onSelect: () {
                              controller.selectAudio(track);
                              Navigator.of(context).pop();
                            },
                          ),
                      const SizedBox(height: Space.lg),
                      _SectionLabel('Subtitles'),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: Space.sm),
                        child: Text(
                          'Embedded subtitle tracks are not exposed by the Android player. '
                          'Streams that carry burn-in captions will still show them.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _trackLabel(String? language, String? title, String? codec) {
  final parts = <String>[
    if (language != null && language.isNotEmpty && language != 'und')
      language.toUpperCase(),
    if (title != null && title.isNotEmpty) title,
    if (codec != null && codec.isNotEmpty) codec.toUpperCase(),
  ];
  return parts.isEmpty ? 'Default track' : parts.join('  •  ');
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
              color: selected ? AppColors.primary : Colors.transparent,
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
                        ? AppColors.primaryBright
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_rounded,
                  size: 17,
                  color: AppColors.primaryBright,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
