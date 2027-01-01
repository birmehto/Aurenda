# Airlit

**Live IPTV player** for **Android, Android TV, and Linux** — real channels on first launch, a player built for couch, desk, and pocket, and provider support for Xtream Codes and M3U playlists.

`Flutter` · `Dart 3.14+` · `Android / TV` · `Linux` · `v1.0.0`

---

## Why it exists

Most IPTV clients make you hunt for a provider before you can watch anything. Airlit opens on the free, community-maintained [iptv-org](https://github.com/iptv-org/iptv) directory: pick a region or category and channels start playing. When you have your own provider, the same screens run on Xtream Codes or any M3U/M3U8 playlist.

## Features

- **Real channels immediately** — iptv-org playlists for 24 countries and 10 categories, fetched live (India by default).
- **Your own provider too** — Xtream Codes (`player_api.php`, including `get_short_epg`) and M3U/M3U8 playlists (with `#EXTVLCOPT` `User-Agent` / `Referer` header support).
- **Persistent provider selection** — Xtream credentials live in `FlutterSecureStorage` (platform keystore); non-secret public M3U URLs and last-selected region/category persist across restarts via `SharedPreferences`.
- **Full-featured live player** — auto landscape on mobile (restores portrait on exit), Fit/Zoom/Stretch aspect modes, audio & embedded subtitle track selection, playback speed (`0.75×`–`2×`), mute & right-edge vertical swipe volume HUD, double-tap left/right channel switching, screen lock, barrier-dismissible channel guide, digit tuning, live clock, backup-stream retry, and wake-lock.
- **Customizable obsidian themes** — defaults to the **Airlit** palette (`#0A090E` canvas / `#FE5F41` coral accent), with **Azure**, **Emerald**, **Violet**, **Rose**, and **Amber** switchable live from **Connect** and **Settings**.
- **Smooth motion & loading** — centralized `AppAnimator` utility built on `flutter_animate` (respects OS and app reduced-motion settings), `shimmer` skeleton loaders, and persistent disk/memory logo caching via `cached_network_image`.
- **Adaptive layouts & focus** — thumb-reach bottom bar on phones, remote-driven sidebar on Android TV, and a resizable Linux desktop workspace with crisp pointer/keyboard focus handling.
- **Fast on large playlists** — M3U playlists over 32 KB parse on a background isolate via `compute`, with 6 h on-disk catalog caching, `RepaintBoundary` isolation, and a capped decoded logo cache.
- **Google AdMob (Android mobile only, non-interruptive)** — compact dismissible anchored banners and clearly labelled dark-themed native sponsored cards while browsing, with UMP consent and Google test units by default. Full-screen interstitials are off by default so playback and channel switching are never interrupted. Automatically disabled on Android TV and Linux.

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

**Android TV** — same catalogue, sidebar navigation driven by the remote:

<p align="center">
  <img src="docs/screenshots/home-tv.jpg" width="640" alt="Airlit on Android TV">
</p>

**Linux desktop** — reflows to a sidebar workspace with crisp hover and keyboard focus:

<p align="center">
  <img src="docs/screenshots/home-desktop.jpg" width="760" alt="Airlit on Linux desktop">
</p>

---

## Quick start

```bash
flutter pub get
flutter run          # pick an Android device, emulator, TV, or Linux
```

First launch opens **Connect a provider**:

| Option | What to enter |
| --- | --- |
| **Public** *(default)* | Pick a region (India by default) or a category — no account needed |
| **Xtream** | Server address (`http://host:port`), username, password |
| **M3U** | A direct `http(s)` playlist URL |

Region and category selection uses a centered searchable dialog picker. Credentials are validated before saving so bad logins report inline errors instead of landing on an empty library.

## Building

```bash
# Android (recommended smaller APKs)
flutter build apk --release --split-per-abi
flutter build appbundle --release    # Play Store AAB

# Android (universal APK)
flutter build apk --release

# Linux (requires clang, cmake, ninja-build, pkg-config, libgtk-3-dev, libmpv-dev, libsecret-1-dev)
flutter build linux --release
```

**Android TV:** install the APK via ADB (`adb connect <tv-ip>:5555 && adb install -r app-release.apk`). Airlit registers a Leanback launcher entry.

### Release signing (Android)

1. Copy [android/key.properties.example](android/key.properties.example) to `android/key.properties`.
2. Generate an upload keystore with `keytool` and fill in `storePassword`, `keyPassword`, `keyAlias`, and `storeFile`.
3. `android/app/build.gradle.kts` automatically signs release builds when `android/key.properties` is present (and falls back to debug signing locally if absent). `android/key.properties`, `*.jks`, and `*.keystore` are gitignored.

> Note: switching between `--split-per-abi` and universal `flutter build apk` requires clearing `build/app/intermediates` and `build/app/outputs`.

### GitHub Actions

Workflows live in [.github/workflows](.github/workflows):

| Workflow | Trigger | Purpose |
| --- | --- | --- |
| `ci.yml` | Push / PR (`main`, `master`, `dev`) | Runs `flutter analyze` and `flutter test` |
| `build-all-platforms.yml` | Manual (`workflow_dispatch`) | Builds Android (split APKs + AAB) and Linux artifacts |
| `release.yml` | Manual (`workflow_dispatch`) | Builds Android + Linux, packages archives, and publishes a GitHub Release |

### Google AdMob

Out of the box the app uses Google's sample **test** unit IDs with strictly non-interruptive placements (dismissible anchored banners + scroll-with-content native sponsored cards). Full-screen interstitials stay **disabled** by default so live TV playback and channel zapping are never interrupted. Pass real IDs at build time to go live:

```bash
flutter build appbundle --release \
  --dart-define=ADMOB_ANDROID_BANNER_ID=ca-app-pub-XXXXXXXX/YYYYYYYY \
  --dart-define=ADMOB_ANDROID_NATIVE_ID=ca-app-pub-XXXXXXXX/NNNNNNNN \
  -PadmobAppId=ca-app-pub-XXXXXXXX~WWWWWWWW
```

- `ADMOB_APP_ID` is also read from the environment by `android/app/build.gradle.kts`.
- Disable all ad requests with `--dart-define=ADMOB_ENABLED=false`.
- Toggle individual formats with `--dart-define=ADMOB_BANNER_ENABLED=false`, `--dart-define=ADMOB_NATIVE_ENABLED=false`, or opt into interstitials with `--dart-define=ADMOB_INTERSTITIALS_ENABLED=true` and `ADMOB_ANDROID_INTERSTITIAL_ID`.

## Player controls & shortcuts

- **Touch gestures:** Single tap toggles controls · Double-tap left/right zaps previous/next channel · Vertical swipe on right edge adjusts volume (disabled when locked).
- **Keyboard / remote:** `←` / `→` zaps channels (when chrome is hidden) · `Enter` / `Space` shows controls · `M` toggles mute · `L` toggles screen lock · `0`–`9` tunes by channel number · `Back` / `Esc` closes dialogs or exits.
- **Toolbar:** Back, live clock, queue position, lock, favourite, mute, channel guide, audio & subtitles, playback speed, backup stream switcher (when available), and Fit/Zoom/Stretch aspect toggle.

## Tech stack

| Layer | Choice |
| --- | --- |
| Framework | Flutter / Dart 3.14+ |
| State | `flutter_riverpod` 3 (`AsyncNotifier`, `Notifier`) |
| Navigation | `go_router` (`StatefulShellRoute.indexedStack`) |
| Playback | `media_kit` (`libmpv`) — HLS, MPEG-TS, progressive streams |
| Animations | `flutter_animate` via `AppAnimator`, `shimmer` |
| Media & Caching | `cached_network_image`, `flutter_svg`, `wakelock_plus` |
| Network | `dio` with typed `ApiException` mapping |
| Storage | `flutter_secure_storage`, `shared_preferences` |
| Ads | `google_mobile_ads` (AdMob + UMP consent, Android mobile only) |
| Platform | `package_info_plus`, `device_info_plus`, `url_launcher`, `intl` |

## Project structure

```
assets/
├── branding/              Airlit logo mark and full-color icon
└── fonts/                 Sora & Inter fonts
lib/
├── main.dart              bootstrap, image cache cap, system UI, error logging
├── app/                   MaterialApp, router, adaptive shell (rail + bottom bar)
├── core/
│   ├── config/            build-time env, app info, iptv-org playlists
│   ├── di/                Riverpod graph
│   ├── logging/           structured ring buffer + file sink (IO/stub)
│   ├── network/ storage/  Dio factory, secure store, preferences
│   ├── theme/             AppColors, AppPalette, AppTypography, AppAnimator, AppTheme
│   ├── utils/             layout breakpoints, device profile, URL helpers
│   └── widgets/           FocusableCard, BrandMark, ChannelLogo, ThemePalettePicker, Skeleton
└── features/
    ├── ads/               AdMob config, UMP consent, adaptive banner
    ├── catalog/           entities, Xtream/M3U sources, isolate parser, cache, Home/Live/Search
    ├── favorites/         saved channels + edit mode
    ├── history/           watch history / continue watching
    ├── player/            PlaybackController, PlayerOverlayController, PlayerScreen, dialogs
    ├── search/            recent search history
    └── settings/          Connect flow and Settings
```

## Testing

```bash
flutter analyze                            # static analysis
flutter test                               # unit & widget test suite
flutter test integration_test -d <device>  # end-to-end flow
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| "Stream unavailable" | The channel is offline or geo-blocked — try another, use a backup stream, or switch region |
| Empty channel list | Check connectivity; refresh the library from **Settings** |
| Video looks cropped | Toggle **Fit / Zoom / Stretch** inside the player |
| Linux build fails | Install `clang cmake ninja-build pkg-config libgtk-3-dev libmpv-dev libsecret-1-dev` |
| Android `libmpv` download times out | `android/gradle.properties` sets `-Djava.net.preferIPv4Stack=true`; if a network still stalls, fetch the `v1.1.7` jars into `build/media_kit_libs_android_video/v1.1.7/` via `curl -4 -fL` |
| Linux software video | `media_kit` automatically falls back to S/W rendering if EGL is unavailable |

## Security

- Xtream credentials are stored only in `FlutterSecureStorage`; never written to `SharedPreferences`, logs, or source.
- Non-secret public M3U playlist URLs persist in `SharedPreferences` so relaunches skip **Connect a provider** even when an OS keyring is unavailable.
- Log export automatically redacts credentials, paths, and tokens.
- Cleartext HTTP is enabled for HTTP-only IPTV panels; prefer HTTPS providers where available.

## License

Private project. Third-party package licences are listed in-app under **Settings → About**.
