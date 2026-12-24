# Known limitations and unfinished items

## Deliberate v1 scope

- **EPG** — channel metadata already retains `epgChannelId`; the guide, now/next data and programme reminders are not implemented.
- **Catch-up / archive** — `Channel.hasArchive` and `tvArchive` are parsed but no archive browser exists.
- **VOD and series** — only live channels are fetched; the repository is ready for additional sections.
- **User profiles, parental controls, cloud sync** — not implemented.
- **Public iptv-org streams** — the directory is community-maintained: some channels are offline, geo-blocked, or require a referrer header. Those show the retry/next-channel card rather than failing silently. The "All countries" playlist is large (10k+ entries) and the first load takes noticeably longer than a single country.
- **Multi-language UI** — Material localisation delegates are wired for English, Hindi and Spanish, but app copy is still English-only and lives in widgets; ARB extraction is the next step.

## Player limitations

- **Embedded subtitle tracks** are not exposed in the player UI yet. Burn-in captions still render, and the engine (libmpv) can already read embedded subtitle tracks, so this is a UI gap rather than an engine limit. Audio track selection is supported.
- **Linux desktop playback** uses the system libmpv (install `libmpv2`; `libmpv-dev` to build). On an Android emulator, mpv needs a working GL context: boot the AVD with `-gpu swiftshader_indirect`, otherwise the picture stays black while audio plays.
- **No seeking** in live playback (the timeline is intentionally hidden). Catch-up/VOD will need a seek bar.
- **No picture-in-picture or background audio** by design.
- Codec support follows the device's hardware decoder: H.264/HLS is universal; HEVC and AC-3 depend on the TV/phone.

## Provider reality

- Some panels expose HTTP-only endpoints, so cleartext traffic is enabled. HTTPS is recommended.
- Provider catalogues occasionally contain dead channels; these surface the retry/backup/next controls rather than hanging.
- Xtream servers vary in field types (strings vs ints); the mapper normalises the common variants, but exotic panels may need adapter tweaks.
- M3U playlists can be very large; parsing is O(n) and happens off the UI isolate only at fetch time (a 100k-line playlist will take a moment on first load).

## Build and distribution

- Release builds are signed with the debug key for testing. A production keystore must be configured.
- The application id is `com.example.iptv`; change it before publishing.
- No Play Store listing assets or TV banner variants beyond the 320×180 banner.

## Demo library

- Demo channels stream public test assets (Big Buck Bunny, Apple BipBop, Tears of Steel, etc.). If those CDNs change or are rate-limited, the demo will show the stream error state. The app's own UI is unaffected.
