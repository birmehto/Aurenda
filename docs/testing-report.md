# Device testing report

## Environment

| Item | Value |
| --- | --- |
| Flutter | 3.50.3 (stable) |
| Dart | 3.14.3 |
| Build | debug APK (`flutter build apk --debug`) and release APK |
| Mobile device | Android emulator, Pixel 7 profile — Android 16 (API 36), x86_64, 1080×2400, 420 dpi |
| TV device | Android TV emulator — Android 16 (API 36), x86_64, 1920×1080, 320 dpi |
| Host | Linux (LMDE 7), 4 vCPU / 13 GB RAM |
| Physical hardware | **None available** — all device results are from emulators |
| Release artifact | `app-release.apk` (debug signing) installed and verified on the mobile emulator |
| Last re-verification | 13 Dec 2026 — dependency upgrade + UI polish build |

## Automated verification

| Check | Result |
| --- | --- |
| `flutter analyze` | 0 errors, 0 warnings |
| Unit tests (`flutter test test/features`) | 16 passed |
| Widget tests (`flutter test test/widget`) | 5 passed |
| Integration test (`flutter test integration_test -d emulator-5554`) | Passed: demo boot → Live TV → Sports filter → open channel → back |

Covered by tests: M3U parsing (attributes, quoted commas, duplicates, malformed entries, EXTGRP), Xtream payload mapping, catalogue ordering/orphans, featured selection, search by name/category/number, URL normalisation, hashing, channel card rendering, keyboard activation, tap activation, responsive number hiding, empty states.

## Mobile testing (Android 16 emulator)

| Scenario | Result | Notes |
| --- | --- | --- |
| App startup | Pass | ~0.9 s to first frame in debug; warm start faster |
| Connect screen | Pass | Xtream and M3U tabs, validation, secure storage note |
| Demo catalogue load | Pass | 38 channels, 8 categories |
| Channel browsing (Home rails, Live grid, category pills) | Pass | Smooth scrolling; 2-column grid |
| Search | Pass | Live filtering by name/category/number |
| Favourites | Pass | Save, persist across restarts, edit mode removes |
| Recently watched | Pass | History shelf appears after playback |
| Video playback (HLS) | Pass | ExoPlayer, video renders, resolution detected, audio audible; re-verified on the release APK |
| Player controls | Pass | Play/pause, next/previous, guide, audio tracks, aspect, favourite |
| Channel switching | Pass | Zapping reuses the queue; backup stream logic in place |
| Back navigation | Pass | Hides controls first, then leaves the player |
| Rotation / lifecycle | **Not tested** | Orientation was held portrait during this pass |
| Network interruption | **Not tested** | Requires live provider/credential testing |
| Physical device | **Not tested** | No hardware available |

## Android TV testing (Android TV 16 emulator)

| Scenario | Result | Notes |
| --- | --- | --- |
| Installation via APK | Pass | Leanback launcher intent, banner installed |
| Launch | Pass | ~4.7 s first frame (debug, software emulator) |
| Left navigation rail | Pass | Focus ring, labels, 5 destinations |
| D-pad traversal (hero ↔ rails ↔ grid) | Pass | Directional focus with visible ring and scale |
| Navigation rail focus | Pass | Pressing Left at the left edge of any screen focuses the rail; Right returns to content (fixed in this pass) |
| Category selection by remote | Pass | Entertainment filter applied; grid updates |
| Channel tile focus | Pass | Ring and auto-scroll into view |
| Playback | Pass | Full-screen ExoPlayer, video renders at 1080p TV output |
| Transport focus | Pass | Play → next → favourite → guide → tracks reachable with D-pad |
| Channel zapping | Pass | Left/right while controls hidden switches channel; toast confirmed |
| Channel guide | Pass | Opens over the player, current channel highlighted, touch selection switched channel |
| Channel guide via D-pad | Partially verified | Guide button reached and focused; row traversal validated visually; full remote-only row selection not re-run end-to-end |
| Back navigation | Pass | First back hides controls; back from browsing exits to launcher |
| Connect screen | Pass | Fixed a TV-only unbounded-height crash found during this pass |
| Long browsing session | **Not tested** | Short session only (~10 min); no leak profiling |
| Physical TV | **Not tested** | No hardware available |

## Issues found during testing and fixed

1. **Black video with the libmpv backend** — media_kit initialized and reported 1080p but produced no frames on the emulator. Replaced with ExoPlayer (`video_player`), which renders correctly and keeps hardware decoding and audio-track selection.
2. **TV connect screen crash** — split-column layout inside a scroll view produced infinite height on the 960×540 TV viewport, blanking the screen. Switched to a single-column form below 1200 px and removed the stretch alignment.
3. **Player controls unreachable by touch** — the full-screen tap handler swallowed taps on the transport row. Moved the tap target to the video layer only.
4. **Zap toast stretched full height** — a `Column` inside the toast's `Row` expanded to the maximum height; pinned it to `MainAxisSize.min`.
5. **Hero action overflow on phones** — three fixed-width buttons exceeded 360 dp; the secondary action is now hidden on compact widths and the row wraps.
6. **Selected vs. focused category looked identical** — selection now uses a tint plus an accent bar; focus keeps the bright ring.
7. **Stale resolution chip after zapping** — resolution is reset when a new channel opens.
8. **Player controls hard to see** — primary buttons now use a white focus ring instead of violet-on-violet.

## Polish pass — 13 Dec 2026

Dependencies were upgraded (Riverpod 3.x with `.value` and `Notifier` migrations, `video_player` 2.14, `flutter_svg` 2.6, `intl` 0.20, `package_info_plus` 10, `device_info_plus` 13, `url_launcher` 6.3, localisation delegates) and the UI was refined. Automated checks after the changes: `flutter analyze` clean, 21 unit/widget tests passing, `flutter build apk --debug` and `--release` succeeding.

| Area | Result | Evidence |
| --- | --- | --- |
| Home: resume-first hero with Continue watching badge, category chips, staggered entrance | Pass | `docs/screenshots/home.png` |
| Player chrome: logo, live/category, clock, resolution chip, channel number, animated name | Pass (phone + TV) | `docs/screenshots/player.png`, `player-tv.png` |
| Search: recent searches and recent channels | Pass | device capture |
| Settings: real package version, provider website, device profile row, clear searches | Pass (TV) | `docs/screenshots/settings-tv.png` |
| TV rail focus via Left key | Pass | `docs/screenshots/rail-tv.png` |
| Nightly-style playback and zapping after the upgrade | Pass | Nova One / Aurora News 24 played on both emulators |
| Release APK 57 MB install, launch and HLS playback on Android TV | Pass | `app-release.apk` installed over the debug build and streamed 784×350 H.264 |

Issues found in this pass and fixed:

1. **Duplicated player tools on wide screens** — favourite, guide and subtitle buttons appeared in both the top and bottom bars; the bottom bar now keeps only the control hint.
2. **TV navigation rail unreachable by D-pad** — the rail lives outside the branch navigator's focus scope, so directional traversal never entered it. A focus bridge now moves focus to the rail when Left is pressed at the left edge of the content (width ≤ 150 px) and back to the content on Right. This was the one genuinely broken 10-foot flow.
3. **Resume badge mislabelled** — the hero promoted the last watched channel as "Featured"; it now reads "Continue watching" for that channel.

## iptv-org + editorial redesign — 13 Dec 2026

The app no longer ships a demo-first experience: the connect screen defaults to the public iptv-org directory (region or category), and the interface was rebuilt on a cinema-navy/cobalt design system.

| Check | Result | Evidence |
| --- | --- | --- |
| Public library connect (India) | Pass | 820 channels across 23 categories fetched from `iptv-org.github.io/iptv/countries/in.m3u` |
| Real live playback | Pass | Multiple Indian channels (4TV News, Aakaash Aath, Apna Punjab TV) streamed H.264 in 240p/720p on both emulators |
| Category tabs (Home + Live TV) | Pass | Underlined index tabs, counts, D-pad and touch selection |
| Player auto-rotate | Pass | `user_rotation=1` rotated the activity to landscape while streaming; portrait restored on exit |
| Bottom navigation insets | Pass | Labels clear the Android navigation bar after the fixed inset fix |
| TV connect screen | Pass | Fixed a layout crash (`Expanded` inside `Wrap`) that blanked the form; region/category chips are now D-pad scrollable |
| TV home / player | Pass | Rail focus, hero index numeral, bronze transport controls |

Issues found in this pass and fixed:

1. **Connect screen blanked on TV** — the new source tabs used `Expanded` inside a `Wrap`, which throws during layout; replaced with a fixed three-column row and chip pickers instead of dropdowns.
2. **Bottom navigation labels clipped** — edge-to-edge mode leaves the bar under the system navigation; a fixed bottom inset keeps labels visible.
3. **Channel names carried quality suffixes** — "Aastha (576p)" now parses to "Aastha"; the stream engine reports resolution separately.
4. **Multi-group playlists** — `group-title="Movies;Series"` now files under the first group instead of a hyphenated pseudo-category.
5. **AI-generic palette** — the violet/cyan/glow system was replaced with a cinema-navy palette, cobalt accent, artwork-led tiles, pill bottom-navigation indicators and a TV rail with a clear selected state; radii tightened, glows removed.

## Not performed / open verification

- Physical Android phone, tablet and Android TV hardware.
- A paid Xtream panel (none was supplied): the public iptv-org path is verified, but account expiry/connection limits are only exercised by the adapter's contract tests.
- iptv-org stream reliability: channels are community-maintained and some are offline or geo-blocked; those surface as the retry/backup error state.
- Network interruption and recovery during playback (airplane mode) — retry/backup logic exists but was not exercised on device.
- Orientation changes, multi-window and picture-in-picture.
- Soak test and memory profiling over multi-hour sessions.
- Accessibility screen-reader pass (semantics labels are present on focusable cards).
