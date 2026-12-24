import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_animator.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/app_layout.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/skeleton.dart';
import '../../catalog/presentation/widgets/channel_grid.dart';
import '../../catalog/domain/entities/channel.dart';
import '../../../core/routes/app_routes.dart';
import '../../ads/presentation/ad_banner.dart';

/// Whether the favourites grid is in "tap to remove" mode.
final favoritesEditModeProvider = NotifierProvider<FavoritesEditMode, bool>(
  FavoritesEditMode.new,
);

class FavoritesEditMode extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void exit() => state = false;
}

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editing = ref.watch(favoritesEditModeProvider);
    final layout = AppLayout.of(context);
    final catalog = ref.watch(catalogProvider).value;
    final favorites = ref.watch(favoritesProvider);
    final channels = catalog == null
        ? const <Channel>[]
        : catalog.channels
              .where((channel) => favorites.contains(channel.id))
              .toList();

    if (editing && catalog != null && channels.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(favoritesEditModeProvider.notifier).exit();
      });
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: 'Favourites',
              subtitle: channels.isEmpty
                  ? 'Channels you save will live here'
                  : '${channels.length} saved ${channels.length == 1 ? 'channel' : 'channels'}'
                        '${editing ? '  •  Select to remove' : ''}',
              actions: [
                if (channels.isNotEmpty)
                  AppButton(
                    label: editing ? 'Done' : 'Edit',
                    primary: editing,
                    onPressed: ref
                        .read(favoritesEditModeProvider.notifier)
                        .toggle,
                  ),
              ],
            ).appFadeIn(),
            Expanded(
              child: catalog == null
                  ? ChannelGridSkeleton(
                      titleWidth: 160,
                      crossAxisCount: layout.isWide ? 4 : 2,
                      padding: EdgeInsets.all(layout.gutter),
                    )
                  : channels.isEmpty
                  ? EmptyState(
                      icon: Icons.favorite_border_rounded,
                      title: 'No favourites yet',
                      message: 'Tap the heart on a channel to keep it here. Your picks stay on this device.',
                      actionLabel: 'Browse live channels',
                      onAction: () {
                        ref
                            .read(liveCategoryFilterProvider.notifier)
                            .select(null);
                        context.goLive();
                      },
                    )
                  : ChannelGrid(
                      channels: channels,
                      catalog: catalog,
                      label: 'Favourites',
                      autofocusFirst: layout.isTelevisionFriendly,
                      onLongPressChannel: (channel) => ref
                          .read(favoritesProvider.notifier)
                          .toggle(channel.id),
                      onSelectChannel: editing
                          ? (channel) {
                              ref
                                  .read(favoritesProvider.notifier)
                                  .toggle(channel.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Removed ${channel.name} from favourites',
                                  ),
                                ),
                              );
                            }
                          : null,
                      padding: EdgeInsets.only(
                        left: layout.gutter,
                        right: layout.gutter,
                        bottom: Space.huge,
                      ),
                    ),
            ),
            const AdBanner(placement: 'favorites'),
          ],
        ),
      ),
    );
  }
}
