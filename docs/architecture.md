# Project Architecture

## Design status

The requirements, business rules, architecture, data model, technology stack, and target folder structure have been reviewed and explicitly approved by the project owner as the design baseline. Gameplay tuning and asset details may be refined during future implementation and testing. Implementation is deferred until the project owner explicitly requests it.

## Approved architectural approach

Use a modular component-based architecture suited to a university team and Flutter with Flame.

- Flutter handles application screens and user interface.
- Flame handles the game loop, game components, movement, and track rendering.
- Game components own their visual representations, logical positions, and object-specific behavior.
- Gameplay systems implement cross-component rules, including spawning, collisions, and mission progress.
- Typed models represent player profile, run state, and static game configuration.
- Local storage persists the player profile independently of the gameplay components.

Keep component and system responsibilities distinct. Favor direct collaboration and simple classes over unnecessary layering and abstractions.

## Game coordinator

`SharifRushGame` coordinates the Flame game loop, components, and gameplay systems. It owns the current `RunState` and manages `Playing`, `Paused`, and `GameOver` transitions. It invokes systems in a defined frame order and communicates relevant gameplay state to Flutter. Specialized gameplay algorithms and persistent storage belong to their respective collaborators.

## Gameplay systems

| System | Responsibility |
| --- | --- |
| `SpawnSystem` | Generate fair obstacle sections, randomized collectibles, and power-ups. |
| `CollisionSystem` | Detect logical hitbox overlap and swept collisions between frames. |
| `HealthSystem` | Handle lives, damage, and invulnerability. |
| `PowerUpSystem` | Manage shield and magnet activation, effects, and duration. |
| `MissionSystem` | Select run missions and track their progress and completion. |
| `DifficultySystem` | Calculate forward speed and difficulty parameters. |

Score is derived directly from `RunState`. Profile management handles run settlement and persistent updates rather than delegating these operations to gameplay systems.

The run screen observes the coordinator's run phase to display the HUD, pause options, or game-over results with a Flutter capture animation. The capture uses the selected appearances while the Flame scene remains frozen. App lifecycle interruptions pause the Flame loop through the coordinator. Returning to the foreground leaves the phase paused until Resume. The run route handles Android Back and exit confirmation, while the main-menu route uses normal platform Back behavior.

The app owns the background music player across routes and responds to the saved preference and app lifecycle. The run screen controls gameplay effects through the same audio service. Effects use preloaded, reusable playback voices with independent capacity for collection, damage, and power-ups. A cue starts on a free voice as it arrives, with no deferred playback when every voice for that cue is busy. Music and effects share an audio context that mixes playback without requesting Android audio focus per player.

The run screen requests settlement once per run at GameOver, before starting a replacement run, or when the run route returns to the main menu. The coordinator freezes the run and returns the same immutable result for repeated requests. Profile management queues these results in recording order and updates the confirmed balance and leaderboard only after a successful save. Failed results stay in memory and can be retried from GameOver or the main menu.

## Track projection

`TrackProjection`, located in `lib/game/track/`, maps logical lateral and longitudinal coordinates to screen position and visual scale. All track components share this projection for consistent lane geometry and perspective. The projection adapts to viewport size; gameplay movement, collision detection, and spawning remain independent of it. The coordinator plans obstacle sections and pickup groups ahead of the visible horizon. Obstacles, collectibles, and power-ups use the same distance fade. Gameplay promotes those same placements at the original obstacle horizon or pickup activation time. Collision detection and magnet attraction only consider promoted objects. Pickup art is decoded during offline configuration loading so a sprite is ready before the fade begins.

## Frame update order

1. Apply input and update the runner's target lane.
2. Calculate forward speed and advance active-gameplay timers.
3. Advance the runner and track objects.
4. Detect collisions over the frame interval.
5. Process collision events chronologically. At an exact tie between item collection and an obstacle collision, process item collection first, including shield collection.
6. Update mission progress.
7. Spawn new objects and remove objects that have passed beyond the track.
8. Publish relevant HUD changes.

When a collision removes the final life, finalize timers, distance, item collection, and mission progress at the collision time, stop further gameplay events, settle the run, and enter `GameOver`. The frame must not advance or award progress beyond the fatal collision.

Obstacle sections reserve a clear lane before placing hazards. The next section starts far enough ahead for the runner's rear to clear the previous section, then for reaction and lateral travel at the increasing forward speed, with room for the runner's front before the new section. The collision system converts longitudinal contact bounds to active run time using the same speed curve that advances the runner, then intersects them with lateral contact bounds. This also handles a lane change that ends partway through a frame.

Collectible groups are scheduled in active run time. The spawn system checks each slot against neighboring obstacle rows, their safe lanes, and the previous pickup. It uses the speed curve and expanded hitbox contact times to determine whether there is time to steer between rows. Compact same-lane placements expose a track-marking anchor for rendering. Pickups use the same swept hitbox calculation as obstacles. The coordinator credits and removes each pickup at contact, including during invulnerability, and stops applying contacts at the fatal impact.

## UI state management

- Use Flutter's built-in `ChangeNotifier` for profile, shop, and leaderboard state.
- Use `ValueNotifier` to expose gameplay display data from the game coordinator to Flutter HUD and overlays.
- Publish HUD updates when relevant displayed values change, avoiding unnecessary rebuilds.
- Keep `RunState` authoritative for gameplay and the profile model authoritative for persistent player data.
- Keep state management simple and avoid additional state-management dependencies.

## Approved technology stack

| Purpose | Technology |
| --- | --- |
| Language | Dart |
| Application UI | Flutter |
| Game engine | Flame |
| Local storage | `shared_preferences` |
| Music and sound effects | `flame_audio` |
| Bundled configuration | JSON |
| State management | Flutter `ChangeNotifier` and `ValueNotifier` |
| Testing | `flutter_test` |
| Version control and collaboration | Git and GitHub |

Select exact dependency versions at implementation time based on the installed Flutter SDK and verified compatibility.

## Approved project folder structure

The following is the target layout for implementation. It documents the planned directories; the current design phase does not create project scaffolding.

```text
sharif_rush/
├── lib/
│   ├── main.dart
│   ├── app/
│   ├── game/
│   │   ├── sharif_rush_game.dart
│   │   ├── components/
│   │   ├── systems/
│   │   ├── track/
│   │   └── overlays/
│   ├── features/
│   │   ├── menu/
│   │   ├── shop/
│   │   └── leaderboard/
│   ├── models/
│   ├── state/
│   └── services/
├── assets/
│   ├── config/
│   ├── images/
│   ├── audio/
│   └── fonts/
├── test/
├── docs/
├── android/
├── pubspec.yaml
└── README.md
```

| Path | Responsibility |
| --- | --- |
| `lib/` | Application and game source code. |
| `lib/main.dart` | Application entry point. |
| `lib/app/` | App initialization, navigation, and theme. |
| `lib/game/` | Flame gameplay coordinator and its supporting modules. |
| `lib/game/components/` | Runner, chaser, obstacles, collectibles, power-ups, and environment components. |
| `lib/game/systems/` | The six approved gameplay systems for spawning, collision, health, power-ups, missions, and difficulty. |
| `lib/game/track/` | Track geometry, logical coordinates, and pseudo-3D projection. |
| `lib/game/overlays/` | Flutter HUD, pause, and game-over interfaces. |
| `lib/features/` | Screens and UI features outside active gameplay. |
| `lib/features/menu/` | Main menu, play entry point, links to other screens, and the audio settings dialog. |
| `lib/features/shop/` | Character browsing, purchasing, and selection UI. |
| `lib/features/leaderboard/` | Local leaderboard presentation. |
| `lib/models/` | Typed data models for the player profile, run state, leaderboard entries, and game configuration. |
| `lib/state/` | Profile state management, settlement, purchase coordination, and state change notifications. |
| `lib/services/` | Local persistence, bundled configuration loading and validation, and audio integration. |
| `assets/` | Bundled resources required for offline execution. |
| `assets/config/` | JSON files for characters, collectibles, missions, and gameplay tuning. |
| `assets/images/` | Sprites, characters, obstacles, items, and backgrounds. |
| `assets/audio/` | Background music and sound effects. |
| `assets/fonts/` | Bundled game fonts. |
| `test/` | Tests for gameplay rules, data models, and UI behavior. |
| `docs/` | Original assignment and agreed design documentation. |
| `android/` | Flutter Android platform and build configuration. |
| `pubspec.yaml` | Dependencies, assets, and Flutter package configuration. |
| `README.md` | Project overview, build instructions, gameplay explanation, and required submission documentation. |

Create files and directories only as needed during the separately authorized implementation phase.
