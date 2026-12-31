# Architecture Review — 2027-01-01

## Scope and evidence

Source-level review of feature/playable-survival-mvp, refreshed at commit f6c95c7c654e0dc460d17589e83d22e386370dc5. Reviewed GameBootstrap, PlayerController, inventory/crafting/progression, world builder/registry, BuildingService, enemy controller, save contract/manager, HUD, domain tests and GitHub Actions.

This is not Windows GUI, Android device, performance or production qualification.

## Decision

Keep the Modular Monolith. The game is single-player/offline, runs as one Godot application and has no independent service scaling or deployment requirement. Avoid microservices, remote backend dependencies and a global event bus.

## Findings

| Priority | Finding | Impact | Disposition |
|---|---|---|---|
| P0 | Saved resource IDs were not checked against the active world before player restore | Stale or incompatible saves could partially mutate the session and silently ignore unknown/missing resources | Fixed with exact registry preflight before any session mutation |
| P1 | PlayerController combines movement, camera, interaction, crafting, consumables, equipment and building commands | High change surface and weak isolation of input/gameplay behavior | Open; extract after runtime QA baseline |
| P1 | BuildingService combines placement policy, physics overlap queries, inventory consumption and campfire node construction | Adding walls/storage will multiply scene and conditional coupling | Open; split definition, validation, transaction and scene factory |
| P1 | Enemy persistence assumed one hard-coded ID (enemy_01) | Blocks multiple enemy instances and scalable archetypes | Partially addressed: bounded unique IDs + hostile_basic archetype; runtime currently authors one enemy |
| P1 | Save/load is not a general prepare/commit transaction | Future runtime-only restore failures can leave partial state | Improved: read-only preflight covers resources/buildings/clock/progression/enemy IDs before mutation; commit is sequential |
| P1 | Automated coverage does not yet cover write/rename failure injection, scene interaction, physics placement or lifecycle | Unit-level pass cannot establish gameplay correctness | Partially addressed: primary/backup/clear filesystem integration paths now covered |
| P2 | Navigation uses a flat polygon without prop/building obstacle carving | Enemy may follow paths through obstacles or fall back to direct pursuit | Open |
| P2 | Campfire is the only building; no placement preview, walls, storage or refund | Base-building loop incomplete | Open |
| P2 | Player/enemy/building visuals are primitive placeholders | Not production presentation | Open |
| P2 | Android lifecycle, sustained frame time, memory and touch interaction are unmeasured | Platform readiness unknown | Open |
| P2 | Architecture docs were stale relative to implemented touch/building/progression/time systems | Reviewers could make incorrect decisions from docs | Updated in this branch |

| P0 | JSON integer tokens decode as floating-point values, while inventory/progression/resource validators required int | Valid saves could be rejected during load and backup rotation | Fixed with NumericValidation integral-number guards and normalization to int on restore |## Changes in this review

- Added exact resource-key validation against the active world registry.
- Added full read-only load preflight for world-dependent resources, buildings, clock, progression and enemy IDs before changing player/session state.
- Generalized enemy save validation from a single fixed ID to a bounded set of unique IDs and archetype IDs.
- Added read-only validators for inventory, progression, building and world-clock snapshots to avoid mutating or constructing temporary service instances during validation.
- Added NumericValidation for JSON-decoded integral floats; Inventory and Progression normalize accepted values back to int when restoring.
- Made SaveManager storage location configurable for isolated filesystem integration tests.
- Enabled verbose diagnostics for the domain-test process; the verified run reports no ObjectDB/resource leak warnings.
- Added tests for missing, unknown and out-of-range resource entries.
- Released the SurvivalComponent test fixture explicitly.
- Reconciled architecture overview and module contracts with current implementation.
- Added an ordered remediation roadmap.

## Remaining work — ordered

### P0: correctness and qualification
- <badge color="success">Verified</badge> Godot 4.7.2 CI passed import/parse, main-scene smoke and 65 domain/integration assertions with zero failures and no leak warnings on commit f6c95c7.
- Add injected temp-write/rename failure tests and prove failed session preflight leaves every live subsystem unchanged.
- Complete a strict rollback/prepare-commit protocol before introducing additional persistent subsystems.
- Execute Windows GUI QA and physical Android export/device QA with evidence.

### P1: architecture before feature expansion
- Split PlayerController into movement, interaction and player inventory/command responsibilities without changing behavior.
- Split BuildingService into definitions, placement validation, inventory transaction and scene factory.
- Add archetype catalog/version migration and runtime spawn/despawn persistence for enemies.
- Add rollback or prepared candidate commits if future restore operations can fail after preflight.

### P1: gameplay
- Prop-aware NavigationMesh and obstacle avoidance.
- Placement preview, rotation, collision feedback, walls and storage.
- Explicit atomic dismantle/refund policy.
- Enemy loot/drop, perception improvements and attack cooldown persistence.
- Quest rewards and additional progression content.

### P2: production content/platform
- Final player/enemy rigs, animations and equipment attachment.
- Desert environment art, vegetation, props, VFX and audio.
- Android pause/resume, rotation, background/foreground, sustained FPS and memory profiling.
- Localization/accessibility.
- Export presets, release signing and distribution checklist.

## Qualification policy

No feature is Production Qualified until its acceptance tests pass on the target runtime and required platform/device evidence is recorded. Headless CI validates code loading and selected domain invariants only.
