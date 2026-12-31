# Item data contract

Stable item IDs and current stack/category constraints are defined in scripts/items/item_catalog.gd (ItemCatalog). IDs are persisted in save files and therefore must not be renamed without a schema migration.

Current IDs: wood, stone, fiber, stone_axe, campfire_kit, bandage.

Future content should move authored definitions into validated Godot Resources or data files only when designers need independent content authoring. Do not duplicate the authoritative ID list in UI or recipes.
