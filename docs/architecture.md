# Architecture

## Goals

1. Support several IPTV provider protocols without leaking protocol details into the UI.
2. Keep every screen testable and independent of Flutter plugins except the player.
3. Make TV a first-class layout, not a scaled phone.
4. Keep startup fast and browsing smooth on low-end Android TV boxes.

## Layers

```
presentation (screens/widgets)
      │ watches providers, sends intents
      ▼
application (Riverpod controllers + PlaybackController)
      │
      ▼
domain (entities + repository contracts + pure use cases)
      ▲
      │ implements
data (IptvSource adapters, repositories, cache)
```

Dependencies point inward. `domain` imports nothing from `data` or `presentation`. `data` depends on `core/network` only. The presentation layer never parses provider payloads.

## Provider abstraction

```dart
abstract interface class IptvSource {
  ProviderKind get kind;
  Future<ProviderSession> authenticate();
  Future<List<Category>> fetchCategories();
  Future<List<Channel>> fetchChannels();
  Future<PlaybackSource> playbackSource(Channel channel);
}
```

- **XtreamSource** — `player_api.php` auth/categories/streams, stream URL mounting (`/live/{user}/{pass}/{id}.{ext}`), `allowed_output_formats` aware, `exp_date`/connection metadata.
- **M3uSource** — fetches and parses playlists at the edge; the parser is pure and unit tested (`m3u_parser.dart`).
- **DemoSource** — curated 38-channel catalogue of public test streams for review and QA.

`RemoteCatalogRepository` wraps any source with:

- in-flight de-duplication,
- JSON disk cache keyed by provider identity with a 6 hour TTL,
- stale-while-offline fallback on network/timeout errors (not auth errors),
- catalogue normalisation (`buildCatalog`): ordering by channel number, orphan bucket, category index,
- featured/trending selection.

`CatalogCache` stores in the app support directory, not in preferences — catalogues can be megabytes.

## State management

Riverpod 3.5 (`Notifier`/`AsyncNotifier` classes; `AsyncValue.value` instead of the removed `valueOrNull`):

| Provider | Purpose |
| --- | --- |
| `credentialsProvider` | Async startup resolution: secure storage → `--dart-define` → null. Owns connect/disconnect. |
| `catalogRepositoryProvider` | Builds the right repository for the active credentials. |
| `catalogProvider` | `AsyncNotifier<Catalog>`; waits for credentials, loads with cache, exposes refresh. |
| `favoritesProvider`, `historyProvider` | `Notifier`s persisted to preferences. |
| `settingsProvider` | Typed `AppSettings` persisted as JSON. |
| `liveCategoryFilterProvider`, `searchQueryProvider` | Lightweight UI state. |
| `connectFormProvider`, `connectFieldsProvider` | Connect-screen form state and its text controllers; the screen itself is a `ConsumerWidget`. |
| `playerOverlayProvider` | Player chrome: auto-hide timer, zap toast and remote digit entry, with timers cancelled on dispose. |
| `favoritesEditModeProvider`, `catalogRefreshingProvider` | Small flags that used to be `setState` locals. |
| `searchHistoryProvider` | Recent queries and recent channels, persisted to preferences. |
| `deviceProfileProvider` | Phone/tablet/TV, low-RAM and width class, detected once at startup (3 s timeout) and overridable in tests. |

No provider holds a `BuildContext`, and only the player controller owns a plugin controller.

### Screen state rules

- A screen is a `ConsumerWidget` unless it needs focus nodes, an animation ticker or a plugin lifecycle; only the player and the app shell qualify today.
- Transient chrome (overlays, timers, form fields) lives in a notifier, not in `setState`.
- Rebuilds are narrowed with `select` for scalar reads (for example the connect screen watches `credentialsProvider.select(...)`), and playback repaints come from an `AnimatedBuilder` on the controller rather than a listener that calls `setState`.

## Navigation

`go_router` with a five-branch `StatefulShellRoute.indexedStack`, so Home/Live/Search/Favourites/Settings keep scroll position and state. The player is a top-level route with a fade transition and receives a `PlaybackRequest` (queue + index + label) through `state.extra`.

The shell renders a bottom bar on compact widths and a focusable rail on wide/TV widths. Because the rail lives outside each branch's navigator (and therefore outside its focus scope), the shell bridges focus explicitly: pressing Left with the focused widget's left edge within 150 px moves focus to the rail's current item, and Right from the rail returns focus to the content scope.

A `RouterRefreshNotifier` listens to credentials and re-evaluates the redirect:

- no credentials → `/connect`
- credentials + on `/connect` → `/home`

## Player

`PlaybackController` (one per player session) owns a `media_kit` `Player` — libmpv underneath — plus the `VideoController` the screen renders through.

- **Queue** comes from the browsing surface, so zapping matches what the viewer saw.
- **Candidates**: repository returns e.g. `[.m3u8, .ts]`, reordered by the HLS preference. Initialization failures/timeouts advance to the next candidate automatically.
- **Watchdog** fails a dead tune-in after 20 s with a retry surface.
- **Lifecycle**: one engine serves the whole session (channel switches reuse it) and is muted, stopped and disposed on route exit; wakelock follows the setting.
- **Audio tracks** via `player.stream.tracks` and `player.setAudioTrack`. Track enumeration failures are non-fatal.
- **Aspect modes**: Fit / Zoom / Stretch using a `FittedBox` around the native video texture.
- **Remote controls**: root `Focus` handles left/right zapping, Enter to reveal controls, digits for channel numbers, media play/pause. Back first hides controls, then pops.
- **Orientation**: the player allows portrait and both landscape orientations so the video follows the device sensor; on exit it restores portrait (phones/tablets) or landscape (TV).

## Ads (Google AdMob)

`features/ads` owns monetisation without leaking the plugin into screens:

- **Config** — `AdConfig` resolves `--dart-define` unit IDs per platform and falls back to Google's test IDs. `AdImpressionPolicy` is a pure frequency cap (3 channel opens, 3 minute minimum interval) covered by unit tests.
- **Consent + SDK** — `AdService` requests a UMP consent info update, shows the consent form when required, and only initialises `MobileAds` once `canRequestAds()` is true. Its `ready` notifier gates banner requests so no ad call races ahead of consent. Failures are logged and swallowed.
- **Banners** — `AdBanner` renders only when `adsSupportedProvider` is true (phone/tablet Android or iOS, not TV) and the service is ready. It uses a large anchored adaptive size for the current width/orientation, collapses while loading or on failure, and disposes on unmount.
- **Interstitials** — preloaded after SDK init and shown from `openChannel` only when the policy allows it; dismissal completes before navigation. The interstitial is disposed and re-preloaded after each show.
- **Placement** — Home, Live TV, Search and Favourites show a bottom banner; the player and Settings are ad-free. Settings exposes UMP privacy options when the platform reports them required.

Because ads are gated on `DeviceProfile.isMobile && !isTelevision`, widget tests (default unknown profile) and Android TV never touch the AdMob plugin.

## Design system

- `AppColors` — cinema-navy canvas (`#070A12`), layered surface ramp, cobalt (`#3D6BFF`) for action and focus, mint (`#2BD9AE`) as the secondary highlight and broadcast red (`#FF4D5E`) reserved for live.
- `AppTypography` — Sora display, Inter body; all styles in one `TextTheme`.
- `AppTokens` — spacing, radii, motion durations/curves.
- `AuroraBackdrop` — painter that derives a unique gradient composition from a channel id, so logo-less providers still look art-directed.
- `ChannelLogo` / `Monogram` — network logo with designed fallback; SVG supported.
- `FocusableCard` — crisp white hairline ring with a small lift, no glow, keyboard/touch activation, `Scrollable.ensureVisible`, semantics label.
- `AppLayout` — compact / wide / ten-foot breakpoints; TV uses a 104 px rail, larger gutters and a 460 px hero.
- `PublicPlaylists` — builds iptv-org country/category playlist URLs and labels for the connect screen.
- `Appear` — staggered fade/slide entrance used by rails and grids, skipped when reduced motion is requested.
- `AppTypography`/`ThemeData` now ship Material localisation delegates for English, Hindi and Spanish.

## Performance notes

- Grids use `GridView.builder` with `RepaintBoundary` per card and a fixed aspect ratio.
- Network images are cached by Flutter's image cache with fade-in; cache can be cleared in Settings.
- Channel lookup helpers are O(n) and only used for ≤ 24 history/favourite ids; lists are immutable and shared.
- Skeleton shimmer is disabled when the platform requests reduced motion.
- The player never rebuilds the whole tree on stream state: only the screen's `setState` bound to controller notifications (no per-frame position updates).

## Error strategy

`ApiException` classifies network/timeout/auth/HTTP/parse failures with user-safe messages. UI surfaces a designed error state with retry. Auth failures nudge the viewer to reconnect in Settings. Stream errors fall back to the backup candidate before showing the retry card.

## Testing strategy

- Pure domain logic (parser, mapping, catalogue building, search, URL normalisation) is unit tested.
- Focus/keyboard behaviour and responsive card details are widget tested.
- The end-to-end flow boots the demo library, navigates tabs, filters categories, opens and leaves the player.

## Trade-offs

- **`media_kit` (libmpv) over `video_player`**: one engine plays HLS and MPEG-TS on Android, iOS, Linux, macOS, Windows and web, where the `video_player` plugin has no desktop implementation at all. The cost is APK size (the libmpv native libraries) and a system `libmpv` on Linux; `--split-per-abi` and the App Bundle keep the shipped download reasonable.
- **Hand-rolled models instead of codegen**: the response surface is small and stable; `fromJson`/`toJson` keeps the build simple and readable.
- **No Hive/Isar**: favourites/history/settings are tiny; preferences are enough. The catalogue uses a JSON file because it is large and disposable.
