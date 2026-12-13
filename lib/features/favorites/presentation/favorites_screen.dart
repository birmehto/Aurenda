import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/app_layout.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_states.dart';
import '../../catalog/presentation/widgets/channel_grid.dart';
import '../../catalog/domain/entities/channel.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final catalog = ref.watch(catalogProvider).value;
    final favorites = ref.watch(favoritesProvider);
    final channels = catalog == null
        ? const <Channel>[]
        : catalog.channels
              .where((channel) => favorites.contains(channel.id))
              .toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                layout.gutter,
                Space.md,
                layout.gutter,
                Space.lg,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Favourites',
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          channels.isEmpty
                              ? 'Channels you save will live here'
                              : '${channels.length} saved ${channels.length == 1 ? 'channel' : 'channels'}'
                                    '${_editing ? '  •  Select to remove' : ''}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (channels.isNotEmpty)
                    AppButton(
                      label: _editing ? 'Done' : 'Edit',
                      primary: _editing,
                      onPressed: () => setState(() => _editing = !_editing),
                    ),
                ],
              ),
            ),
            Expanded(
              child: catalog == null
                  ? const EmptyState(
                      icon: Icons.hourglass_empty_rounded,
                      title: 'Loading your library',
                      message: 'Your favourites will appear as soon as channels are ready.',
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
                        context.go('/live');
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
                      onSelectChannel: _editing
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
          ],
        ),
      ),
    );
  }
}
