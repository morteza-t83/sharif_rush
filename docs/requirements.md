# Project Requirements

## Approved project scope

The project will implement all mandatory requirements in the assignment. A selected set of bonus features will be included based on their value and development cost.

### Mandatory requirements

- Portrait, offline Android gameplay built with Flutter and Flame.
- Three-lane endless running in an environment inspired by Sharif University of Technology.
- Automatic forward movement and animated left/right swipe controls.
- At least one runner and one chaser.
- Fair obstacle and collectible spawning, reliable collision detection, and bounded difficulty progression.
- Three initial lives, temporary invulnerability after damage, and game over when lives reach zero.
- Collectibles with defined values, per-run score, and separate permanent coin balance.
- Main menu, gameplay HUD, pause and resume, game over, restart, and return to menu.
- Local persistence of high score and permanent coins.
- Automatic pause when the app goes into the background, with explicit manual resume on return.
- Responsive layouts, coherent visual design, and clear gameplay feedback.
- Submission deliverables and asset attribution as specified in the assignment.

## User interface language

- The game's user interface is Persian, using right-to-left layouts and appropriate Persian text rendering.
- Project design documentation is written in English.

## Audio settings

- Provide independent on/off controls for background music and sound effects.
- Persist both preferences in the local player profile.
- Play one continuous background music loop across app screens while the app is in the foreground and music is enabled. Suspend it when the app is inactive or backgrounded and resume from the same position when allowed.
- Pause gameplay sound effects with the run. Resume them only on manual gameplay resume, and stop earlier effects when the run ends. Play cues for contacts credited in the terminal frame as game-over feedback.
- Provide immediate pickup feedback with overlapping effects within a bounded number of playback voices.
- Separate volume sliders are outside the initial scope.

## Screens and interface content

| Screen or overlay | Content |
| --- | --- |
| Main menu | Start, best score, permanent balance, shop, leaderboard, and audio settings access. |
| Gameplay HUD | Current score, heart icons for remaining lives, run item coins, mission progress, and pause control. Active power-ups appear on the runner. |
| Pause | Resume, restart, and return to main menu. |
| Game over | Final score, best score, collected coins, mission rewards, restart, and return to main menu. |
| Shop | Purchase and selection controls for runners and chasers. |
| Leaderboard | The ten highest-scoring settled runs. |
| Audio settings | A simple dialog accessible from the main menu with independent music and sound-effect toggles. |

## Approved gameplay presentation

- Use a coherent stylized 2D cartoon art style for characters, obstacles, and environments, inspired by Sharif University of Technology.
- Use a pseudo-3D perspective with 2D graphics in Flame for the three-lane course, provided the implementation complexity remains manageable for the university team.
- Gameplay uses logical track coordinates independent of screen coordinates. Track objects have a logical lane and longitudinal depth relative to the runner.
- All track components use a shared `TrackProjection` to map logical coordinates to responsive screen positions and visual scale, including lane convergence toward the horizon.
- Visual projection parameters may be tuned after viewing and testing gameplay.

## Approved gameplay rules

### Lane movement

- The runner moves smoothly toward a target lane.
- Each horizontal swipe updates the target to an adjacent lane relative to the previous target, clamped to the three valid lanes.
- A swipe received during a transition immediately updates the target without snapping the runner's position or queuing a separate transition.
- Collision detection uses the runner's instantaneous logical lateral position during movement.
- Lateral movement uses a constant speed, initially covering one adjacent lane in 0.2 seconds, independently of forward speed.
- The lane transition duration may be tuned after gameplay testing.

### Scoring

- The run score combines distance traveled and the coin value of collected items.
- `Score = floor(Distance) + 2 * CollectedCoins`, where distance is measured in logical meters.
- The score starts at zero for each run. Its calculation is independent of the player's permanent coin balance.

### Collectible items

| Item | Coin value |
| --- | ---: |
| Lecture Notes | 5 |
| Book | 10 |
| Coffee | 15 |
| Mobile Phone | 20 |
| Laptop | 30 |
| Special Student ID Card | 50 |

- Each collectible type has a fixed coin value.
- Higher-value collectible types have lower spawn probabilities than lower-value types, as specified under collectible spawning.

### Run settlement

- Collected coins accumulate in the current run until settlement.
- Settle a run on game over, restart, or return to the main menu.
- Each run contributes its collected coins to the permanent balance exactly once, including when a player restarts or returns to the menu after game over.
- At the same settlement, update the best score and local leaderboard using the run's final score. Game over, restart, and return to the main menu are all eligible settlement reasons.
- A settled run must never be recorded a second time in the leaderboard.
- An unexpected app termination before settlement may lose the unsettled coins.

### Local leaderboard

- Keep the ten highest-scoring settled runs, sorted by descending score.
- For equal scores, the earlier recorded run ranks first.
- Exclude runs with zero score from the leaderboard.
- Each entry records the final score, distance traveled, collected coins, and recording date.

### Health and damage

- Start each run with three lives.
- A damaging collision removes one life and grants 1.5 seconds of invulnerability in active gameplay time.
- Ignore obstacle damage during invulnerability while allowing normal collectible collection.
- Show a blinking runner during invulnerability.
- Each obstacle instance can cause damage at most once. It may remain visible until it leaves the screen.
- End the run immediately when the runner has zero lives.

### Collision detection

- Use rectangular hitboxes in logical track coordinates, with dimensions appropriate to each object type.
- Detect overlap in both lateral and longitudinal dimensions, independently of screen projection.
- Evaluate movement over the interval between consecutive frames, accounting for runner and track-object movement, to prevent missed collisions at high speeds.
- Process collisions chronologically. At an exact tie between an obstacle collision and item collection, process item collection first, including shield and magnet pickups.
- At the final damaging collision, freeze the run result at the collision time, including elapsed time, distance, collected coins, and mission progress. Count only events before that time or those with priority at the exact same time.
- Settle the finalized result and transition to game over immediately.

### Shield power-up

- Collecting a shield activates one shield charge that lasts until used or the run ends.
- Collecting another shield while one is active does not stack additional charges.
- During invulnerability, obstacle collisions neither remove lives nor consume the shield.
- Otherwise, an obstacle collision that would cause damage consumes the active shield and prevents life loss.
- Consuming the shield grants 1.5 seconds of invulnerability.

### Magnet power-up

- Collecting a magnet activates it for eight seconds of active gameplay time.
- While active, it attracts nearby coin-bearing collectibles from all three lanes over a forward longitudinal range equal to current speed multiplied by 0.75 seconds (initially 6 to 15 logical meters across the configured speed range).
- The 0.75-second attraction lookahead may be tuned after gameplay testing.
- Animate attracted collectibles toward the runner and award their normal coin value once.
- Collecting another magnet resets the remaining duration to eight seconds.
- The shield and magnet may be active simultaneously.
- Pause freezes the magnet timer.
- The magnet does not attract other power-ups.

### Chaser

- The chaser serves a visual role and becomes closer to the runner as lives decrease.
- At zero lives, show a capture animation as part of the end-of-run feedback.
- At zero lives, stop the Flame game loop and present the capture animation using Flutter UI.

### Game states

| State | Behavior |
| --- | --- |
| `MainMenu` | Display the main menu. |
| `Playing` | Run gameplay and gameplay timers. |
| `Paused` | Freeze gameplay, gameplay animations, and gameplay timers. |
| `GameOver` | End and settle the run, freeze the Flame game loop, and present results and capture feedback using Flutter. |

Restart creates a fresh run, and the pause or game-over UI offers return to the main menu.

### Lifecycle and Android back navigation

- Backgrounding the app during gameplay transitions to `Paused`.
- Returning to the foreground leaves the game paused; only an explicit Resume action continues gameplay.
- Android Back during `Playing` transitions to `Paused`.
- Android Back during `Paused` displays an exit confirmation; confirming settles the run and returns to the main menu.
- Android Back during `GameOver` returns to the main menu without settling the run again.
- Android Back during `MainMenu` allows normal application exit.

### Difficulty progression

- Increase forward speed linearly using elapsed active gameplay time, limited by a maximum speed.
- Initial formula: `Speed(t) = min(8 + 0.1 * t, 20)` in logical meters per second, where `t` is elapsed active gameplay seconds.
- Initial speed is 8 m/s, acceleration is 0.1 m/s², and maximum speed is 20 m/s, reached after 120 seconds.
- Ramp obstacle row cadence and the probability of longer barriers from 30 to 210 active seconds, independently of the speed cap. Late rows should arrive more often and occupy lanes for more active time than the opening rows.
- Extend the obstacle preview as speed rises. Keep that extension separate from the logical collision horizon and the pickup clock.
- These parameters may be tuned after gameplay testing.

### Fair obstacle spawning

- Generate track sections incrementally, choosing a random safe lane before placing obstacles in each section.
- Keep that lane clear throughout the section. Randomize obstacle count, type, and occupied lanes. Align obstacles in each section at the front of a single row. Randomize row placement within opening sections and jitter the target cadence during progression.
- The minimum usable gap accounts for rear clearance of the longest obstacle, forward speed, a 0.6-second reaction allowance, the required lane travel, and a minimum extra gap. In the cadence phase, keep the reserved path and provide a reachable exit from each previously open lane.
- Preserve a traversable route as forward speed increases. Construct each section to satisfy these constraints without backtracking or retrying invalid layouts.
- Coin-bearing collectibles and power-ups must not overlap obstacles.
- More difficult valid section configurations may become more frequent as the run progresses.
- Timing and probability parameters may be tuned after gameplay testing.

### Collectible spawning

- Randomize the number, type, lane, and longitudinal spacing of coin-bearing collectibles.
- Collectibles may appear individually or in short random trails, without overlapping obstacles.
- Generate collectible groups at random active-gameplay intervals between 1.5 and 3 seconds initially, with a random count between one and four items per group.
- A group may contain individual items, a short trail, or scattered items across valid lanes. Retain the same lane when consecutive pickup rows are too close for a lane change. Mark compact same-lane trails and pickups alongside an obstacle row with track markings.
- Compute movement time from when the runner's rear clears one row to when its front enters the next. Distinct lane choices must leave enough active gameplay time for the required lateral travel. A pickup near an obstacle row uses the reserved safe lane when travel and the approach reaction allowance would otherwise be insufficient. Move a pickup forward to the next valid time when none of the lanes fits.
- Initial type probabilities are Lecture Notes 40%, Book 25%, Coffee 15%, Mobile Phone 10%, Laptop 7%, and Special Student ID Card 3%.
- Group timing, item count, and type probabilities may be tuned after gameplay testing.

### Power-up spawning

- Each collectible group is an opportunity to spawn a power-up with an initial probability of 10%. A power-up occupies one of the group's 1–4 pickup slots.
- Choose shield or magnet with equal probability when spawning a power-up.
- Enforce an initial minimum of ten active gameplay seconds between power-up spawns.
- Spawn probability and minimum interval may be tuned after gameplay testing.

### Run missions

- At the beginning of each run, randomly select three distinct missions from a predefined set.
- Mission progress is scoped to the current run and resets on restart.
- Each selected mission can be completed only once per run.
- Award each completed mission's coin reward once, as part of the run settlement.
- Mission rewards increase only the permanent coin balance. They do not contribute to score, collected item coins, or leaderboard ranking.

| Initial mission objective | Coin reward |
| --- | ---: |
| Collect 5 books | 50 |
| Survive 60 seconds | 100 |
| Travel 500 logical meters | 75 |
| Collect 100 item coins | 50 |
| Activate a power-up | 25 |

Mission rewards may be tuned after gameplay testing.

### Character shop

- Provide at least one free runner and one free chaser.
- Additional characters are permanently unlocked through coin purchases.
- Allow independent selection of unlocked runners and chasers outside active runs.
- Character choices affect appearance and animation only; gameplay mechanics remain identical.
- Require sufficient permanent coin balance for a purchase, deduct the price once, and prevent repeat purchases of permanently unlocked characters.
- Persist unlocked characters and selected runner and chaser across app launches.
- The catalog has three runners (regular student, graduating student, and robotic student) and two chasers (security guard and professor). The regular student and security guard are free.
- Each purchasable character initially costs 500 coins. Prices are configured in `characters.json` and may be tuned after gameplay testing.

## Approved persistence scope

- Maintain one local player profile per app installation.
- Persist the permanent coin balance, local leaderboard, unlocked characters, selected runner and chaser, and separate music and sound-effect preferences. Derive the best score from the first leaderboard entry, or zero when the leaderboard is empty.
- Run state, including health, position, score, elapsed time, power-ups, and mission progress, is temporary and is not restored after closing and reopening the app.
- Store the entire player profile as one JSON document using `shared_preferences`.
- Persist the updated profile as a single logical change for purchases and run settlement.
- Confirm a purchase only after persistence succeeds. On failure, retain the previous confirmed balance and character ownership and allow retry.
- On settlement save failure, retain the pending result in memory and allow retry while the app remains open.
- Serialize conflicting profile updates and prevent duplicate reward credits or character purchases during retries.

### Bonus features

Each bonus feature will be evaluated against development effort, dependencies, gameplay value, and presentation value.

#### Approved bonus features

- Parallax scrolling.
- Visual effects and audio feedback, including background music and sound effects.
- Visual reactions from the chaser.
- Local leaderboard.
- Character shop, purchases, and character selection.
- Shield and magnet power-ups.
- Simple missions scoped to the current run, with the objectives, completion rules, and rewards specified above.

#### Optional features

- Multiple environments.
- Jumping and sliding.

Optional features may be considered if sufficient development time remains. Their implementation is outside the committed scope until explicitly approved.
