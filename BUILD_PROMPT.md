# Block Dash — copy-ready game build prompt

Build a polished, original Flutter mobile puzzle game called **Block Dash**. It is inspired by the general block-placement puzzle genre. Do not use the Block Blast name, artwork, sounds, or other proprietary assets. Create original UI and synthesized or properly licensed audio.

## Build and architecture

- Use stable Flutter and Dart. Lock the app to portrait on Android and iOS.
- Keep game rules in testable Dart classes that do not import Flutter. Inject `Random` so tests can use a fixed seed. Keep the UI, controller, audio, effects, persistence, and ads in separate modules.
- Use a `ChangeNotifier` game controller. Persist best score, coins, hammers, games played, and settings locally.
- Use Flutter widgets and `CustomPainter` for the board and effects. Keep animations asynchronous and cap particles at 200 alive. Add a Reduce Effects setting that halves particles and disables shake.
- Resolve each plugin's current Flutter, Android, and iOS requirements before choosing platform minimums. If the network or package registry is unavailable, keep the game playable, report ads as unverified, and never grant ad rewards without the SDK's earned-reward callback.
- Keep every ad unit ID in one config file. Use Google's current test IDs during development. Document the production IDs, consent, child-directed-treatment, store privacy, signing, and package-ID steps before release.

## Rules

- Board: 8×8. Tray: 3 pieces. No rotations. Each piece gets one of 7 bright colors when dealt and keeps that color.
- Implement the 29 fixed orientations: one dot; horizontal and vertical lines of 2, 3, 4, and 5; 2×2 and 3×3 squares; 2×3 and 3×2 rectangles; four 3-cell Ls; four 5-cell Ls; four T shapes; two S shapes; and two Z shapes. Weight small and medium pieces more often; make 1×5 and 3×3 rare.
- Deal by weighted random selection. Reroll up to 20 times to include a piece that fits. If a fitting shape exists but all random batches miss it, guarantee one fitting piece in the final tray. If no library shape fits, deal normally and end the game.
- Drag pieces from the tray with a single active touch. Render the dragged piece in an overlay, enlarge it to board-cell scale, keep it above the fingertip, snap its top-left to the nearest board cell, and show a valid or red invalid ghost. A valid drop places the piece. Invalid drops shake and return it. A cancelled gesture or drop more than half a cell outside the board changes no game state.
- After each placement, clear every full row and column simultaneously. Count a row/column intersection once. Clearing a line scores: 1 line +10; 2 +30; 3 +60; 4 +100; 5 or more +150. Placement scores one point per piece cell. Consecutive clearing placements use combo multipliers ×1 through ×5; a placement without a clear resets combo to zero. Multiply clear points only.
- Award 5 coins per cleared line and 10 extra coins for each combo level above ×1. One hammer costs 100 coins. Start with 2 hammers. A hammer clears one occupied cell without score or line checks. Empty-cell taps do nothing and spend nothing. Let the player arm/cancel a hammer. When the player has zero, offer a rewarded ad for one hammer.
- End the run when none of the pieces left in the tray can fit. At game over, increment and persist games played. Offer one revive per run: after a completed rewarded ad, clear the fullest row and fullest column if either is more than half full; otherwise clear up to 8 random occupied cells. If the remaining tray cannot fit after the clear, deal a playable tray when any shape can fit.
- Save the best score. Suppress the New Best effect on the player's first run. On later runs, show it once when the score first passes the best score captured at run start.

## Effects and sound

- Each clear: flash cleared cells white for 150 ms, pop them from 1× to 1.3× to zero with a slight stagger, and emit 6–10 colored square particles per cell with gravity and a 600 ms fade. Show a rising, fading score popup and play a clear chime with medium haptic feedback.
- Combo ×2 or higher: add a springy center banner. Use blue at ×2, purple at ×3, and gold with a rainbow shimmer at ×4 or above. Shake the screen for about 300 ms: 4 px at ×2, 8 px at ×3, and 12 px at ×4 or above. Raise the combo chime pitch by level; use heavy haptics at ×3 or above.
- Clearing 2 or more lines at once: show DOUBLE!, TRIPLE!, QUAD!, or MEGA! above the board and an expanding shockwave. Add about 1 second of confetti at 4 or more lines.
- Placement: scale new cells in with a small bounce, soft thud, and light haptic. Invalid placement: brief horizontal shake and return-to-tray motion.
- New best: gold confetti, animated crown on the score bar, and NEW BEST! toast. Game over: dim and desaturate the board, slide up a glass-style panel, and count the score up.
- Include original place, invalid, clear, combo, hammer, revive, new-best, game-over, and tap sounds. Sound and haptics obey their settings. Mute sound during fullscreen ads.

## Screens and ads

- Home: original logo, Play, best score, coins, hammers, Settings, and reserved adaptive-banner space.
- Game: score/best/pause bar, board, 3-piece tray, hammer and buy-hammer actions, coins, and reserved adaptive-banner space below the tray.
- Pause: resume, restart, home, sound and vibration toggles; freeze game input and effects.
- Game over: final score count-up, best score, New Best if earned, Revive (once), Play Again, and Home.
- Settings: sound, vibration, Reduce Effects, confirmed best-score reset, and version/about.
- Banner ads appear on Home and Game without covering controls. Hide them on Game Over. Interstitials appear only after every second game over and only when at least 30 seconds have passed since the last one; delay 500 ms after the Game Over screen appears. Never interrupt active gameplay or block Play Again.
- Preload rewarded ads. Revive and free-hammer rewards are granted only from the SDK's earned-reward callback. Handle failures, unsupported platforms, app backgrounding, and ad disposal without breaking gameplay. Ads are off on unsupported platforms. Do not add in-app purchases.
- Keep the screen responsive on small phones and tablets. Check 360 dp width and 200% text scaling. Keep touch targets accessible and label important actions.

## Verification and handoff

- Add pure-logic tests for placement bounds/overlap, simultaneous clears and intersections, scoring, combo increment/reset/cap, seeded generator guarantee, dead-board detection, and revive/re-deal behavior.
- Run `flutter analyze`, `flutter test`, and a release build. Report only checks that actually passed. Put real-device checks in a manual checklist: test ads and reward timing, interstitial cadence, 60 fps combo effects, airplane mode, and banner clearance on real devices.
- Document game rules, decisions, audio sources/licenses, how to run, ad status, release TODOs, and known limitations in README.md and DECISIONS.md.

Build in this order: pure rules and tests; board and dragging; effects and sound; persistence and hammer/revive; ads; screen polish; walkthrough and release notes. Do not move on until each phase works.
