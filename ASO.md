# Airlit — Google Play Store ASO Strategy & Listing Copy

**Locked App Title:** `Airlit: IPTV & M3U Player` *(25 / 30 characters)*  
**Launcher Name (Home Screen):** `Airlit`  
**Package ID:** `com.bir.airlit`  
**Category:** Video Players & Editors  
**Primary Goal:** Maximize organic keyword discovery, Play Store review approval safety, and install conversion rate (CVR).

---

## 1. Competitor Positioning & Download Hook

| App | Strongest Hook | Weakness | Airlit's Edge |
|---|---|---|---|
| **TiviMate** | Living-room Android TV leader | Phone experience lags behind | **One crisp, native UI** across phone, tablet & Android TV |
| **IPTV Smarters** | Huge brand search volume | Dated, cluttered, ad-heavy UI | **Borderless cinema UI**, zero sticky bottom banners, zero playback pop-ups |
| **Televizo** | Clean mobile + TV player | Visual design feels utilitarian | **16:9 artwork tiles, color-blocked categories, Dark & Light modes, 6 accents** |
| **OTT Navigator** | Deep power-user options | Complex and intimidating | **Fast, simple, ready in seconds** with clean defaults |

### Conversion Angle ("Why users tap Install over competitors")
1. **Looks like a flagship streaming app**, not a dated utility.
2. **Respects the viewer**: no full-screen pop-up ads interrupting playback, no sticky banners next to bottom nav buttons.
3. **Works everywhere**: touch-friendly on phones/tablets and full D-pad remote support on Android TV.
4. **Private & lightweight**: local Android Keystore encryption, no account required, no diagnostic log files.

---

## 2. Final Store Listing Metadata (Copy-Paste Ready)

### Title *(25 / 30 chars)*
```text
Airlit: IPTV & M3U Player
```

### Short Description *(77 / 80 chars)*
```text
Fast M3U & Xtream Codes player for phone & Android TV. Clean, private design.
```

**A/B Test Variants:**
- `Modern M3U8 & Xtream media player with HLS, subtitles, D-pad & dark/light mode.` *(79 chars)*
- `Play your M3U & Xtream playlists smoothly on mobile, tablet, and Android TV.` *(76 chars)*

### Full Description *(~2,380 / 4,000 chars)*
```text
Airlit is a fast, modern IPTV and M3U media player built for phones, tablets, and Android TV. Load your own M3U playlists or Xtream Codes logins and browse effortlessly with a clean, cinema-inspired interface—with zero pop-ups blocking playback.

BUILT FOR SPEED AND CLARITY
• Smooth browsing across large playlists with instant search by name, category, or channel number
• Switch between 16:9 artwork grid view and compact channel list view with one tap
• Color-coded category discovery and horizontal home shelves for faster navigation
• Continue watching and pinned Saved channels stay one tap away (with Undo on accidental removal)

POWERFUL PLAYBACK CONTROLS
• Plays your HLS (.m3u8) and MPEG-TS streams via a high-performance native playback engine
• Always-black distraction-free player with quick slide-over Channel Guide
• Audio & subtitle track selector, playback speed control, aspect-ratio cycling, and control lock
• Direct numeric channel entry, double-tap/arrow zapping, vertical volume drag, and screen-awake toggle
• Automatic backup stream fallback when your playlist provides alternate URLs

DESIGNED FOR PHONE, TABLET & ANDROID TV
• Native touch layout on phones and tablets with thumb-friendly controls
• Full D-pad remote focus navigation on Android TV with crisp high-contrast focus outlines
• Dark mode, Light mode, and System theme—plus 6 curated accent colors and reduced-motion support

PRIVATE & RESPECTFUL BY DESIGN
• Credentials are encrypted locally using the Android Keystore—never sent to any Airlit server
• No Airlit account required, no diagnostic log files written to disk
• No full-screen interstitial ads interrupting playback or channel switching; no sticky bottom banners cluttering your screen

SUPPORTED FORMATS
• M3U / M3U8 playlist URLs
• Xtream Codes API logins
• HLS and MPEG-TS stream playback

DISCLAIMER
Airlit is a neutral media player application only. Airlit does not provide, host, sell, endorse, or distribute any TV channels, playlists, live streams, movies, or subscriptions. Users must supply their own legal content via M3U playlists or Xtream Codes credentials. Airlit is not affiliated with any third-party content or IPTV provider.
```

---

## 3. Keyword Map

| Priority | Keywords | Where Used |
|---|---|---|
| **Tier 1 (Highest Volume)** | `IPTV player`, `M3U player`, `M3U8` | Title, Short Desc, Long Desc (4–5× natural) |
| **Tier 2 (High Intent)** | `Xtream Codes`, `Xtream player`, `Android TV IPTV`, `smart TV player` | Short Desc, Long Desc, TV listing |
| **Tier 3 (Feature Long-Tail)** | `HLS player`, `MPEG-TS`, `channel guide`, `subtitles`, `audio tracks`, `D-pad remote`, `dark mode` | Long Desc bullets, Screenshots |
| **Do NOT Use (Policy / Spam)** | `free TV channels`, `watch live sports`, `free movies`, `IPTV subscription`, `ESPN/HBO/Netflix/Sky`, `best`, `#1`, `top`, `download now` | Never |

---

## 4. Screenshot Order & Captions (Matches `IMAGE_PROMPTS.md`)

1. **Slide 1:** `AIRLIT MEDIA PLAYER` — **Fast M3U & Xtream Player** *(Home spotlight)*
2. **Slide 2:** `GRID OR LIST VIEW` — **Browse Channels Like Cinema** *(16:9 tile grid)*
3. **Slide 3:** `SMOOTH PLAYBACK` — **Instant Zapping & Live Guide** *(Landscape player + drawer)*
4. **Slide 4:** `INSTANT DISCOVERY` — **Find Any Channel in Seconds** *(Color-blocked Search categories)*
5. **Slide 5:** `YOUR STYLE` — **Dark, Light & 6 Accents** *(Dual dark/light Settings)*
6. **Slide 6:** `PHONE · TABLET · ANDROID TV` — **Private. Fast. Remote-Ready.** *(Connect + TV rail)*

---

## 5. Google Play Console Setup & Data Safety Mapping

- **Category:** `Video Players & Editors`
- **Tags:** `Video player`, `Media player`, `Streaming`
- **Privacy Policy URL:** Host [PRIVACY_POLICY.md](PRIVACY_POLICY.md) on HTTPS and paste URL in *App content → Privacy policy*.
- **Data Safety Form (accurate to current build):**
  - *Does your app collect or share user data?* **Yes** (solely via **Google AdMob** on mobile).
  - *Data types (via AdMob SDK):* Device or other IDs (Advertising ID), Approximate location (IP-derived by AdMob), App interactions (ad impressions/clicks), Diagnostics (ad SDK performance/crash signals reported by Google Mobile Ads).
  - *Accounts:* No account creation or login to Airlit servers.
  - *App diagnostic logs:* None (removed completely from app code).
  - *Encryption in transit:* Yes for HTTPS playlists and AdMob; user-supplied `http://` URLs are unencrypted by user choice.
  - *Data deletion:* Users clear all local data in-app (**Settings → Data** / **Disconnect**) or by uninstalling.
- **Compliance Reminder Before Submitting:**
  - Consider hiding or disabling the `iptv-org` public playlist shortcut in your Play Store production flavor so reviewers see a strictly neutral "bring your own playlist" player on first launch.
  - Use **Managed Publishing** + **Open/Closed Testing** first before promoting to Production.

---

## 6. Localization & Growth Plan

1. **Translate Title, Short Description, and Screenshot Headlines first** into:
   - Spanish (`es-ES` / `es-419`), Portuguese (`pt-BR`), Arabic (`ar`), Hindi (`hi-IN`), German (`de-DE`), French (`fr-FR`), Turkish (`tr-TR`).
2. **Store Listing Experiments (run 1 test at a time for 14+ days):**
   - Test Icon Option A (staggered coral signal mark) vs Option B (play + signal ribbon).
   - Test Slide 1 screenshot caption (`Fast M3U & Xtream Player` vs `Clean IPTV Player. Zero Pop-Ups.`).
   - Test Short Description (primary vs TV-focused variant).
3. **First-Impression Review Prompt:** Ask satisfied viewers to rate Airlit only *after* a successful multi-session playback experience (never on launch or right after an error).
