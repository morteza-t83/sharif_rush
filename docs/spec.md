# Sharif Rush — Project Specification

## Problem Statement

The university team needs to deliver an original mobile endless runner that satisfies the mandatory requirements of the Sharif Rush assignment and demonstrates practical Flutter and Flame development skills. Players need an enjoyable, responsive, fair game inspired by Sharif University of Technology, with persistent progression and an entirely offline experience. The team needs a shared implementation baseline that keeps the scope achievable and makes responsibilities and acceptance criteria clear.

## Solution

Build a portrait Android game with three lanes, stylized 2D pseudo-3D campus graphics, Persian UI, automatic running, swipe controls, randomized fair obstacles, collectible items, shield and magnet power-ups, and a visual chaser. Runs earn scores and coins, with three randomly assigned missions providing additional coin rewards. A local leaderboard and cosmetic character shop provide persistent progression. Pause, lifecycle handling, and reliable run settlement preserve consistent player state. Use a lightweight modular component-based architecture with Flutter and Flame, following the approved architecture and data model.

## User Stories

1. As a player, I want to play without internet access, so that connectivity does not interrupt my experience.
2. As a player, I want a portrait layout that fits my Android device, so that I can play comfortably on different screen sizes.
3. As a Persian-speaking player, I want a Persian interface with right-to-left layouts, so that controls and information are easy to understand.
4. As a player, I want recognizable campus-inspired scenery and characters, so that the game reflects Sharif University of Technology.
5. As a player, I want a coherent cartoon visual style and parallax scenery, so that forward movement feels immersive.
6. As a player, I want to see my best score and permanent coin balance on the main menu, so that I can track my progression.
7. As a new player, I want short control instructions, so that I can learn the swipe controls before starting.
8. As a player, I want to start a fresh run from the main menu, so that I can begin playing easily.
9. As a player, I want each run to start with three lives and zero score and collected coins, so that every attempt begins fairly.
10. As a player, I want my runner to advance automatically, so that I can focus on avoiding obstacles and collecting items.
11. As a player, I want three clearly identifiable lanes and left/right swipe controls, so that I can steer the runner precisely.
12. As a player, I want smooth animated lane changes, so that movement feels responsive and natural.
13. As a player, I want rapid swipes to update my destination while keeping me on the track, so that fast inputs remain reliable.
14. As a player, I want obstacles to reflect the campus setting, so that hazards fit the game environment.
15. As a player, I want varied obstacle placements, so that consecutive runs present different challenges.
16. As a player, I want every track section to contain a reachable safe lane, so that success depends on my choices and reaction time.
17. As a player, I want enough reaction and movement time between sections, so that changing lanes is possible even at high speed.
18. As a player, I want speed to rise gradually to a fixed maximum, so that difficulty increases predictably without becoming unbounded.
19. As a player, I want collisions to reflect my actual runner position during lane movement, so that avoidance feels fair.
20. As a player, I want obstacles to detect collisions even across large frame movements, so that hazards remain consistent at high speed.
21. As a player, I want a damaging collision to remove exactly one life, so that damage is understandable.
22. As a player, I want temporary invulnerability and a visible blinking effect after damage, so that consecutive unavoidable impacts do not immediately end my run.
23. As a player, I want each obstacle to damage me at most once, so that a prolonged overlap cannot remove multiple lives.
24. As a player, I want to collect items while invulnerable, so that I can continue pursuing rewards.
25. As a player, I want the chaser to move visually closer as I lose lives, so that the remaining danger is communicated.
26. As a player, I want a capture animation when I lose my final life, so that the run has clear ending feedback.
27. As a player, I want six collectible types with predictable coin values, so that I can recognize the value of each item.
28. As a player, I want higher-value collectibles to appear less frequently, so that rare items feel rewarding.
29. As a player, I want randomized collectible groups and placements, so that collecting items remains interesting.
30. As a player, I want collectibles and power-ups to avoid obstacle overlaps, so that pickups are accessible.
31. As a player, I want every collected item to disappear or animate toward the runner and award its value once, so that collection feedback and rewards agree.
32. As a player, I want my score to reflect distance and collected item value, so that survival and collection both contribute to performance.
33. As a player, I want the HUD to show score, heart icons for remaining lives, run coins, mission progress, and pause controls, so that I can make informed decisions during gameplay. I can see active power-ups on the runner.
34. As a player, I want shield and magnet power-ups to spawn unpredictably with controlled frequency, so that they add variety without trivializing the game.
35. As a player, I want a shield pickup to prevent one damaging collision, so that I can survive an additional mistake.
36. As a player, I want shield activation and consumption to have clear feedback, so that I know whether I am protected.
37. As a player, I want invulnerability to prevent shield consumption, so that existing protection is preserved.
38. As a player, I want a magnet pickup to attract nearby coin-bearing items across all three lanes for a limited time, so that I can collect more rewards.
39. As a player, I want repeated magnet pickups to refresh their duration, so that another pickup remains useful.
40. As a player, I want shield and magnet effects to coexist, so that collecting one does not cancel the other.
41. As a player, I want simultaneous item and obstacle contacts to collect the item first, so that a shield obtained at impact can protect me.
42. As a player, I want three distinct randomly selected missions in each run, so that I have additional short-term goals.
43. As a player, I want visible mission progress and one reward per completed mission, so that I can understand what I have earned.
44. As a player, I want mission rewards to increase my permanent coin balance, so that completing missions helps unlock characters.
45. As a competitive player, I want mission rewards excluded from score and leaderboard ranking, so that random mission selection does not distort records.
46. As a player, I want to pause the run, so that movement, gameplay timers, animation, and gameplay effects freeze while I take a break.
47. As a player, I want to resume manually, so that I can continue from the same paused position and state.
48. As a player, I want gameplay to pause when the app enters the background, so that calls and interruptions do not cause unexpected damage.
49. As a player, I want to remain paused after returning to the app, so that I decide when to resume.
50. As an Android player, I want Back during gameplay to pause and Back during pause to request exit confirmation, so that I cannot accidentally abandon a run.
51. As a player, I want to restart from pause or game over, so that I can begin a fresh run immediately.
52. As a player, I want to return to the main menu from pause or game over, so that I can review records or visit the shop.
53. As a player, I want the run to end at the exact final damaging collision, so that additional distance, mission progress, and collectibles cannot be awarded after death.
54. As a player, I want the game-over screen to show my final score, best score, collected coins, mission rewards, and restart and menu options, so that I can review my performance and choose what to do next.
55. As a player, I want run settlement on game over, restart, or return to menu, so that leaving a run voluntarily preserves earned rewards.
56. As a player, I want each run settled exactly once, so that restarting from game over cannot duplicate my coins or leaderboard entry.
57. As a player, I want the local leaderboard to show my ten highest-scoring settled runs, so that I can compare my best performances.
58. As a player, I want equal scores ordered by recording order and zero scores excluded, so that the leaderboard remains consistent and useful.
59. As a player, I want my best score derived from the highest leaderboard entry, so that the menu and leaderboard always agree.
60. As a player, I want leaderboard entries to show score, distance, collected coins, and recording date, so that I can compare runs meaningfully.
61. As a player, I want a free runner and chaser unlocked initially, so that I can play without collecting coins first.
62. As a player, I want two additional purchasable runners and one additional purchasable chaser, so that I can personalize my game.
63. As a player, I want the shop to identify unlocked and locked characters and show their prices, so that I know what I can purchase or select.
64. As a player, I want purchases to require sufficient permanent coins, deduct the price once, and permanently unlock the character, so that purchases are predictable.
65. As a player, I want repeated purchases of unlocked characters prevented, so that I cannot lose coins accidentally.
66. As a player, I want to select an unlocked runner and chaser independently outside a run, so that I can combine preferred appearances.
67. As a competitive player, I want characters to differ cosmetically only, so that purchased appearances do not change gameplay advantages.
68. As a player, I want my balance, records, character ownership, and selections to persist across launches, so that I retain progression.
69. As a player, I want a failed purchase save to leave my confirmed balance and ownership intact, so that I can safely try again.
70. As a player, I want a failed settlement save to retain the pending result while the app remains open, so that I can retry without duplicating rewards.
71. As a player, I want to toggle music and sound effects independently from the main menu, so that I can personalize audio feedback.
72. As a player, I want my audio preferences saved between launches, so that I do not have to set them repeatedly.
73. As a team member, I want tunable gameplay, item, character, and mission definitions in bundled configuration, so that balancing and extending the catalog require minimal changes to game logic.
74. As a team member, I want gameplay logic separated from screen projection, UI, and persistent storage, so that the game is understandable and maintainable.
75. As a team member, I want automated behavioral tests at the approved public seams, so that changes can be verified without depending on private implementation details.
76. As a course evaluator, I want an installable release APK, reproducible Flutter source and dependency lockfile, project documentation, a short demonstration video, and documented asset sources and licenses, so that I can install and evaluate the submission.

## Implementation Decisions

- Use Dart, Flutter, Flame, `shared_preferences`, `flame_audio`, and `flutter_test`. Use Git and GitHub for collaboration. Select compatible dependency versions at implementation time.
- Preserve the approved modular component-based architecture and target directory responsibilities documented in the architecture baseline. Flutter owns screens, navigation, overlays, Persian RTL UI, and the capture animation. Flame owns the world, loop, movement, and rendering.
- The game coordinator owns `RunState`, coordinates components and six systems, controls run state transitions, and publishes changed HUD values through `ValueNotifier`. Use `ChangeNotifier` for profile, shop, and leaderboard state. Use direct collaboration between modules and keep abstractions proportionate to a university project.
- Components own logical position, appearance, and object-specific behavior. `TrackProjection` maps lane and depth to responsive pseudo-3D position and visual scale. Gameplay coordinates and collision logic are independent of screen dimensions.
- The six gameplay systems are spawning, collision, health, power-ups, missions, and difficulty. Score is derived directly from `RunState`. Profile management owns settlement, purchasing, and persistence.
- Define four states: `MainMenu`, `Playing`, `Paused`, and `GameOver`. Freeze the Flame game loop on pause and game over. Use the Flutter capture animation for game-over feedback. Backgrounding during play pauses automatically, and resuming requires explicit input. Android Back pauses gameplay, asks for exit confirmation when paused, returns to menu from game over, and allows normal exit from the main menu.
- A swipe changes the target by one lane relative to the previous target, clamped to three lanes. Runner position moves continuously at a constant lateral speed, initially 0.2 seconds per lane. Repeated swipes immediately update the target, preserving continuous movement.
- Use active gameplay seconds for difficulty and effect durations. Initial forward speed is the minimum of 8 + 0.1 × elapsed seconds and 20 logical meters/second, reaching the cap after 120 seconds.
- Construct obstacle track sections by first randomly selecting a safe lane, then placing a random count and type of obstacles in the other lanes. Keep the opening layout and transition to a time-based cadence from 30 to 210 active seconds, with longer drawn barriers becoming more likely. Schedule each row at the later of its cadence target and the safe contact time computed from actual obstacle clearance, the speed curve, a 0.6-second reaction allowance, required lane travel, and minimum extra spacing. Preserve the reserved route and provide a reachable exit from each previously open lane in the cadence phase. Extend obstacle drawing depth with speed while keeping projection geometry and logical collisions independent of it.
- Generate collectible groups every 1.5–3 active gameplay seconds, with a randomized count of 1–4 pickup slots and valid randomized lanes and spacing. Permit individual items, short trails, and scattered placement. Items and power-ups must avoid obstacle overlap. A group can use one slot for a power-up.
- Initial collectible values and weights are respectively Lecture Notes 5/40%, Book 10/25%, Coffee 15/15%, Mobile Phone 20/10%, Laptop 30/7%, and Special Student ID Card 50/3%. Keep all values and frequencies configurable.
- Use rectangular logical hitboxes and swept collision detection across consecutive frames for both runner and track objects. Evaluate events chronologically; an exact tie between item collection and an obstacle collision favors item collection. Award each item once. A damaging obstacle consumes one life and may cause damage at most once.
- Three initial lives and 1.5 seconds of active-time invulnerability after damage or shield consumption are required. Visual blinking communicates invulnerability. Ignore obstacle damage and shield consumption while invulnerable; allow collectible collection.
- A shield supplies one charge until consumed or the run ends; duplicate shields do not stack. Consume it before removing a life when damage would otherwise occur, and grant 1.5 seconds of invulnerability.
- A magnet lasts eight seconds, attracts coin-bearing collectibles from all lanes ahead of the runner within current speed × 0.75 seconds, and animates them toward the runner. Refresh eight seconds on recollection. Shield and magnet can coexist. Each collectible group has an initial 10% power-up opportunity, with equal shield/magnet probability and at least ten active-gameplay seconds between power-up spawns.
- Per frame, apply input; advance speed, time, and movement; detect and process collisions chronologically; update mission progress; spawn and remove objects; and publish HUD changes. At a fatal collision, freeze all results at its exact time, include prior and same-time prioritized collection and mission progress, and stop later events before settlement.
- Calculate score as floor of distance in logical meters plus twice the collected item coins. Mission rewards and permanent coins do not contribute to score. Three different missions per run are selected randomly from the predefined catalog and progress resets for each run. Each mission rewards once at settlement. Initial objectives and coin rewards are five books (50), 60 seconds survival (100), 500 logical meters (75), 100 item coins (50), and activating one power-up (25).
- Settle once on game over, restart, or return to main menu. Credit collected and mission coins and record eligible leaderboard results in one profile update. Keep ten nonzero scores ordered by descending score and recording order on ties; store score, distance, item coins, and recording date. Derive best score from the first entry or zero. Run abandonment through unexpected app termination before settlement can lose uncredited progress.
- The shop has five characters. The regular student and security guard are free. The graduating student, robotic student, and professor are purchasable. Initial prices of purchasable characters are 500 coins each. Roles can be selected independently outside gameplay. Validate ownership and balance; permanently unlock on successful purchase and prohibit duplicate purchases. Appearances and animations are cosmetic.
- A local player profile stores permanent coin balance, unlocked character IDs, selected runner/chaser IDs, leaderboard, and separate music and sound-effect preferences as one JSON document. Use typed models. Run state is transient; run score and speed are derived, and logical positions belong to individual components. Do not restore an interrupted run after an app relaunch.
- Persist the updated profile as a single logical change. Confirm purchase only on successful save, retain the previous confirmed state on failure, and keep an unsaved settlement pending in memory for retry. Serialize conflicting profile updates and ensure retrying cannot duplicate credits, records, or purchases. Allow retrying startup after a storage error. Archive an unreadable profile before replacing it, and require player confirmation for replacement.
- Load bundled JSON definitions for characters, collectibles, missions, and gameplay parameters at startup. Validate values, stable and unique identifiers, and asset references before converting to typed Dart models. Keep initial gameplay, probability, reward, price, visual, and timing parameters adjustable after testing.
- Use a coherent stylized 2D campus art style, parallax backgrounds, readable RTL UI, music and sound effects, and meaningful collection, damage, power-up, and chaser feedback. Keep one background music loop across app screens while the app is foregrounded and music is enabled. Pause gameplay sound effects alongside gameplay and allow pickup cues to overlap. At game over, stop earlier effects and play the final frame's credited contact cues as transition feedback. Persist separate on/off preferences through a simple main-menu dialog.
- Deliver an offline, release-buildable Android application with the assignment's acceptance criteria, release APK, source and dependencies, project README or PDF, maximum 60-second MP4 demonstration, and source/license attribution for external assets. Follow the assignment rules for submission via Quera and real-person likeness consent.

## Testing Decisions

Test observable behavior through public entry points. Tests should verify outputs and state transitions for real user actions or controlled time and events. Keep tests independent of internal collaboration details, private fields, and screen pixel positions where gameplay is concerned. Prefer deterministic time and randomness in tests so that edge cases can be reproduced.

The project owner approved these three primary test seams:

1. **Gameplay coordinator.** Drive the game with controlled frame time, swipe inputs, configuration, and randomized generation inputs. Verify lane boundaries and rapid reversals, continuous collision behavior including large frame intervals and exact ties, lives and invulnerability, shield and magnet, score and speed, safe generated routes at changing speeds, randomized spawn constraints and mission selection, mission progress and the precise fatal-collision cutoff, restart, and pause/resume state preservation. Check visible or reported state from the coordinator and HUD rather than private system methods. Use controlled configurations to cover each collectible value, power-up, and mission objective.
2. **Profile management.** Exercise public purchase, select, settlement, retry, and restore operations against controllable persistence. Verify insufficient funds, permanent unlocks, duplicate purchases, independent runner/chaser selection, accurate balances, mission credits separate from score, exactly-once settlement and retries, leaderboard size/order/ties/zero score rejection, derived best score, audio preference persistence, and consistent state after save failure and reopening. Test serialized conflicting updates and absence of duplicate rewards.
3. **Flutter UI.** Test observable navigation and screen contents with `flutter_test`: main menu, control hint, shop, leaderboard, HUD, pause, game over, restart, exit confirmation, audio settings, and RTL affordances. Exercise lifecycle transitions and Android Back behavior; use Android device or emulator checks for actual responsiveness, portrait lock, offline execution, graphics, audio, capture animation, and APK installation.

The assignment's acceptance scenarios are the behavioral baseline for these tests. Exercise Flutter and Flame at the highest practical seam. Use narrower test isolation where the public entry points cannot reliably reproduce a necessary edge case.

## Out of Scope

- Jumping, sliding, and additional campus environments are optional future enhancements requiring separate approval.
- Online accounts, networking, cloud saves, backend databases, and online leaderboards.
- Multiple local player profiles, cross-run or daily missions, gameplay advantages from purchased characters, and additional volume controls.
- Persisting transient run progress across app termination.
- Actual implementation, scaffolding, or decomposition into implementation tickets as part of this specification task. The project owner will explicitly authorize implementation separately.

## Further Notes

- The approved requirements, architecture, data model, and domain glossary are the source design baseline. The original assignment remains unchanged and governs deliverables and assessment.
- The exact asset designs, collision dimensions, projection parameters, tuning values, and compatible dependency versions can be finalized during authorized implementation and gameplay testing.
- All game content and configuration must be available offline. Document third-party asset licenses and sources and obtain consent before using a real person's likeness.
- The specification is intended for publication to the project's issue tracker with the `ready-for-agent` triage label. Tracker configuration is required before publication.
