# Data Model

## Persistent player profile

The single local player profile is stored as one JSON document using `shared_preferences`.

When the active profile cannot be decoded, startup offers a retry. Confirming recovery archives the unreadable value on the device before writing a fresh active profile. Archived values are retained for recovery and are never loaded as active profiles. A failed archive write leaves the active value in place.

### Confirmed fields

| Field | Meaning |
| --- | --- |
| `coinBalance` | Permanent coin balance. |
| `unlockedCharacterIds` | Identifiers of characters available for selection. |
| `selectedRunnerId` | Identifier of the selected runner. |
| `selectedChaserId` | Identifier of the selected chaser. |
| `leaderboard` | Up to ten highest-scoring settled runs. |
| `musicEnabled` | Whether background music is enabled. |
| `soundEffectsEnabled` | Whether sound effects are enabled. |

The best score is derived from the first leaderboard entry, or zero if the leaderboard is empty.

### Leaderboard entry

| Field | Meaning |
| --- | --- |
| `score` | Final run score. |
| `distance` | Total distance traveled. |
| `collectedCoins` | Coins collected from track items. |
| `recordedAt` | Date and time the result was recorded. |

Entries are ordered by descending score, preserving recording order among equal scores.

The graduating student keeps the previous campus runner ID (`runner-campus`). The professor keeps the previous campus chaser ID (`chaser-campus`). Existing unlocks and selections follow those replacements without a profile migration.

## Static game configuration

Bundle editable JSON configuration with the application:

| File | Responsibility |
| --- | --- |
| `assets/config/characters.json` | Character definitions, including stable IDs, roles, names, prices, shop portrait asset references, and a six-digit RGB shirt color used by the animated character art. |
| `assets/config/collectibles.json` | Collectible definitions, including type, coin value, spawn weight, and visual asset references. |
| `assets/config/missions.json` | Mission definitions and their objectives and rewards. |
| `assets/config/gameplay.json` | Gameplay tuning parameters for movement, damage, difficulty, spawning, and power-ups. |

Load the documents at app startup, validate values, unique identifiers, and asset references, and convert the results to typed Dart models. The app uses shared configuration data offline throughout gameplay.

`obstacleMinExtraGapSeconds` and `obstacleMaxExtraGapSeconds` bound the randomized opening gap beyond clearance, reaction, and lane travel. The initial bounds are 0.15 and 0.75 active seconds. The cadence phase still reserves the minimum.

`obstacleProgressionStartSeconds` and `obstacleProgressionEndSeconds` set the active-time ramp from 30 to 210 seconds. During that ramp, the nominal row interval `obstacleStartingCadenceSeconds` moves from 1.7 seconds to `obstacleLateCadenceSeconds` of 1.14 seconds, with up to `obstacleCadenceJitterSeconds` (0.08 seconds) of jitter in either direction. The safety calculation can extend any interval. `obstacleLateBarrierChance` is the maximum per-obstacle barrier probability (70%), and `obstacleBarrierLength` is its longitudinal hitbox and drawing length (3.2 meters).

`collectibleLeadSeconds` sets the preferred lead before the first item in a group, measured in active gameplay seconds. The first pickup remains ahead of the runner’s hitbox at group activation even with a very short lead. `collectibleMinSpacing` and `collectibleMaxSpacing` bound the preferred randomized gaps between items in a group in logical meters. A slot may be moved forward beyond this range to leave time for a feasible lane transition. Their initial values are 2 seconds and 0.8–2.2 meters.

## Temporary run state

`RunState` is the authoritative temporary state for one run and contains:

- `elapsedTime`, `distance`, and `collectedCoins`.
- `remainingLives` and `invulnerabilityRemaining`.
- `shieldActive` and `magnetRemaining`.
- `collectedBooks` and `powerUpActivations`, the counts used by those mission objectives.
- `missionProgress`, containing the selected missions and their progress and completion states.

Score is derived from distance and collected item coins. Forward speed is derived from elapsed active gameplay time and the configured difficulty formula. Logical positions of the runner and moving track objects belong to their respective game components.

The run state is reset for each new run and is not persisted across app launches.

The run result captures earned mission reward coins separately from collected coins and score. Settlement credits both coin totals to the permanent balance in the same profile save and records the score, distance, and collected item coins in the leaderboard.
