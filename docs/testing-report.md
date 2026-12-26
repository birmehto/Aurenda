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
| Last re-verification | 16 Dec 2026 — motion and depth UI pass |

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

## Cross-platform player pass — 16 Dec 2026

Playback moved from `video_player` (Android/iOS only) to `media_kit`/libmpv, which has a
real implementation on Android, iOS, Linux, macOS, Windows and web.

| Area | Result | Evidence |
| --- | --- | --- |
| HLS playback on Linux desktop (release build) | Pass | 4TV News plays; `pactl` shows an `mpv` sink-input at 100%; resolution chip reads 720p from mpv's height stream |
| HLS playback on the Android emulator | Pass | verified with `-gpu swiftshader_indirect`; picture, chrome and resolution chip all render |
| Phone back from player | Pass | returns to Home upright, engine muted/stopped/disposed, `dumpsys audio` shows no started players |
| Audio track selection | Pass (code path) | `player.stream.tracks` → `setAudioTrack`; the track sheet lists mpv's audio tracks |
| Automated checks | Pass | `flutter analyze` clean, 107 tests passing |
| Release artefacts | Pass | `--split-per-abi` APKs and an AAB instead of the 101 MB universal APK |

Notes from this pass:

1. mpv needs a GL context. Under `-gpu host` the emulator's EGL context creation fails
   (`mpv: Could not create EGL context`) and the picture stays black even though audio runs.
   `-gpu swiftshader_indirect` fixes it; real devices are unaffected.
2. The bottom player bar passed `stops: null` in portrait but three stops in landscape. The
   list is now explicit for both branches, so a rotation mid-build cannot mismatch them.

## Provider + desktop pass — 16 Dec 2026

| Area | Result | Evidence |
| --- | --- | --- |
| Connecting a provider no longer throws `CircularDependencyError` | Pass | `test/features/catalog/catalog_provider_graph_test.dart` reproduces the graph and passes |
| Connect → catalogue on Linux desktop | Pass | public iptv-org directory loads 820 channels / 23 categories in the release build |
| Desktop reflow: 1366×736, 1280×720, 900×680 windows | Pass | `docs/screenshots/home-desktop.jpg`, sidebar above 960 px, bottom bar below |
| Hero scales with the window instead of a fixed 460 dp | Pass | 380 dp at 1920×1080, 300 dp at 1024×600, 279 dp at 900×620 |
| Automated checks | Pass | `flutter analyze` clean, 107 tests passing |

Root cause of the connection error: `CredentialsController.connect()` called
`ref.invalidate(catalogProvider)` while `CatalogController` itself watched
`credentialsProvider`, which Riverpod 3 rejects as a self-dependency.
`connect()` and `disconnect()` now update the credentials state directly and
bump `providerRevisionProvider`, which the catalogue watches, so reconnecting
with equal credentials still reloads without re-reading secure storage.

## Design pass — 15 Dec 2026

Theme and layout were rebuilt around a cinema-black canvas with one amber accent, artwork-first channel cards and a broadcast-frame hero.

| Area | Result | Evidence |
| --- | --- | --- |
| Home: broadcast-frame hero, category rail, resume and favourites rails | Pass | `docs/screenshots/home.jpg` |
| Live TV: two-column artwork grid, pill category filter, live tally per card | Pass | `docs/screenshots/live.jpg` |
| Search: field, jump back in, category browse | Pass | `docs/screenshots/search.jpg` |
| Connect: source tabs, searchable region/category sheets, labelled playlist source | Pass | `docs/screenshots/connect.jpg` |
| Settings: provider summary, playback and experience groups | Pass | `docs/screenshots/settings.jpg` |
| Player: single title, live/category/resolution chips, HLS playback, hide/reveal chrome | Pass | `docs/screenshots/player.jpg` |
| Back from player | Pass | returns to Home upright with `mCurrentRotation=ROTATION_0` and zero audio players |
| Automated checks | Pass | `flutter analyze` clean, 94 tests passing, release APK 59.8 MB |

Issues found in this pass and fixed:

1. **Back from the player left the phone in landscape** — the player's `PopScope` popped the route itself, so the orientation restore could run after the engine had torn the frame down. Back now restores chrome and portrait first, then pops, and the stream is stopped in the same step.
2. **Phone landscape was treated as a ten-foot layout** — `isTelevisionFriendly` now requires a 600 dp shortest side, so a rotated phone no longer gets television spacing and a 460 dp hero.
3. **Duplicate player title** — the overlay repeated the channel name already shown in its top bar.

## Motion and depth pass — 16 Dec 2026

The cinema-black + amber language was kept, but the surfaces gained depth and the interface gained restrained motion. Navigation structure, focus bridging, saved state and the connect flow are unchanged.

| Area | Result | Evidence |
| --- | --- | --- |
| Ambient backdrop: drifting warm key light, cool fill and vignette behind every tab | Pass | `docs/screenshots/home.jpg` |
| Bottom bar: blurred glass, sliding amber indicator, gradient selected pill | Pass | `docs/screenshots/live.jpg` |
| Home: hero parallax while paging, gloss edge, segmented progress rail, channel chevrons | Pass | `docs/screenshots/home.jpg` |
| Channel cards and buttons: gradient surfaces, focus glow and wash, spring press | Pass | `docs/screenshots/live.jpg` |
| Search: animated landing/results/empty switch, category colour dots, refined chips | Pass | `docs/screenshots/search.jpg` |
| Settings: section accent ticks, layered provider card, tinted icon tiles, glow status pill | Pass | `docs/screenshots/settings.jpg` |
| Connect: amplified ambient wash, animated source-panel switch, gradient source tabs | Pass | `docs/screenshots/connect.jpg` |
| Player: top and bottom chrome slide separately, pulsing tuning ring, glass transport, animated zap toast | Pass | `docs/screenshots/player.jpg` |
| Android TV: hero stage, rail selection pill, settings cards, connect form and player chrome | Pass | `docs/screenshots/home-tv.jpg` |
| Reduced motion | Pass | With the setting on, two frames 3 s apart were pixel-identical; with it off the backdrop drift was measurable across the full screen |
| Automated checks | Pass | `flutter analyze` clean, 94 tests passing, debug APK installed on both the Pixel 7 and Android TV emulators |

Issues found in this pass and fixed:

1. **Compact hero overflowed by 4 px** — Pixel 7 font metrics exceeded the measured title height on the resume slide; the compact height now reserves a small safety margin.
2. **Ambient backdrop never started** — the animation controller was kicked off in `initState`, before `MediaQuery` was available, so reduced-motion could not be read; start/sync moved to `didChangeDependencies`.
3. **Infinite animations would stall widget tests** — the backdrop and other looping motion are confined to the shell; card and header widgets use one-shot implicit animations so `pumpAndSettle` still terminates.
4. **Selected tab glow overwhelmed the bar** — the first pass painted a wide amber wash behind the icon; softened to a translucent gradient pill with a short glow.

## Polish pass — 13 Dec 2026

Dependencies were upgraded (Riverpod 3.x with `.value` and `Notifier` migrations, `video_player` 2.14, `flutter_svg` 2.6, `intl` 0.20, `package_info_plus` 10, `device_info_plus` 13, `url_launcher` 6.3, localisation delegates) and the UI was refined. Automated checks after the changes: `flutter analyze` clean, 21 unit/widget tests passing, `flutter build apk --debug` and `--release` succeeding.

| Area | Result | Evidence |
| --- | --- | --- |
| Home: resume-first hero with Continue watching badge, category chips, staggered entrance | Pass | `docs/screenshots/home.jpg` |
| Player chrome: logo, live/category, clock, resolution chip, channel number | Pass (phone + TV) | `docs/screenshots/player.jpg` |
| Search: recent searches and recent channels | Pass | device capture |
| Settings: real package version, provider website, device profile row, clear searches | Pass (phone + TV) | `docs/screenshots/settings.jpg` |
| TV rail focus via Left key | Pass | device capture |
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
