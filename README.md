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
- **Pickup placement.** The spawner checks neighboring obstacles and available lane travel time.
- **Difficulty.** Forward speed is `min(8 + 0.1 × active seconds, 20)` meters per second. It reaches 20 m/s at 120 active seconds. At top speed the obstacle preview extends from 145 to 197 meters, with full opacity to 130 meters.
- **Persistence.** A single JSON player profile in `shared_preferences` stores permanent coins, the ten highest positive scores, unlocked and selected characters, and audio preferences. The first leaderboard entry gives the best score. Game over, restart, and return to menu settle the run once, saving earned coins and the record together. In-progress runs live in memory. An unreadable profile can be retried or archived on the device before creating a fresh profile with explicit confirmation.

## Obstacle Generation Algorithm

1. **Set the difficulty.** Each new row uses the previous row's predicted first-contact time on the active run clock. Progress is zero through 30 seconds, rises linearly to one at 210 seconds, and stays there. This lets obstacle difficulty keep increasing after forward speed reaches its cap.
2. **Choose the lanes.** Pick one of the three lanes uniformly to reserve as safe. Shuffle the other two lanes, then choose one or two of them with equal probability. Place one obstacle in each chosen lane. A one-obstacle row leaves a second lane open.
3. **Calculate clearance.** Convert the previous section's end plus the runner's 0.35 m half-length to the time when the runner's rear clears that end. In the opening, the section runs for 4 m. Once progress is positive, it ends at the farthest obstacle's rear edge. The first row starts with a clearance time of zero and the center lane as the previous safe lane.
4. **Schedule the next row.** During the opening, add 0.6 seconds of reaction time, 0.2 seconds per lane between the reserved safe lanes, and a random 0.15–0.75 seconds to the clearance time. Once progress is positive, compute each previously open lane's distance in lanes to its nearest new opening. Budget for the largest of those distances and the reserved-to-reserved distance. The earliest safe contact time is then the clearance time plus 0.6 seconds, 0.2 seconds per budgeted lane, and 0.15 seconds of extra gap. The cadence target is the previous contact time plus an interval that shrinks linearly from 1.70 to 1.14 seconds, with uniform jitter of ±0.08 seconds. Use the later of the earliest safe contact time and the cadence target.
5. **Place the obstacles.** Convert the scheduled time to distance using the accelerating, capped speed curve, then add 0.35 m to account for the runner's front. For each blocked lane, choose uniformly among a traffic cone (0.8 m long), a recycling bin (1.0 m), and a delivery crate (1.4 m). Once progress is positive, replace each choice independently with a 3.2 m campus barrier with probability `0.70 × progress`. In the opening, shift the row's shared front edge forward by a random offset up to 4 m minus the obstacle length for a single obstacle, or up to 2.6 m for two. Later rows place the shared front edge at the scheduled distance. Record the actual row contact time for the next iteration.

The reserved lanes form a traversable route from the starting center lane. Every transition on that route has time for reaction and the required lane changes after clearing the previous section. Once cadence scheduling begins, the same time budget also guarantees a reachable exit from every open lane in the previous row.

See the [obstacle generator](lib/game/systems/obstacle_section_generator.dart), [difficulty system](lib/game/systems/difficulty_system.dart), and [gameplay tuning](assets/config/gameplay.json).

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

## Asset credits

See the [visual asset and font credits](docs/visual-assets.md) and [audio inventory and attribution](assets/audio/README.md) for sources and licensing. See the [project specification](docs/spec.md) and [architecture](docs/architecture.md) for design and testing details.
