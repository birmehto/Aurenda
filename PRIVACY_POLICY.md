# Privacy Policy for Airlit

**Effective Date:** [Insert Date, e.g., January 2, 2027]  
**App Name:** Airlit (`Airlit: IPTV & M3U Player`)  
**Package ID:** `com.bir.airlit`  
**Developer:** [Insert Your Name or Company Name]  
**Contact Email:** [Insert Your Support/Privacy Email]

---

## 1. Overview

Airlit is a media player application for Android phones, tablets, Android TV, and desktop devices that allows you to play user-supplied M3U/M3U8 playlists and Xtream Codes API streams.

**Airlit does not require an account, does not operate its own user-data backend servers, and does not collect, sell, or store your playlist credentials or viewing history on developer servers.**

This Privacy Policy explains what information is stored locally on your device, what network requests the app makes, and how third-party advertising services (Google AdMob) may collect data.

---

## 2. Information Stored Locally on Your Device

All personal app data stays locally on your device (with Android cloud backup disabled via `allowBackup="false"`):

- **Provider Credentials (Xtream Codes / M3U URLs):** Saved locally using platform-encrypted secure storage (**Android Keystore** via `flutter_secure_storage`). Public/non-secret M3U playlist URLs may also be stored in local app preferences so the app reopens directly to your library.
- **App Preferences:** Theme mode (Dark / Light / System), accent color, view mode (Grid / List / Auto), grid density, HLS preference, screen-awake setting, channel-number visibility, and reduced-motion preference.
- **Library Cache & Channel Logos:** Parsed playlist metadata and downloaded channel logo images are cached locally to improve loading speed and reduce network usage.
- **Saved Channels, Watch History & Search History:** Stored locally on your device only.

**No diagnostic log files:** Airlit does **not** record or persist diagnostic log files, crash logs, or viewing telemetry on disk or send them to any developer server.

### How to Delete Your Local Data
You can clear or remove data at any time inside **Settings → Data** or **Settings → Disconnect**:
- Clear watch history
- Clear saved channels
- Clear recent searches
- Clear cached images
- Disconnect provider (removes stored credentials and cached playlist)
- Uninstalling the app deletes all locally stored Airlit data.

---

## 3. Direct Third-Party Network Connections

Airlit connects directly from your device to the URLs and servers **you choose** to use:

- **Your IPTV / M3U / Xtream Codes Provider:** Your device sends authentication details and requests playlists, channel logos, and media streams directly to your configured provider. Airlit does not proxy or intercept those requests.
- **Public Playlist Directories (if selected):** If you choose to load a community playlist URL (for example, `iptv-org.github.io`), your device fetches that playlist directly from that host.
- **Channel Logo Servers:** Channel logos referenced inside your playlist are downloaded directly from the URLs listed in that playlist.

Those third-party servers operate under their own privacy policies and may log standard connection metadata (such as your IP address or User-Agent). Note: if you enter an unencrypted `http://` playlist or stream URL, data sent to that third-party server is not encrypted with TLS. Use `https://` URLs whenever your provider supports them.

---

## 4. Advertising & Consent (Google AdMob)

On mobile devices (Android phones and tablets), Airlit uses **Google AdMob** (Google Mobile Ads SDK) to display non-interruptive sponsored native cards while browsing. **Ads are not shown on Android TV or desktop layouts, during video playback, inside Saved channels, or inside active Search results.**

Depending on your region and consent choices, Google AdMob may collect or process:
- **Advertising ID** (Google Advertising ID)
- **Device & app information** (device model, OS version, screen size, approximate IP-based location, app version)
- **Ad interaction & diagnostic performance data** (impressions, clicks, ad load reliability)

Google's use of advertising data is governed by Google's Privacy Policy and Advertising Policies:
- [Google Privacy Policy](https://policies.google.com/privacy)
- [How Google uses information from sites or apps that use its services](https://policies.google.com/technologies/partner-sites)
- [Google AdMob & Google Ad Manager Privacy](https://support.google.com/admob/answer/6128543)

### Consent & Managing Ad Choices
Where required by law (such as the EEA, UK, and certain US states), Airlit uses **Google's User Messaging Platform (UMP)** to request your consent before serving ads. You can update or withdraw your consent at any time via **Settings → Ads → Ad privacy options** (when applicable in your region), or reset/limit your Advertising ID in **Android Settings → Privacy → Ads**.

---

## 5. Device Permissions Used

Airlit requests only the minimal permissions required to function:

- `INTERNET` — Load your configured playlists, channel logos, media streams, and mobile ads.
- `ACCESS_NETWORK_STATE` — Check connectivity status for loading streams and ads reliably.
- `WAKE_LOCK` — Keep the screen awake while watching live video (can be turned off in **Settings → Playback → Keep screen awake**).

Airlit does **not** request access to your camera, microphone, contacts, precise GPS location, SMS, phone calls, or external file storage.

---

## 6. Children's Privacy

Airlit is a general-purpose media player and is not directed at children under 13 (or the minimum age required by local law). We do not knowingly collect personal information from children. Because Airlit allows users to add external third-party playlists, parents and guardians should supervise the content sources added to the device.

---

## 7. Security

Credentials are stored locally using the Android Keystore with Android cloud backup disabled (`allowBackup="false"`). While no method of electronic storage or transmission over the internet is 100% secure, Airlit minimizes risk by keeping user credentials strictly on-device and operating zero developer-run credential databases.

---

## 8. Data Sharing

- **Developer:** Airlit does not collect, sell, rent, or trade your personal data.
- **Third Parties:** The only third-party SDK receiving device/advertising identifiers on mobile is **Google AdMob** (described in Section 4), plus any external playlist/stream servers you explicitly configure (Section 3).

---

## 9. Your Rights (GDPR, UK GDPR, CCPA/CPRA, and Similar Laws)

Because Airlit stores your playlists, favorites, and history locally on your device, you directly control, export/delete, and clear that data inside the app or by uninstalling it. For data processed by Google AdMob, you may manage consent in **Settings → Ads → Ad privacy options**, adjust Android Advertising ID settings, or visit [Google's Privacy Controls](https://myaccount.google.com/data-and-privacy).

---

## 10. Changes to This Privacy Policy

We may update this Privacy Policy as Airlit evolves (for example, when adding features or updating SDKs). Updates will be posted to this page with a revised Effective Date.

---

## 11. Contact

If you have questions about this Privacy Policy, please contact:

- **Developer:** [Insert Your Name or Company Name]
- **Email:** [Insert Your Support/Privacy Email]
- **Website (optional):** [Insert URL]

> **Publishing Note (remove this box before publishing):** Replace the bracketed fields above, host this file at a public HTTPS URL (e.g., GitHub Pages, Notion public page, or your domain), and paste that exact URL into **Google Play Console → App content → Privacy policy**.
