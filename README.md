# BARAHOOT | برهوت

Third-person offline survival for Android, built with Godot 4.7.2 and GDScript.

> در جهانی که همه‌چیز مرده است، زنده‌ماندن آغاز ماجراست.

## Current status

**First playable-slice implementation — not runtime-qualified.** The project contains a modular-monolith foundation, third-person keyboard/mouse movement, resource gathering, bounded inventory, survival simulation, a basic enemy, melee interaction, crafting, HUD and first-pass save/load. Primitive geometry is currently used as an engineering test environment.

This is an early playable-slice implementation, not a complete commercial game. The code includes multitouch controls, clean-run restart, enemy path-following fallback, consumables, campfire placement/dismantling, Stone Axe modifiers, a five-step onboarding objective chain, a persistent in-game clock, pause/resume and enemy position/health persistence. All remain unqualified until Godot runtime and device tests pass. Final art, animation, equipment rigging, prop-aware navigation, expanded building pieces, progression rewards, audio, localization and release validation remain open.

## Architecture

- scripts/core: composition root and session orchestration.
- scripts/items: canonical item identifiers and stack limits.
- scripts/inventory, scripts/crafting, scripts/survival, scripts/combat, scripts/ai: gameplay/domain modules.
- scripts/building: build placement, overlap validation and building snapshots.
- scripts/world: world composition, resource nodes and entity registry.
- scripts/ui: HUD projection, touch input and player commands.
- scripts/save: schema contract and persistence adapter.
- scenes: authored Godot scene composition.
- tests: dependency-free domain regression runner.

See docs/architecture/overview.md, docs/architecture/module-contracts.md and ADRs for dependency rules and decisions.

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
| Equip Stone Axe | HUD | HUD |
| Use Bandage | 4 or HUD | HUD |
| Eat Dates / Drink Water | HUD | HUD |
| Place / dismantle Campfire | HUD; aim at clear ground / target | HUD |
| Save / Load | F5 / F9 or HUD | HUD |
| Pause / Resume | ESC or HUD | HUD |

Android orientation is configured to landscape. Touch controls provide multitouch movement, camera look and action buttons; physical-device QA remains mandatory.

## First-run objectives

1. Gather 5 wood.
2. Gather 3 stone.
3. Craft a Stone Axe.
4. Defeat the hostile creature.
5. Place a campfire.

This event-driven onboarding chain is persisted. Gathering 5 wood and 3 stone unlocks the Stone Axe recipe; defeating the hostile creature unlocks the Campfire Kit recipe. Bandages remain available from the start. Quest rewards and additional quests are not implemented yet.

## Save system

The first save slot is stored under user://saves/slot_01.json. It persists player position/yaw/camera pitch, optional equipped-tool state, inventory (including dried dates, water flasks and campfire kits), survival stats, gathered-resource depletion and placed campfire transforms. Older schema-v1 saves without the optional buildings or equipped-tool fields remain readable.

The JSON envelope has a schema version and timestamp. Payloads are validated before restore. A previously valid primary is copied to a backup before replacement; a valid backup is used when the primary is invalid. The replacement sequence is recoverable but is not guaranteed to be atomic on every filesystem.

Enemy position/health/death state, world time and onboarding progression are persisted. Enemy AI cooldown/target state and building types other than campfires are not persisted. Corruption, interruption and device lifecycle tests remain required.

## Domain regression tests

With Godot 4.7.2 installed and the project imported, run:
godot --headless --path . --script res://tests/run_domain_tests.gd

GitHub Actions runs the Godot 4.7.2 import/parse check, main-scene startup smoke test and this domain suite on pushes to the development branch. Check the latest workflow result before treating a build as qualified.

## Open the project

1. Install Godot 4.7.2.
2. Import the folder containing project.godot.
3. Run the main scene.
4. Exercise movement, gathering, recipe unlocks, crafting, combat, survival consumption, equipment, campfire placement/dismantling, pause/resume and save/load.

Import success is not runtime qualification. Test on Godot 4.7.2 and a physical Android device, capture evidence, inspect errors and profile performance before marking a phase PASS.

## License

No project-wide license has been selected. Unless a license is added, all rights are reserved. Third-party assets remain governed by their own licenses.
