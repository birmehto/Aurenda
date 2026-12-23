# Aurenda

**Live IPTV for Android phones, tablets and Android TV** — real channels on first launch, a player built for couch and pocket, and provider support for Xtream Codes and M3U playlists.

`Flutter 3.50` · `Android` · `Android TV (Leanback)` · `v1.0.0`

---

## Why it exists

Most IPTV clients make you hunt for a provider before you can see anything. Aurenda opens on the free, community-maintained [iptv-org](https://github.com/iptv-org/iptv) directory: pick a country or a category and channels start playing. When you have a paid panel, the same screens run on Xtream Codes or any M3U playlist.

## Features

- **Real channels immediately** — iptv-org playlists for 24 countries and 10 categories, fetched live; India is the default.
- **Your own provider too** — Xtream Codes (`player_api.php`) and M3U/M3U8 playlists behind one catalogue interface. Credentials live in Android Keystore–backed storage.
- **A player for live TV** — rotates to landscape as playback starts and restores portrait on exit, Fit/Zoom/Stretch aspect modes, audio tracks, channel guide, digit tuning, wake-lock.
- **Zapping that respects the queue** — previous/next follows the list you were browsing, with automatic backup-stream retry and readable error states.
- **Resume-first home** — the hero surfaces the channel you watched last, with category tabs and continue-watching/favourites rails.
- **Search that remembers** — recent queries and recently watched channels are one tap away.
- **Three real layouts** — a thumb-reach bottom bar with pill indicators on phones, a remote-driven sidebar with 10-foot overscan on TV, and a resizable desktop window that reflows between both.
- **Resilient data** — in-memory plus on-disk catalogue cache (6 h), stale-while-offline fallback, timeouts and retries.
- **State you can reason about** — Riverpod notifiers own every screen flag; the UI widgets are stateless wherever Flutter allows it, and the player restores portrait and stops audio the moment you leave it.
- **Google AdMob** — anchored adaptive banners on Home, Live TV, Search and Favourites plus frequency-capped interstitials on channel open, with UMP consent and Google test units by default. Ads stay off on Android TV and desktop.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/home.jpg" width="240" alt="Home"><br><sub>Home</sub></td>
    <td align="center"><img src="docs/screenshots/live.jpg" width="240" alt="Live TV"><br><sub>Live TV</sub></td>
    <td align="center"><img src="docs/screenshots/player.jpg" width="420" alt="Player"><br><sub>Player</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/search.jpg" width="240" alt="Search"><br><sub>Search</sub></td>
    <td align="center"><img src="docs/screenshots/settings.jpg" width="240" alt="Settings"><br><sub>Settings</sub></td>
    <td align="center"><img src="docs/screenshots/connect.jpg" width="240" alt="Connect"><br><sub>Connect</sub></td>
  </tr>
</table>

**Android TV** — same catalogue, sidebar navigation driven entirely by the remote:

<p align="center">
  <img src="docs/screenshots/home-tv.jpg" width="640" alt="Aurenda on Android TV">
</p>

**Desktop (Linux/macOS/Windows)** — the same screens reflow from a thumb layout to a
two-column workspace; the sidebar appears from 960 px and the hero shrinks with the window:

<p align="center">
  <img src="docs/screenshots/home-desktop.jpg" width="760" alt="Aurenda on Linux desktop">
</p>

---

## Quick start

```bash
flutter pub get
flutter run          # pick a connected device
```

First launch opens **Connect a provider**:

| Option | What to enter |
| --- | --- |
| **Public** *(default)* | Pick a region (India by default) or a category — no account needed |
| **Xtream** | Server address (`http://host:port`), username, password |
| **M3U** | A direct `http(s)` playlist URL |

The connection is validated before it is saved, so a bad login shows the provider's error inline instead of leaving you on an empty library.

## Building and installing

```bash
flutter build apk --release          # build/app/outputs/flutter-apk/app-release.apk (~57 MB)
flutter build appbundle --release    # Play Store bundle
```

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

**Android TV:** enable network ADB or USB debugging, then install the same APK:

```bash
adb connect <tv-ip>:5555
adb install -r app-release.apk
```

Aurenda registers a Leanback launcher entry, so it shows up on the TV home screen. The release build currently uses the debug signing key — replace `signingConfig` in `android/app/build.gradle.kts` before distributing.

### Google AdMob

Ads are wired through `google_mobile_ads` with UMP consent. Out of the box (and in every test) the app uses Google's sample **test** IDs, so nothing is monetised accidentally. To go live, pass real unit IDs at build time and the AdMob app ID to Gradle:

```bash
flutter build apk --release \
  --dart-define=ADMOB_ANDROID_BANNER_ID=ca-app-pub-XXXXXXXX/YYYYYYYY \
  --dart-define=ADMOB_ANDROID_INTERSTITIAL_ID=ca-app-pub-XXXXXXXX/ZZZZZZZZ \
  -PadmobAppId=ca-app-pub-XXXXXXXX~WWWWWWWW
```

- `ADMOB_APP_ID` can also be set in the environment in place of `-PadmobAppId` (read by `android/app/build.gradle.kts`).
- iOS defines are `ADMOB_IOS_BANNER_ID` and `ADMOB_IOS_INTERSTITIAL_ID`.
- Set `--dart-define=ADMOB_ENABLED=false` to ship a build with no ad requests.
- Banners appear above the navigation bar on Home, Live TV, Search and Favourites. An interstitial is shown at most once every 3 channel opens and no more than once every 3 minutes; the first two opens never show one.
- Ads are disabled automatically on Android TV (`leanback`) and on desktop/web. UMP consent is requested before the SDK initialises, and Settings → Ads → **Ad privacy options** lets users revisit consent where UMP requires it.

## Using the app

| Screen | Purpose |
| --- | --- |
| **Home** | Resume hero, category tabs, continue watching, favourites |
| **Live TV** | Channel grid with category tabs and counts |
| **Search** | Name, category and channel-number search with history |
| **Saved** | Favourites, with edit mode |
| **Settings** | Provider status, playback, experience, data, about |

**Player**

- Opening a channel rotates to landscape automatically; leaving restores portrait (landscape on TV).
- **Remote / keyboard:** Left/Right zaps channels while the chrome is hidden, Enter shows controls, digits tune a channel number, Back hides controls then leaves the player.
- **Controls:** play/pause, previous/next, channel guide, audio & subtitle tracks, aspect mode, favourite.

## Providers

| Kind | Fields | Notes |
| --- | --- | --- |
| Public (iptv-org) | Region or category | Community-maintained; some channels are offline or geo-blocked |
| Xtream Codes | server, username, password | Account status and expiry shown in Settings |
| M3U playlist | playlist URL | Works with panel exports and hand-written playlists |

iptv-org playlist URLs follow the pattern `https://iptv-org.github.io/iptv/countries/in.m3u` or `…/categories/news.m3u`; the full `…/index.m3u` holds 10k+ entries and takes noticeably longer to load.

## Tech stack

| Layer | Choice |
| --- | --- |
| Framework | Flutter 3.50 / Dart 3.14 |
| State | `flutter_riverpod` 3 (`AsyncNotifier`, `Notifier`) |
| Navigation | `go_router` with `StatefulShellRoute.indexedStack` |
| Playback | `media_kit` (libmpv) with HLS/MPEG-TS, backup retry and audio-track switching on every platform |
| Ads | `google_mobile_ads` (AdMob banners + interstitials, UMP consent) |
| Network | `dio` with typed failures |
| Storage | `flutter_secure_storage`, `shared_preferences` |
| Media | `cached_network_image`, `flutter_svg`, `wakelock_plus` |
| Platform | `package_info_plus`, `device_info_plus`, `url_launcher`, `intl` |

## Project structure

```
lib/
├── main.dart              bootstrap: DI overrides, system UI, error handling
├── app/                   MaterialApp, router, responsive shell + focus bridge
├── core/
│   ├── config/            build-time env, public playlist catalogue
│   ├── di/                Riverpod graph
│   ├── network/ storage/  Dio factory, credentials, preferences
│   ├── theme/             colours, type scale, spacing, ThemeData
│   ├── utils/             layout, device profile, URL helpers
│   └── widgets/           focusable card, buttons, states, logos
└── features/
    ├── ads/               AdMob config, UMP consent service, banner widget
    ├── catalog/           entities, Xtream/M3U sources, cache, home/live/search
    ├── player/            playback controller, player screen and overlays
    ├── favorites/  history/  settings/
```

Architecture notes and trade-offs: [docs/architecture.md](docs/architecture.md).

## Testing

```bash
flutter analyze                            # static analysis
flutter test                               # unit + widget tests (25)
flutter test integration_test -d <device>  # end-to-end flow
```

Covered: M3U parsing (quoted commas, quality suffixes, duplicate ids, malformed input), Xtream mapping, catalogue ordering, search, public playlist URLs, channel tiles, activation and empty states.

Current status: `flutter analyze` clean, 25 tests passing, release APK verified on phone and TV emulators with real iptv-org streams. Full device matrix: [docs/testing-report.md](docs/testing-report.md).

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| "Stream unavailable" | The channel is offline or geo-blocked — try another, or switch region/category |
| Empty channel list | Check connectivity; the public playlists are fetched live. Refresh the library from Settings |
| Video looks cropped | Use the **Fit** control in the player (Fit letterboxes, Zoom fills and crops) |
| Player stays in landscape | Expected on TV; on phones, closing the player restores portrait |
| TV sidebar unreachable | Press Left at the left edge of any screen; Right returns to content |
| Install blocked on TV | Enable unknown sources / use `adb install -r` |

## Known limitations

- **Subtitles:** burn-in captions display, but embedded subtitle track selection isn't exposed in the player UI yet. Audio tracks are selectable.
- **Desktop:** the Linux build links against the system libmpv (`libmpv2`, plus `libmpv-dev` to compile).
- **Public streams:** iptv-org is community-maintained — dead or geo-blocked channels fall back to the next candidate, then a retry card.
- **No EPG, catch-up or VOD yet:** channel metadata is retained for a future EPG surface.
- **Language:** UI copy is English; Material localisation delegates for Hindi and Spanish are wired for future translation.

More detail: [docs/known-limitations.md](docs/known-limitations.md).

## Security

- Credentials live only in `FlutterSecureStorage` (Android Keystore); never in logs, analytics or source.
- Stream URLs containing credentials are never rendered.
- Cleartext HTTP is allowed because many panels are HTTP-only; prefer HTTPS providers.
- The public library needs no credentials.

## License

Private project. Third-party package licences are listed in-app under Settings → About.
