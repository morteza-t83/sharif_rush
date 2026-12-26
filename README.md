# Sharif Rush

Sharif Rush is an offline Android endless runner set on a stylized route inspired by Sharif University of Technology. The Persian right-to-left interface includes the main menu, run HUD, character shop, local leaderboard, and audio settings.

## Play

Tap **شروع** to start a fresh run with three lives. The runner moves forward automatically. Swipe left or right to steer toward the adjoining lane. Use the pause button or Android Back to pause. In the pause screen, resume, start a fresh run, or return to the menu. Android Back while paused asks for confirmation. Backgrounding pauses the run until you explicitly resume it.

| Item | Coins | Spawn weight |
| --- | ---: | ---: |
| Lecture notes | 5 | 40% |
| Book | 10 | 25% |
| Coffee | 15 | 15% |
| Mobile phone | 20 | 10% |
| Laptop | 30 | 7% |
| Special student ID card | 50 | 3% |

Score is `floor(distance in meters) + 2 × collected item coins`. Each run receives three distinct missions. The catalog awards 50 coins for five books, 100 for surviving 60 seconds, 75 for traveling 500 meters, 50 for collecting 100 item coins, and 25 for activating a power-up. Mission rewards increase the permanent balance at settlement. The shop starts with a free runner and chaser. Each additional cosmetic character costs 500 coins.

| Power-up | Effect |
| --- | --- |
| Shield | Absorbs one damaging obstacle hit. It lasts until consumed or the run ends, cannot stack, and grants 1.5 seconds of invulnerability when consumed. |
| Magnet | Pulls coin-bearing pickups from all three lanes ahead of the runner for eight active seconds. Its reach is current speed multiplied by 0.75 seconds. Another magnet refreshes the duration. |

A group spawns every 1.5–3 active seconds with 1–4 pickup slots. Each group has a 10% chance of using one slot for a power-up when the 10-second spawn cooldown permits. Shield and magnet are equally likely and can be active together. The main-menu audio dialog stores separate music and sound-effect preferences.

## Gameplay implementation

- **Movement.** A swipe adjusts the previous target by one lane and clamps it to the three-lane course. The runner moves continuously toward that target at one lane per 0.2 active seconds. On-screen positions and scale come from a shared perspective projection.
- **Collisions.** Flame sweeps rectangular hitboxes in logical track coordinates across the frame. Contacts are processed in time order, with pickups first at an exact tie. A damaging hit costs one life and triggers 1.5 active seconds of blinking invulnerability. A resolved obstacle cannot damage again. A fatal hit stops simulation and scoring at impact.
- **Fair spawning.** Each obstacle section reserves a safe lane. During the opening, spacing accounts for section clearance, 0.6 seconds of reaction time, lane travel, and 0.15–0.75 seconds of random extra time. Later, the cadence checks the longest obstacle's actual rear edge and preserves the reaction time, lane travel, and 0.15-second minimum extra gap. Each previously open lane has a reachable exit in the next cadence row. Pickup placement checks neighboring obstacles and available travel time.
- **Difficulty.** Forward speed is `min(8 + 0.1 × active seconds, 20)` meters per second. It reaches 20 m/s at 120 active seconds. Obstacle cadence continues progressing through 210 active seconds, with safe spacing able to delay any row. Longer campus barriers occupy more track at higher difficulty. At top speed the obstacle preview extends from 145 to 197 meters, with full opacity to 130 meters.
- **Persistence.** A single JSON player profile in `shared_preferences` stores permanent coins, the ten highest positive scores, unlocked and selected characters, and audio preferences. The first leaderboard entry gives the best score. Game over, restart, and return to menu settle the run once, saving earned coins and the record together. In-progress runs live in memory. An unreadable profile can be retried or archived on the device before creating a fresh profile with explicit confirmation.

## Project structure

| Path | Responsibility |
| --- | --- |
| `lib/app/` | Startup, navigation, theme, lifecycle, and run screen |
| `lib/game/` | Flame coordinator, gameplay systems, track projection, and scene components, plus Flutter gameplay overlays |
| `lib/features/` | Main menu, shop, and leaderboard |
| `lib/models/`, `lib/state/`, `lib/services/` | Typed models, profile updates, storage, asset configuration, and audio |
| `assets/config/` | Bundled gameplay, collectible, mission, and character definitions |
| `test/` | Coordinator, profile, Flutter widget, and audio tests |

## Build and validate

Use Flutter **3.47.7** with Dart **3.13.5**, JDK **17**, and an Android SDK configured for Flutter development. The build targets Android SDK 36. Install Android SDK Platform 36 and the build tools and NDK requested by Gradle. The APK supports Android 7.0 (API 24) and later. The build needs package downloads on a fresh machine. The installed game runs offline.

```sh
flutter doctor
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --release --no-pub
```

Install `build/app/outputs/flutter-apk/app-release.apk` on an Android device. The course build uses the Android debug signing key with release compilation. APKs signed with a different key require a separate installation. The existing GitHub release workflow publishes the APK after releases on `master`.

## Submission package

Use the source ZIP and `app-release.apk` from the same commit. The **Submission build** workflow attaches both as a workflow artifact for pull requests and manual runs. To package locally, work from a clean checkout, run `flutter clean` before building, and create the source archive with `git archive --format=zip --prefix=sharif-rush/ -o sharif-rush-source.zip HEAD`. The archive contains the lockfile and bundled assets and excludes generated build output.

Include the GitHub repository link and the demo link with the Quera submission. The demo must be an MP4 of at most 60 seconds covering the menu, lane changes, a pickup, damage, pause and resume, and game over. See the [original assignment](docs/assignment.md) for the complete submission rules.

## Asset credits

See the [visual asset and font credits](docs/visual-assets.md) and [audio inventory and attribution](assets/audio/README.md) for sources and licensing. See the [project specification](docs/spec.md) and [architecture](docs/architecture.md) for design and testing details.
