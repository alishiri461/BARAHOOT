# Item data contract

Stable item IDs and current stack/category constraints are defined in scripts/items/item_catalog.gd (ItemCatalog). IDs are persisted in save files and therefore must not be renamed without a schema migration.

Current IDs: wood, stone, fiber, stone_axe, campfire_kit, bandage, dried_dates, water_flask.

- wood, stone, fiber: gatherable resources.
- dried_dates: consumable; restores 35 hunger and 5 thirst.
- water_flask: consumable; restores 45 thirst.
- bandage: consumable; restores up to 35 health.
- stone_axe: tool placeholder; tool presentation and tool-gated gathering are not implemented.
- campfire_kit: building item placeholder; placement and persistence are not implemented.

Future content should move authored definitions into validated Godot Resources or data files only when designers need independent content authoring. Do not duplicate the authoritative ID list in UI or recipes.
