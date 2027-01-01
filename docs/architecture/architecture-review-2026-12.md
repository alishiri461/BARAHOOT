# Architecture Review — 2027-01-01

## Scope and evidence

Reviewed the current feature branch: GameBootstrap, PlayerController/PlayerMotor/PlayerInteractor, inventory/crafting/progression, building catalog/validator/factory/service/storage, world builder/navigation, enemy controller, save contract/manager, HUD, tests and CI.

**Verified automated evidence:** Godot 4.7.2 workflow run [53113826775](https://github.com/alishiri461/BARAHOOT/actions/runs/53113826775), code/test commit `2ecd7804c3832daff06d27cf001defab6d6461b4`: import/parse passed, main-scene startup smoke passed, 130 domain/physics integration assertions passed, zero failures and no ObjectDB/resource leak warnings.

This is not Windows GUI, Android device, sustained performance or release qualification.

## Architectural decision

Keep the Modular Monolith. BARAHOOT is a single-player offline Godot application with one local authoritative session and no independently scalable services. Microservices, a remote backend and a global event bus would add complexity without satisfying a current requirement.

## Findings and disposition

| Priority | Finding | Impact | Disposition |
|---|---|---|---|
| P0 | Save restore was sequential and could theoretically partially mutate session state after preflight | Future fallible subsystem restores could leave inconsistent live state | Improved with full read-only preflight and off-tree building candidates; general cross-subsystem rollback remains open |
| P0 | SaveManager replacement and deletion failure paths lacked injected fault tests | Filesystem-specific failure recovery is not fully proven | Addressed in CI: injected temp-write, backup-copy, rename and primary-delete failures preserve the prior save; crash durability remains platform-specific |
| P0 | No Windows GUI or physical Android qualification | Controls, visuals, lifecycle and performance are unverified on target platforms | Open |
| P1 | PlayerController mixed locomotion, camera, world interaction, melee and consumables | Large change surface and weak isolation | Locomotion/camera extracted to PlayerMotor; raycast interactions, storage session, melee cooldown/damage and consumable rules extracted to PlayerInteractor; controller retains orchestration, equipment/building/save facade |
| P1 | BuildingService mixed definitions, placement, scene construction and inventory mutation | New building types would increase coupling | Addressed with BuildingCatalog, BuildingPlacementValidator, BuildingFactory, BuildingService and StorageContainer |
| P1 | Inventory transfer between player and storage could otherwise partially move items | Item loss or duplication on capacity failure | Fixed with all-or-nothing candidate-state transfer and tests |
| P1 | Storage and building lifecycle lacked persistent contents/refund rules | Storage data loss and inconsistent dismantling | Implemented storage snapshot/restore, transfer UI, empty-only dismantle and kit refund |
| P1 | Navigation used a flat polygon without static prop/building geometry | Enemies could path through world obstructions | Implemented async static-collider NavigationMesh rebake from explicit navigation_geometry group; bake cost/path quality still require profiling |
| P1 | Enemy perception ignored world occlusion and loot was hard-coded in the controller | Enemies could pursue/attack through solid geometry; reward balancing was coupled to AI code | Physics-ray Line of Sight now blocks detection/chase/attack through colliders; loot definitions moved to EnemyLootTable with defensive-copy tests |
| P2 | Player/enemy/building visuals are primitive placeholders | Not production presentation | Open |
| P2 | Android lifecycle, sustained frame time, memory and touch interaction are unmeasured | Platform readiness unknown | Open |
| P2 | Quest rewards, additional quests, audio and localization are incomplete | Content loop is limited | Open |

## Implemented architecture changes

- Extracted locomotion and camera input into PlayerMotor.
- Extracted world interaction, storage-session state, melee targeting/cooldown and consumable use into PlayerInteractor; PlayerController forwards existing public methods and signals for compatibility.
- Added BuildingCatalog for stable IDs, costs and type-specific footprints/shapes.
- Added BuildingPlacementValidator for read-only physics placement checks.
- Added BuildingFactory for runtime visuals/colliders and non-colliding previews.
- Refactored BuildingService to coordinate kit consumption, placement, snapshot/restore, dismantle refunds and navigation notifications.
- Added Wooden Wall and Storage Crate alongside Campfire.
- Added StorageContainer with persisted inventory and all-or-nothing transfer to/from player inventory.
- Added green/red placement preview and refund-safe dismantling. Non-empty storage cannot be dismantled.
- Added asynchronous, coalesced NavigationRegion3D baking from static colliders in navigation_geometry.
- Persisted enemy attack cooldown and added a basic Fiber reward on defeat.
- Added physics-based enemy Line of Sight; solid colliders block detection/chase/attack and reacquisition is tested.
- Centralized archetype-keyed enemy loot definitions in EnemyLootTable; unknown archetypes return no drops and callers receive defensive copies.
- Expanded regression suite to cover transfer rollback, storage, building placement/collision, storage safety, refunds and restore.
- Updated architecture overview, module contracts, roadmap, gameplay loop and README.

## Remaining work — ordered

### P0: platform and persistence qualification
- Execute Windows GUI QA with evidence for movement, camera, interaction, crafting, combat, building preview/placement/dismantle, storage and save/load.
- Export and test on a physical Android device: multitouch, pause/resume, background/foreground, orientation, memory and sustained frame time.
- Verify crash durability and filesystem behavior on Windows and Android.
- Implement a prepared/commit or rollback protocol for all live session subsystems if a post-preflight commit can fail.
- Continue expanding session-level restore tests across player, world, buildings, progression and enemies.

### P1: remaining architecture and gameplay
- Expand PlayerInteractor automated coverage to world-target interaction, melee hit/miss/cooldown and storage lifecycle; retain Windows GUI acceptance as a separate gate.
- Add enemy archetype catalog, runtime spawn/despawn and loot tables.
- Add group combat and advanced perception memory (basic physics Line of Sight is implemented).
- Add doors, floors, roofs and additional storage tiers.
- Add quest rewards and additional quests.
- Profile NavigationMesh rebake duration and path quality with representative world props and the maximum building count.

### P2: production content and release
- Final player/enemy rigs, animations and equipment attachment.
- Desert environment art, vegetation, props, VFX and audio.
- Localization and accessibility.
- Android profiling, export presets, release signing and distribution checklist.

## Qualification policy

Headless CI validates code loading, main-scene startup and selected automated invariants. It does not prove visual correctness, Windows interaction, Android lifecycle or performance. No feature is Production Qualified until target-runtime acceptance tests pass and evidence is recorded.
