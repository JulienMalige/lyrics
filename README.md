<p align="center">
  <img src="assets/app-icon-rounded.png" alt="App icon" width="112">
</p>

<h1 align="center">Lyrics</h1>

<p align="center">
  <a href="https://github.com/JulienMalige/lyrics/actions/workflows/ios.yml"><img src="https://github.com/JulienMalige/lyrics/actions/workflows/ios.yml/badge.svg" alt="iOS app"></a>
</p>

<p align="center"><strong>Time-synced lyrics of the song playing in Apple Music, on the CarPlay screen, the Lock Screen and the Dynamic Island.</strong></p>

This is a personal build of **[DriveVerse](https://github.com/praveetgupta/driveverse)** by Praveet Gupta (MIT license), started from its commit `f79fffd` of 30 November 2026 with its whole history. All the hard parts are DriveVerse's; what this repository adds is under [What is different here](#what-is-different-here). The app still carries DriveVerse's name and icon.

<p align="center">
  <img src="assets/demo.gif" alt="Synced lyrics advancing on the iPhone lock screen" width="300">
</p>

<p align="center">
  <img src="assets/screenshots/home.png" alt="Home: now playing with the current lyric" width="200">
  <img src="assets/screenshots/lyrics.png" alt="Full-screen synced lyrics" width="200">
  <img src="assets/screenshots/settings.png" alt="Settings" width="200">
</p>

DriveVerse watches whatever song is playing, finds the synced lyrics for it, and shows the current line (plus the one coming up) right on your CarPlay display, lock screen, and Dynamic Island. You keep using Apple Music or Spotify exactly like you always do. DriveVerse just rides along and puts the words on screen.

It doesn't play any music of its own and it isn't a full CarPlay app. It reads what's playing and shows the lyrics; the widget's buttons are the only thing that touches playback.

Oh, and if you listen to Hindi, Punjabi, Russian, Japanese, or anything else that isn't written in the Latin alphabet, DriveVerse romanizes the lyrics so you can actually read along in English letters.

> **Lyrics and copyright.** The lyrics come from [LRCLIB](https://lrclib.net), a free community database. That is fine for a personal app and *not* for the App Store without a licensed lyrics provider, so this app goes to TestFlight only and will never be submitted to the store. Lyrics are cached on the device alone, for 30 days at most.

---

## What it does

- **Reads your current song** from Apple Music (via the local MediaPlayer framework) or Spotify (via the Spotify Web API).
- **Fetches synced (LRC) lyrics** from LRCLIB and keeps them lined up with the music as it plays.
- **Shows the current + next line** as a Live Activity — the same tile appears on your **CarPlay** screen, **lock screen**, and **Dynamic Island** on iOS 26.
- **A CarPlay dashboard widget** (small, also for the Home Screen and StandBy): the current line as large as it fits, the next one when there is room, and play, pause and next buttons for Apple Music.
- **Romanizes non-English lyrics** into Latin letters on the device (Hindi, Cyrillic, Japanese, Korean, and more).
- **Keeps working while you drive** through a "Drive Mode" that stops iOS from freezing the app in your pocket.
- **A full-screen scrolling lyrics view** in the app itself, for passengers or when you're parked.

No account to make, no server, no analytics, no tracking. Everything happens on your phone.

## How it works

```
Apple Music ──(MediaPlayer, ~1s)──┐
                                  ├─► picks the active source ─► sync engine ─► lyrics on screen
Spotify ──────(Web API poll)──────┘         │                       │
                                            ▼                       ▼
                                   LRCLIB lyrics lookup     Live Activity
                                   (cached 30 days)         (CarPlay / lock screen / Dynamic Island)
```

A few details worth knowing:

- **Which source wins:** if Apple Music is playing, it's used (it's local and exact). Otherwise a playing Spotify track is used. You can also pin one source in Settings.
- **Staying in sync:** between updates, the app estimates the current playback position and finds the matching lyric line. If you skip or seek, it notices and snaps to the right line.
- **CarPlay:** iOS 26 automatically mirrors the lock-screen Live Activity onto the car screen. There's no CarPlay entitlement and no CPTemplate code here.
- **The widget:** a widget can't follow a song by itself, so the app writes the song, its timed lines and the playback position to a file the two share (an App Group), and the widget turns it into one dated entry per line. A song costs one or two of WidgetKit's limited reloads, not one per line. The buttons are `AudioPlaybackIntent`s, which iOS runs in the app.

## What is different here

- The bundle ids are `com.julienmalige.lyrics` and `com.julienmalige.lyrics.widgets`, and the version starts again at 1.0.
- There is no Mac: GitHub Actions makes the Xcode project, tests, signs and uploads the app (next section). The project and the two `Info.plist` files are generated from `project.yml`, so they are no longer in the repository.
- The CarPlay dashboard widget (`DriveVerse/Shared`, `DriveVerse/Widget`, `DriveVerseWidgets/LyricsWidget.swift`).
- A privacy manifest, which App Store Connect asks for.

Upstream is the git remote `upstream` (pushing to it is disabled); its later changes can be merged from there. The folders keep DriveVerse's names to make that easy. `Claude.md` is DriveVerse's original build specification, kept for reference (the code's comments cite its sections).

## Build and release

`.github/workflows/ios.yml` runs on a GitHub macOS runner when the app, its widgets, its tests or the project change on `main`, or by hand:

```sh
gh workflow run ios.yml --repo JulienMalige/lyrics                    # to TestFlight
gh workflow run ios.yml --repo JulienMalige/lyrics -f upload=false    # test, sign and export, no upload
```

It runs the core tests (`scripts/test.sh`), generates the project with XcodeGen, archives, signs and uploads. The build number is the run number. A commit message with `[test only]` tests and compiles without uploading. Then, from a machine with the App Store Connect key, `node scripts/testflight.mjs <build>` waits for Apple to process the build and gives it the top section of `CHANGELOG.md` as its "What to Test" note. If Apple refuses the build it says why: the upload succeeds all the same, and otherwise only an e-mail tells. One such reason is checked before each build (`scripts/check-intents.mjs`: no App Intent text may contain "apple").

From April 2027 Apple takes only builds made with Xcode 27 (the iOS 27 SDK); these use Xcode 26.6.

GitHub is sometimes short of Apple-silicon Macs and drops a job after 15 minutes in the queue ("not acquired by Runner"). Its Intel Macs have the same Xcode; this moves the builds there, and deleting the variable moves them back:

```sh
gh variable set MACOS_RUNNER --repo JulienMalige/lyrics --body macos-26-intel
gh variable delete MACOS_RUNNER --repo JulienMalige/lyrics
```

| Item | Value |
|---|---|
| App record | "Dash Lyrics" (`6853109451`), SKU `Lyrics`, made by hand on 2026-12-28 |
| TestFlight | internal group "Internal" (`34081300-…`), every build; first build: 1.0 (3) |
| Bundle ids | `com.julienmalige.lyrics` (`FH6YP2Q8X6`) and `com.julienmalige.lyrics.widgets` (`JTHKQXB4BG`), registered by API on 2026-12-28 with the App Groups capability |
| App Group | `group.com.julienmalige.lyrics`, on both App IDs since 2026-12-28 (what the app shares with its widget) |
| Profiles | "Lyrics iOS App Store 2" and "Lyrics Widgets iOS App Store 2" (the number goes up at each renewal), until 2027-09-14, on the team's distribution certificate |

The app record in App Store Connect and an App Group can only be made by hand: Apple's API has no call for either. After any change to the two App IDs their profiles turn invalid: `node scripts/apple-setup.mjs --renew` makes them again, then the two profile secrets are set from the new files:

```sh
gh secret set DIST_PROFILE_BASE64 --repo JulienMalige/lyrics < ~/.config/lyrics/app.profile.b64
gh secret set DIST_WIDGETS_PROFILE_BASE64 --repo JulienMalige/lyrics < ~/.config/lyrics/widgets.profile.b64
```

Repository secrets: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_TEAM_ID`, `ASC_KEY_P8`, `DIST_P12_BASE64`, `DIST_P12_PASSWORD` (the team's, shared with the other apps), `DIST_PROFILE_BASE64`, `DIST_WIDGETS_PROFILE_BASE64`. Nothing secret is ever committed.

On a Mac: `cp DriveVerse/Resources/Secrets.example.plist DriveVerse/Resources/Secrets.plist` (the Spotify client id, needed only for Spotify), `cp Config/Local.example.xcconfig Config/Local.xcconfig` with your own team and prefix, `./scripts/generate.sh` (it fetches XcodeGen if there is none), then open `DriveVerse.xcodeproj`.

## First-launch permissions

- **Media & Apple Music** — needed to see what Apple Music is playing.
- **Live Activities** — turn on **More Frequent Updates** under Settings → Apps → DriveVerse → Live Activities, or the lyrics stop updating after about 30 seconds in the background.
- **Location (While Using)** — asked the first time you turn on Drive Mode. It's how the app stays awake in the background (explained below). Say yes to the "Always" upgrade later only if you want the hands-free CarPlay automation.

## Using it in the car

1. Connect your phone to CarPlay and play something in Apple Music or Spotify.
2. Open DriveVerse and turn on **Drive Mode**.
3. When a song with synced lyrics plays, the lyrics tile shows up on the car screen (and your lock screen and Dynamic Island).

### Add the widget to the car

On the iPhone: **Settings → General → CarPlay → your car → Widgets**, and add **Lyrics**. In the car, the widgets are on the page left of the CarPlay Dashboard: swipe right to get there (iOS 26; it is the other side in right-hand-drive cars).

### Turn it on automatically when you get in

You don't have to open the app every time. DriveVerse includes two Shortcuts actions — **Start Drive Mode** and **Stop Drive Mode** — so your phone can do it for you:

1. Open the **Shortcuts** app → **Automation** → **+**.
2. Pick **CarPlay** → **Connects** → **Run Immediately** → add the **Start Drive Mode** action.
3. Make a second one: **CarPlay** → **Disconnects** → **Run Immediately** → **Stop Drive Mode**.

The same steps are also inside the app: **Settings → Drive Mode & battery → Start automatically with CarPlay**.

Now getting in the car starts DriveVerse in the background and puts up the lyrics tile on its own (it shows "♪ Waiting for music…" until you press play). Leaving the car shuts it all down so nothing keeps running in the background.

### Why Drive Mode needs to exist

iOS freezes apps a few seconds after you lock the phone or switch away, which would freeze the lyrics too. Drive Mode keeps DriveVerse running using a very low-power background location session (rough, city-block-level accuracy — the location is thrown away instantly and never stored or sent anywhere).

Why location and not the old "play silent audio" trick? Because iOS specifically blocks apps from updating Live Activities when the only reason they're awake is playing background audio. A location session is the same approach navigation apps use, and it's the one that actually lets the lyrics keep updating. It does use some battery, which is why Drive Mode is a manual toggle — and why the CarPlay automation above is handy, since it switches off the moment you leave.

## Privacy

Everything stays on your phone. There's no backend, no account, and no analytics.

- Song info is read locally (Apple Music) or from your own Spotify account over HTTPS.
- Only the basic track details (title, artist, album, length) are sent to LRCLIB to look up lyrics.
- Your Spotify login token is stored in the iOS Keychain.
- Lyrics are cached on disk for up to 30 days. Settings → Clear Cache wipes them.
- Drive Mode's location fixes are discarded immediately — nothing is saved or transmitted.
- Lyric romanization happens on the device. No text is sent anywhere for it.

## Running the tests

There's a full unit test suite (Swift Testing). The workflow runs it before every build; on a Mac, **Cmd-U** in Xcode or:

```bash
./scripts/test.sh
```

It covers lyric parsing, title/artist matching, the sync engine, the LRCLIB client and its fallbacks, the on-disk cache, Spotify auth (PKCE, token refresh, response parsing), source arbitration, lyric romanization, and the Live Activity update logic.

## Good to know / limitations

- Without Drive Mode on, updates stop shortly after the app goes to the background. That's expected — Drive Mode is the fix.
- Spotify position is polled every few seconds, so a seek in Spotify can take a moment to catch up. Apple Music is instant.
- The full-screen lyrics view is display-only: tapping a line doesn't seek.
- If a song isn't in LRCLIB, you'll see "No lyrics found." Misses are re-checked the next day; hits are cached.
- Romanization uses the standard system transliteration, which is very readable but occasionally a little literal.
- The widget's lines come from the app, so it needs Drive Mode to follow the next song by itself. Without it, the widget finishes the current song and then waits; its ▶ button brings it back in step. The buttons do nothing in cars without a touchscreen (CarPlay's rule).
- The app is dark-only by design — the whole UI is built around the Night Drive palette, so Light Mode isn't offered.

## How the project is organized

```
Config/           Shared xcconfig build settings (Base.xcconfig + your gitignored Local.xcconfig)
DriveVerse/
├── App/            App entry point, Drive Mode shortcuts, demo mode, and the main wiring
├── Core/
│   ├── NowPlaying/ Apple Music + Spotify sources and which one to trust
│   ├── Lyrics/     LRCLIB client, parser, matcher, cache, romanizer
│   ├── Sync/       Keeps the lyric line matched to the playback position
│   ├── Auth/       Spotify login (PKCE, Keychain, token refresh)
│   ├── Setup/      What the Home setup card checks
│   ├── Format/     Small display helpers (e.g. time formatting)
│   └── KeepAlive/  Drive Mode background location session
├── LiveActivity/   The lyrics tile shown on CarPlay / lock screen
├── Shared/         What the app and the widget extension both use: the song's snapshot and timeline, the tiles, the button intents
├── Widget/         Decides when the widget needs a new snapshot
├── Features/
│   ├── Home/       The home screen and its cards
│   ├── LyricsView/ The full-screen synced lyrics view
│   ├── Settings/   Settings and the Drive Mode guide
│   └── Shared/     The Night Drive palette and shared view bits
└── Resources/      Assets, privacy manifest, Secrets files
DriveVerseWidgets/  The CarPlay widget, the Live Activity and the Dynamic Island
DriveVerseTests/    The test suite
scripts/            App Store Connect by API, TestFlight notes, tests, project generation
```

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen). `Package.swift` is a helper so the core logic can be tested on a Mac without a device.

## Built with

Swift, SwiftUI, ActivityKit, WidgetKit, MediaPlayer, and Core Location. No third-party libraries. Lyrics by [LRCLIB](https://lrclib.net).

## License

DriveVerse and this build of it are released under the [MIT License](LICENSE), © Praveet Gupta for DriveVerse. Note that this applies to the app's own code only, not to any song lyrics, which belong to their respective owners and are fetched from LRCLIB for personal use.
