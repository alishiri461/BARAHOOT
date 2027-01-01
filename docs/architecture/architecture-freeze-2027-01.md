# Architecture Freeze — 2027-01-01

## Decision

The release candidate remains an offline, single-player Godot 4.7.2 Modular Monolith. The approved implementation scope is frozen to architecture stabilization and qualification of the existing Player loop plus two firearm additions: Pistol and AKM. No new survival, world, progression, building, enemy-archetype, multiplayer, backend or content systems are authorized by this freeze.

## Frozen scope

### In scope
- Validate and document module ownership, dependency direction and composition-root wiring.
- Keep existing movement, camera, interaction, survival, inventory, crafting, building, enemy, persistence and HUD behavior stable.
- Add a canonical WeaponCatalog for Pistol and AKM balance/configuration.
- Add player firearm equip, aim, hitscan fire, magazine/reserve ammo, reload, muzzle flash placeholder and persisted firearm state.
- Add a bounded player damage camera impulse.
- Add automated regression coverage for weapon configuration, firing, damage, ammo, reload and save validation.
- Define GUI acceptance tests and evidence requirements for Windows Keyboard/Mouse.

### Explicitly out of scope
- Additional weapons, ammunition types, attachments, weapon modification, recoil customization, ballistics, projectile simulation, AI weapon use, multiplayer, online services and new gameplay loops.
- Replacing the existing Modular Monolith or introducing a global event bus.
- Merging into main, pushing to main, or deleting existing branches.
- Treating procedural placeholder meshes as final art or marking visual/runtime qualification PASS without target-runtime evidence.

## Dependency review

Allowed high-level dependency direction:

```text
GameBootstrap (composition root)
  ├── PlayerController (player application facade)
  │    ├── PlayerMotor (movement + camera input)
  │    ├── PlayerInteractor (world interaction + melee + consumables)
  │    └── WeaponController (firearm runtime + presentation adapter)
  │         └── WeaponCatalog (static weapon definitions)
  ├── WorldBuilder / WorldRegistry
  ├── BuildingService
  ├── QuestService
  └── GameHUD (presentation projection)
SaveManager -> SaveContract / SaveFileStore
```

Rules:
- Only GameBootstrap wires top-level session dependencies.
- WeaponCatalog is static definition data and must not depend on scene nodes, input, HUD or persistence.
- WeaponController owns firearm runtime state and presentation adapter behavior; it must not own inventory, save-file IO, progression or HUD construction.
- PlayerController dispatches player commands and delegates locomotion, interaction and firearm work to their respective collaborators.
- GameHUD issues player commands and projects signals/state; it is not authoritative for ammunition or damage.
- SaveContract validates untrusted serialized state before PlayerController applies it.
- Direct typed references are preferred for local commands; signals are used for completed state notifications. No global event bus.

## Current implementation boundary

The project’s authored Player scene contains a capsule placeholder, CameraPivot, SpringArm3D and Camera3D. It does not contain a production humanoid skeleton, hand bones, AnimationTree, animation clips or weapon socket definitions. The current firearm presentation is therefore a camera-attached procedural placeholder. It can exercise input, hitscan, ammunition, reload and muzzle-light behavior, but it cannot prove third-person Pistol/AKM alignment, hand contact, animation synchronization or front/side/rear visual correctness. Those remain production blockers and must not be silently waived.

## Test baseline

Last previously verified baseline before this implementation: Godot 4.7.2; workflow run 53113826775; commit 2ecd7804c3832daff06d27cf001defab6d6461b4; 130 automated assertions passed, 0 failed; import/parse and main-scene startup smoke passed; no ObjectDB/resource leak warnings.

This is a historical baseline, not evidence that the current branch changes pass. The current branch must run the full workflow again. Windows GUI, physical-device, animation, visual and performance gates are separate.

## Release criteria

1. Godot import/parse, main-scene smoke and regression suite pass on the exact candidate commit.
2. No open P0/P1 defect in the frozen scope.
3. Existing movement and camera behavior passes Windows GUI checks using physical Keyboard/Mouse.
4. Pistol and AKM equip, aim, fire, ammo depletion, reload, hit registration and save/load pass runtime checks.
5. Player and weapon visual tests pass with final character rig, hand sockets and authored animation clips. Placeholder-only results are not sufficient.
6. Front, side and rear views show correct weapon orientation, hand contact, muzzle direction and animation timing.
7. Damage hit reaction is visible and does not corrupt locomotion, camera pitch or save state.
8. Evidence includes commit, Godot version, Windows build/OS, renderer, exact steps, expected/actual results, logs and screenshots/video for visual checks.
9. main remains unchanged until explicit user approval for merge.

## Freeze change control

Any proposed feature outside this document is rejected from the release candidate. Defects in frozen-scope behavior may be fixed if they preserve public contracts and pass regression. A contract or scope change requires a new explicit decision record and updated acceptance matrix.