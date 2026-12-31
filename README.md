# BARAHOOT | برهوت

Third-person offline survival for Android, built with Godot 4.7.2 and GDScript.

> در جهانی که همه‌چیز مرده است، زنده‌ماندن آغاز ماجراست.

## Current status

**First playable-slice implementation — not runtime-qualified.** The project contains a modular-monolith foundation, third-person keyboard/mouse movement, resource gathering, bounded inventory, survival simulation, a basic enemy, melee interaction, crafting, HUD and first-pass save/load. Primitive geometry is currently used as an engineering test environment.

This is not yet a complete commercial game. Final art, animation, equipment visuals, building placement, audio, localization, Android touch movement controls and release validation remain open.

## Architecture

- scripts/core: composition root and session orchestration.
- scripts/items: canonical item identifiers and stack limits.
- scripts/inventory, scripts/crafting, scripts/survival, scripts/combat, scripts/ai: gameplay/domain modules.
- scripts/world: world composition, resource nodes and entity registry.
- scripts/ui: HUD projection and player commands.
- scripts/save: schema contract and persistence adapter.
- scenes: authored Godot scene composition.
- tests: dependency-free domain regression runner.

See docs/architecture/overview.md, docs/architecture/module-contracts.md and ADRs for dependency rules and decisions.

## Desktop controls

| Action | Input |
|---|---|
| Move | WASD |
| Sprint | Shift |
| Jump | Space |
| Look | Mouse |
| Gather / interact | E |
| Melee attack | Left mouse button |
| Craft Stone Axe | 1 |
| Craft Campfire Kit | 2 |
| Craft Bandage | 3 |
| Use Bandage | 4 |
| Save / Load | F5 / F9 |
| Release mouse | Escape |

The HUD provides crafting, bandage, save and load buttons. Android movement/action touch controls are not implemented yet.

## Save system

The first save slot is stored under user://saves/slot_01.json. It persists player position/yaw/camera pitch, inventory, survival stats and gathered-resource depletion. The JSON envelope has a schema version and timestamp. Payloads are validated before restore. A previously valid primary is copied to a backup before replacement; a valid backup is used when the primary is invalid.

The replacement sequence is recoverable but is not guaranteed to be atomic on every filesystem. Enemy state, world time, buildings and quests are not persisted. Corruption, interruption and device lifecycle tests remain required.

## Domain regression tests

With Godot 4.7.2 installed and the project imported, run:

```sh
godot --headless --path . --script res://tests/run_domain_tests.gd
```

This command is documented but has not been executed in the current development environment.

## Open the project

1. Install Godot 4.7.2.
2. Import the folder containing project.godot.
3. Run the main scene.
4. Exercise movement, gathering, crafting, combat and save/load.

Import success is not runtime qualification. Test on Godot 4.7.2 and a physical Android device, capture evidence, inspect errors and profile performance before marking a phase PASS.

## License

No project-wide license has been selected. Unless a license is added, all rights are reserved. Third-party assets remain governed by their own licenses.
