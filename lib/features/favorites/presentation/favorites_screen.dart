import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/skeleton.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/entities/channel.dart';
import '../../catalog/presentation/widgets/channel_list.dart';
import '../favorites_controller.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  void _removeWithUndo(BuildContext context, WidgetRef ref, Channel channel) {
    final notifier = ref.read(favoritesProvider.notifier);
    notifier.toggle(channel.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed ${channel.name}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (!ref.read(favoritesProvider).contains(channel.id)) {
              notifier.toggle(channel.id);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider.select((state) => state.value));
    final favorites = ref.watch(favoritesProvider);
    final channels = catalog == null
        ? const <Channel>[]
        : catalog.channels
              .where((channel) => favorites.contains(channel.id))
              .toList(growable: false);
    final editing = ref.watch(favoritesEditModeProvider) && channels.isNotEmpty;

    ref.listen<Set<String>>(favoritesProvider, (_, next) {
      if (next.isEmpty) ref.read(favoritesEditModeProvider.notifier).exit();
    });

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: 'Saved',
              subtitle: channels.isEmpty
                  ? 'Channels you save stay on this device'
                  : '${channels.length} ${channels.length == 1 ? 'channel' : 'channels'}'
                        '${editing ? ' · Tap to remove' : ''}',
              actions: [
                if (channels.isNotEmpty)
                  TextButton(
                    onPressed: ref
                        .read(favoritesEditModeProvider.notifier)
                        .toggle,
                    child: Text(editing ? 'Done' : 'Edit'),
                  ),
              ],
            ),
            Expanded(
              child: catalog == null
                  ? const ChannelListSkeleton()
                  : channels.isEmpty
                  ? EmptyState(
                      icon: Icons.favorite_border_rounded,
                      title: 'No saved channels',
                      message: 'Tap the heart on any channel to keep it one tap away.',
                      actionLabel: 'Browse Live TV',
                      onAction: () {
                        ref
                            .read(liveCategoryFilterProvider.notifier)
                            .select(null);
                        context.goLive();
                      },
                    )
                  : ChannelList(
                      channels: channels,
                      catalog: catalog,
                      label: 'Saved',
                      autofocusFirst: false,
                      onLongPressChannel: (channel) =>
                          _removeWithUndo(context, ref, channel),
                      onToggleFavorite: (channel) =>
                          _removeWithUndo(context, ref, channel),
                      onSelectChannel: editing
                          ? (channel) => _removeWithUndo(context, ref, channel)
                          : null,
                      trailingBuilder: editing
                          ? (channel) => IconButton(
                              tooltip: 'Remove ${channel.name}',
                              onPressed: () =>
                                  _removeWithUndo(context, ref, channel),
                              icon: Icon(
                                Icons.remove_circle_outline_rounded,
                                size: 20,
                                color: context.colors.danger,
                              ),
                            )
                          : null,
                      padding: const EdgeInsets.only(bottom: Space.huge),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
