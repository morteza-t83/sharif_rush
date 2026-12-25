# Agent Guidelines

## Project and scope

Sharif Rush is an offline, portrait Android endless runner inspired by Sharif University of Technology. The approved design uses stylized pseudo-3D graphics and a Persian RTL interface. Design documentation is English.

- Read [docs/assignment.md](docs/assignment.md) for course requirements and submission criteria. Preserve this document unchanged.
- Read [docs/spec.md](docs/spec.md) and [docs/requirements.md](docs/requirements.md) before changing gameplay, features, business rules, or acceptance behavior.
- Read [docs/architecture.md](docs/architecture.md) before changing module boundaries, dependencies, or project layout.
- Read [docs/data-model.md](docs/data-model.md) before changing configuration, run state, profile state, or persistence. Use the domain terms in [docs/GLOSSARY.md](docs/GLOSSARY.md).
- The design baseline is approved. Begin implementation, scaffolding, or ticket creation only when explicitly requested. Discuss significant changes to approved decisions with the project owner and update affected documentation after approval.

## Technology and architecture

- Use Dart, Flutter, Flame, `shared_preferences`, `flame_audio`, and `flutter_test`, with compatible dependency versions selected at implementation time.
- Use `ChangeNotifier` for profile UI state and `ValueNotifier` for gameplay display data. Keep gameplay logic in Flame and user interface screens and overlays in Flutter.
- Follow the modular component-based architecture. `SharifRushGame` coordinates the six gameplay systems, components, and `RunState`. Keep logical track coordinates independent of screen projection.
- Keep profile persistence, run settlement, and purchases separate from gameplay. Preserve the approved offline JSON configuration and single local player profile.

## Code organization

Follow the approved directory structure and responsibilities in [docs/architecture.md](docs/architecture.md).

- `lib/app/` owns app initialization, navigation, and theme.
- `lib/game/` owns gameplay, with distinct `components/`, `systems/`, `track/`, and `overlays/` directories.
- `lib/features/` owns menu, shop, and leaderboard UI. `lib/models/`, `lib/state/`, and `lib/services/` own data, state management, and infrastructure respectively.
- `assets/config/` holds bundled JSON definitions. Other asset directories hold images, audio, and fonts. `test/` holds automated tests; `docs/` holds design documentation.
- Place new code in the existing responsible module. Use domain-specific names and Dart naming conventions (`snake_case` for files, `PascalCase` for types, `camelCase` for members and variables).

## Coding standards

- Write readable, null-safe, idiomatic Dart and use Flutter's standard formatting and analyzer tooling.
- Apply SOLID principles pragmatically: give each class a clear responsibility; extend behavior through appropriate existing seams; preserve substitutability; expose focused interfaces; and decouple gameplay from infrastructure where dependencies genuinely benefit from isolation.
- Prefer composition, cohesive modules, explicit dependencies, and simple control flow. Introduce abstractions only for a demonstrated responsibility or reuse need.
- Reuse existing code, preserve supported behavior, and handle boundary cases, retries, and state consistency. Keep configurable gameplay values in the approved configuration model.
- Document non-obvious rules and reasoning. Keep comments, documentation, and implementation consistent. Avoid unnecessary dependencies and unrelated refactoring.

## Testing and validation

- Test observable behavior through the three approved seams in [docs/spec.md](docs/spec.md): the gameplay coordinator, profile management, and Flutter UI. Use deterministic time and randomness where needed.
- Add or update behavioral tests for new or changed gameplay rules, persistence, lifecycle, and UI behavior. Cover relevant edge cases and regressions, including exactly-once settlement and purchase retries.
- Once the Flutter project exists, run the applicable checks from the repository root before reporting completion:

  ```sh
  flutter pub get
  dart format --output=none --set-exit-if-changed lib test
  flutter analyze
  flutter test
  ```

- Use `flutter build apk --release` when validating a release deliverable. Check actual gameplay, portrait layout, lifecycle, audio, and offline behavior on an Android emulator or device when relevant.
- Report checks performed, results, and any checks that could not be run. For documentation-only work, validate the affected documents and references instead of running unrelated build commands.

## Git and collaboration

- `master` is the default branch. Never push directly to `master`.
- Work on topic branches using `<type>/<ticket-id>-<short-description>`, with a short kebab-case description. Examples: `feat/12-lane-movement`, `fix/23-duplicate-settlement`, and `docs/34-update-architecture`.
- Use Conventional Commits (`type(scope): description`, with scope optional), such as `feat(game): add lane movement` or `fix(storage): prevent duplicate settlement`.
- Keep commits and pull requests focused on the assigned ticket. Reference the ticket in the pull request and include the change summary and validation results.
- All pull request titles must follow Conventional Commits: `type(scope): description`, with the scope optional (`type: description`).
- Merge changes into `master` through pull requests using squash merging. Use a Conventional Commit message for the resulting squash commit.

## Agent workflow

1. Read the task, relevant documentation, and existing code before making changes.
2. Stay within the authorized scope. Preserve the team's existing work and avoid unrelated modifications. Raise material ambiguities or conflicting requirements before making important design decisions.
3. Implement and verify the requested outcome through its normal entry points, including applicable edge cases.
4. Review the diff, update affected approved documentation, and run relevant validation before reporting completion.
5. Summarize the delivered changes and validation results, and identify any remaining issues or limitations accurately.

Keep this guide concise and current as project conventions are approved. Place detailed feature requirements and architecture decisions in their referenced documents.
