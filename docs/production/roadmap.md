# Production Roadmap

## Architecture and engineering quality

- [x] Extract world spawning from GameBootstrap into WorldBuilder
- [x] Extract HUD construction and state projection into GameHUD
- [x] Centralize stable item identifiers and per-item stack limits
- [x] Enforce strict inventory restore validation and JSON integer normalization
- [x] Add candidate-state inventory transactions
- [x] Add all-or-nothing cross-inventory transfer
- [x] Make crafting use a single atomic inventory transaction
- [x] Strengthen save schema and world-registry validation
- [x] Preserve last-known-good backup when primary save is valid
- [x] Add Godot 4.7.2 headless parse and main-scene smoke CI
- [x] Extract locomotion and camera input into PlayerMotor
- [x] Separate building catalog, placement validation and scene factory
- [x] Add persistent storage component and storage UI
- [x] Add base-building placement preview and refund-safe dismantling
- [x] Add asynchronous navigation-mesh rebake from static collision geometry
- [x] Extract PlayerInteractor for world interactions, storage state, melee combat and consumable use
- [x] Isolate filesystem operations behind SaveFileStore
- [x] Inject temporary-write, backup-copy, rename and primary-delete failures in regression tests
- [ ] Verify crash durability and filesystem behavior on target platforms
- [ ] Add prepared/rollback restore transaction across all live subsystems
- [x] Add WeaponCatalog and runtime Pistol/AKM equip, aim, hitscan, ammo and reload foundation\n- [x] Persist and validate Pistol/AKM ammo state\n- [x] Add automated firearm state, hitscan damage and reload regression coverage (CI pending)\n- [ ] Execute Windows GUI Player/Combat QA with screenshots and logs\n- [ ] Integrate final humanoid rig, hand sockets and authored locomotion/weapon/hit-reaction animations\n- [ ] Qualify Pistol/AKM alignment and two-hand contact from front/side/rear views\n- [ ] Execute Windows GUI and physical Android QA

## MVP gameplay implementation

- [x] Third-person keyboard/mouse movement, jump and camera look
- [x] Resource gathering, inventory, crafting and survival stats
- [x] Basic hostile AI with NavigationAgent3D path following
- [x] Persist enemy position, health, defeated state and attack cooldown
- [x] Basic hostile loot reward (one Fiber on defeat)
- [x] Persistent world clock and pause/resume
- [x] Five-step onboarding progression and recipe unlock gates
- [x] Campfire placement, persistence and dismantle/refund
- [x] Wooden wall placement, persistence and dismantle/refund
- [x] Storage crate placement, persistence, transfer UI and safe dismantle policy
- [x] Placement preview and type-specific collision validation
- [x] Dynamic navigation rebake requests for placed/removed buildings
- [ ] Additional enemy archetypes and spawn/despawn
- [x] Centralized archetype-keyed enemy loot table (basic hostile Fiber drop)
- [x] Physics-based enemy line-of-sight blocking
- [ ] Group combat and advanced perception memory
- [ ] More building types (doors, floors, roof, storage tiers)
- [ ] Quest rewards and additional quests
- [ ] World chunks, richer environment and procedural prop placement
- [ ] Final character rigs, animation, equipment attachment and combat VFX
- [ ] Audio, localization and accessibility
- [ ] Android lifecycle, sustained performance and memory profiling
- [ ] Export presets, release signing and distribution checklist

## Qualification gates

A CI pass proves script import, main-scene startup and selected automated invariants only. It does not qualify Windows GUI, Android input/lifecycle, visuals, sustained frame time or release packaging.

Every platform gate requires engine/build version, device/OS, reproducible steps, logs, screenshots/video where relevant and regression results. No feature is Production Qualified until its target-runtime acceptance tests pass.
