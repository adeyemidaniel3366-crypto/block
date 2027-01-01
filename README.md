# Block Dash

Block Dash is an original 8×8 block-placement puzzle built with Flutter. Place pieces, clear full rows and columns, and keep a streak going to build combo multipliers.

## Run

```sh
flutter pub get
flutter run
```

The app locks to portrait on Android and iOS. `flutter test` runs the game-rule tests; `flutter analyze` checks Dart code.

## Included

- Weighted set of 29 non-rotating piece orientations, 8×8 board, 3-piece trays, simultaneous row/column clears, scoring, combo chain, and playable-tray generator.
- Drag overlay, snapped placement preview, hammers, coin purchases, game-over and revive rules, best score, pause/settings, and local persistence.
- Clear particles, pop and score effects, combo/multi-line callouts, shockwaves, confetti, screen shake, haptics, and synthesized original WAV cues.
- Mobile playback and effects are optimized: audio cues are preloaded into recyclable media-player pools, drag previews repaint only the board/tray preview, and effects repaint through the animation layer without rebuilding the full game screen each frame.
- Copy-ready build prompt in [BUILD_PROMPT.md](BUILD_PROMPT.md), plus implementation notes in [DECISIONS.md](DECISIONS.md).

## AdMob status

The project keeps Google test IDs as the development defaults. Your supplied Android app ID and ad unit are recorded in [ad_ids.dart](lib/config/ad_ids.dart). The ad unit is left unassigned until you confirm its format in AdMob. **Ads are not operational yet.** The Google Mobile Ads Flutter plugin was not in the local cache, and this machine could not resolve pub.dev. `AdService` remains disabled, so the reserved banner spaces are labeled as placeholders, rewarded ads do not grant rewards, and no test ad display is claimed.

When package access is restored, add `google_mobile_ads`, verify the package's current minimum Android/iOS versions, implement banner/interstitial/rewarded lifecycle in `AdService`, and test earned-reward timing and cadence on real devices. Replace sample IDs only in `lib/config/ad_ids.dart` before release.

## Release checklist

- Set a unique Android application ID and iOS bundle ID; configure release signing and store artwork.
- Replace all sample ad IDs in `lib/config/ad_ids.dart` and confirm the app IDs in the platform manifests.
- Add and verify a UMP consent flow for EU/UK audiences before personalized ads. Decide child-directed treatment and complete the Play Data Safety form and store listing disclosures.
- On real Android/iOS hardware, verify banner layout, rewarded completion/reward timing, interstitial cadence, 60 fps during combo effects, and airplane-mode behavior.
- Device-level checks and store setup have not been verified from this workspace.

## Verification

The game-rule suite is in `test/game_logic_test.dart`.

- `flutter analyze` — passed with no issues.
- `flutter test` — 11 game-rule tests passed.
- `flutter build web --release` — passed; output is in `build/web`.
- `flutter build apk --release` — passed after a clean rebuild. APK: `build/app/outputs/flutter-apk/app-release.apk` (53.1 MB).
- Real-device checks, AdMob display/reward timing, and visual browser inspection were not completed in this workspace.
