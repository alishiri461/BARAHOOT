# BARAHOOT | برهوت

Third-person offline survival for Android, built with Godot 4.7.2 and GDScript.

> در جهانی که همه‌چیز مرده است، زنده‌ماندن آغاز ماجراست.

## Current status

**First playable-slice implementation — not runtime-qualified.** This branch adds third-person movement and camera, resource gathering, bounded inventory, hunger/thirst/health simulation, one hostile enemy and melee interaction. It currently uses primitive geometry as an engineering test environment.

This is not yet a complete commercial game. Full UI/UX, touch controls, character animation, final environment art, base building, persistence, audio, balancing and Android release validation remain open.

## Controls

| Action | Input |
|---|---|
| Move | WASD |
| Sprint | Shift |
| Jump | Space |
| Look | Mouse |
| Gather / interact | E |
| Melee attack | Left mouse button |
| Release mouse | Escape |

Android touch controls are not implemented yet.

## Gameplay slice

Gather wood, stone and fiber from world nodes. Inventory uses bounded stacks and slot capacity. Hunger and thirst decrease over time; depletion causes health damage. A hostile enemy detects and approaches the player, then attacks at close range. Melee attacks damage enemies when targeted by the camera ray.

Crafting service recipes: Stone Axe (3 wood + 2 stone), Campfire Kit (5 wood + 4 stone), Bandage (3 fiber). A crafting screen and item-use UX remain pending.

## Open

1. Install Godot 4.7.2.
2. Import the folder containing project.godot.
3. Run with F5.
4. Exercise the controls and gameplay loop.

Import success is not runtime qualification. Test on Godot 4.7.2 and a physical Android device, capture evidence, inspect errors and profile performance before marking a phase PASS.

See docs/production/roadmap.md and docs/qa/acceptance-policy.md.

## License

No project-wide license has been selected. Unless a license is added, all rights are reserved. Third-party assets remain governed by their own licenses.
