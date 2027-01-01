# BARAHOOT | برهوت

Third-person offline survival for Android, built with Godot 4.7.2 and GDScript.

> در جهانی که همه‌چیز مرده است، زنده‌ماندن آغاز ماجراست.

## Current status

**Playable-slice engineering implementation — not platform-qualified.** The project includes a modular-monolith foundation, third-person locomotion, gathering, bounded inventory, crafting, survival stats, one hostile archetype, save/load, progression, world clock, pause/resume and a first-pass base-building loop.

The base-building loop now includes Campfire, Wooden Wall and Storage Crate, type-specific placement validation, green/red placement preview, kit refunds on safe dismantle, persistent storage contents and storage transfer UI. NavigationMesh is rebaked asynchronously from static collider geometry after world/building changes. Enemy position, health, defeated state and attack cooldown are persisted; a defeated hostile grants one Fiber.

Pistol and AKM now have a data-driven hitscan/ammo/reload runtime and procedural camera-attached placeholder meshes. The authored Player remains a capsule placeholder with no humanoid skeleton, hand sockets or animation clips; third-person grip/alignment and animation qualification remain blocked. This is not a complete commercial game and is not Production Qualified. Windows GUI QA, physical Android export/device QA, performance profiling, final art/animation/audio and release packaging remain open.

## Architecture

- `scripts/core`: composition root and session orchestration.
- `scripts/player`: PlayerController gameplay facade and PlayerMotor locomotion/camera component.
- `scripts/items`, `scripts/inventory`, `scripts/crafting`, `scripts/survival`, `scripts/ai`: gameplay/domain modules.
- `scripts/building`: BuildingCatalog, placement validator, factory, lifecycle service and StorageContainer.
- `scripts/world`: world composition, resource nodes, registry, clock and navigation region.
- `scripts/ui`: HUD, storage panel and touch controls.
- `scripts/save`: schema contract and persistence adapter.
- `scenes`: authored Godot scene composition.
- `tests`: domain and headless physics integration regression runner.

See `docs/architecture/overview.md`, `docs/architecture/module-contracts.md` and ADRs for dependency rules.

## Controls

| Action | Windows | Android |
|---|---|---|
| Move | WASD | Left virtual stick |
| Sprint | Shift | Hold RUN |
| Jump | Space | JMP |
| Look | Mouse | Drag right-side look area |
| Gather / interact | E | USE |
| Melee attack | Left mouse button | ATK |
| Craft Stone Axe / Campfire / Bandage | 1 / 2 / 3 or HUD | HUD |
| Craft Wood Wall / Storage Kit | HUD | HUD |
| Equip Stone Axe | HUD | HUD |
| Use Bandage | 4 or HUD | HUD |
| Eat Dates / Drink Water | HUD | HUD |
| Select / place / cancel building | HUD | HUD |
| Dismantle aimed building | HUD | HUD |
| Save / Load | F5 / F9 or HUD | HUD |
| Pause / Resume | ESC or HUD | HUD |

Android orientation is configured to landscape. Touch controls provide multitouch movement, camera look and action buttons; physical-device QA remains mandatory.

## First-run objectives

1. Gather 5 wood.
2. Gather 3 stone.
3. Craft a Stone Axe.
4. Defeat the hostile creature.
5. Place a campfire.

The onboarding chain is event-driven and persisted. Gathering thresholds unlock the Stone Axe; defeating the hostile unlocks Campfire. Wooden Wall and Storage Crate recipes unlock after the Stone Axe objective. Bandages remain available from the start.

## Save system

The first save slot is stored under `user://saves/slot_01.json`. It persists player transform, equipped tool, inventory, survival stats, resource depletion, building transforms, storage contents, world time, progression and enemy state/cooldown.

Save payloads are validated before restore. A previously valid primary is copied to backup before replacement; a valid backup is used when the primary is invalid. The replacement protocol is recoverable but is not guaranteed to be atomic on every filesystem. Fault-injection tests cover write, backup-copy, rename and delete failures; cross-subsystem rollback and target-filesystem crash durability remain open.

## Domain and integration tests

With Godot 4.7.2 installed and the project imported, run:

```sh
godot --headless --path . --script res://tests/run_domain_tests.gd
```

The test runner includes domain invariants, inventory transfer, storage persistence, building placement/collision/refund and building snapshot restore. Latest verified Godot 4.7.2 automated run for the Player/Combat foundation: 151 passed, 0 failed in [workflow run 53174375797](https://github.com/alishiri461/BARAHOOT/actions/runs/53174375797), commit `7de539742699435808d3863276e8f89a977532d5`. Import/parse and main-scene startup smoke passed with no leak diagnostics. This does not qualify Windows GUI, third-person visual animation or Android device behavior. This is not Windows GUI or Android device qualification.

## Open the project

1. Install Godot 4.7.2.
2. Import the folder containing `project.godot`.
3. Run the main scene.
4. Exercise movement, gathering, recipe unlocks, crafting, combat, survival consumption, storage, all building types, dismantle/refund, pause/resume and save/load.

Headless CI is not a substitute for Windows GUI QA or physical Android validation. Capture runtime evidence and profile sustained performance before marking any platform gate PASS.

## License

No project-wide license has been selected. Unless a license is added, all rights are reserved. Third-party assets remain governed by their own licenses.
