# Module Contracts

| Module | Owns | Public contract | Must not own |
|---|---|---|---|
| Composition root | Session lifecycle and dependency wiring | Build session; coordinate save/load and navigation rebake | Domain calculations or HUD internals |
| ItemCatalog | Stable item IDs, category and stack limits | Static lookup by ID | Inventory quantities or UI labels |
| NumericValidation | Finite integral-number checks for JSON values | `is_integer_value(value)` | Domain-specific bounds |
| PlayerController | Player gameplay state and command orchestration | Gather, attack, craft, consume, select/place/dismantle, snapshot/restore | File IO or HUD construction |
| PlayerMotor | Movement, jump, camera look and input mapping | `configure`, `physics_step`, `process_look`, `handle_input` | Inventory, firearm state, crafting or persistence |\n| WeaponCatalog | Stable firearm IDs and balance definitions | Static lookup by ID; defensive-copy definition | Runtime ammo, scene nodes, input, UI or persistence |\n| WeaponController | Player firearm state, hitscan dispatch and camera-attached weapon presentation | Equip/holster, aim, fire, reload, ammo snapshot/restore | Inventory, save-file IO, progression or HUD construction |
| SurvivalComponent | Health, hunger and thirst simulation | Damage, stat changes, snapshot/restore | HUD layout or inventory |
| InventoryService | Item stacks, capacity and atomic inventory operations | Add/remove/query/restore/apply_transaction/transfer_all_to | Recipe definitions, UI or save files |
| CraftingService | Recipe definitions, unlock checks and output validation | `is_recipe_unlocked`, `can_craft`, `craft` | File IO or UI nodes |
| QuestService | Objective definitions and event counters | Record gather/craft/defeat/build; snapshot/restore | Inventory mutation or save IO |
| BuildingCatalog | Stable building IDs, item cost and footprint/shape policy | Static definition lookup | Scene creation, physics queries or inventory mutation |
| BuildingPlacementValidator | Read-only world bounds and overlap checks | `can_place` | Creating nodes or consuming kits |
| BuildingFactory | Runtime visual/collision node construction | `create_building`, `create_preview_mesh` | Placement decisions, save IO or inventory |
| BuildingService | Building lifecycle, kit transactions and snapshots | Place, validate, dismantle/refund, preview, snapshot/restore | HUD construction or file IO |
| StorageContainer | Container inventory and transfer facade | Snapshot/restore/store-all/take-all | Player HUD or filesystem |
| EnemyController | Enemy health, state, movement and attack cooldown | Damage receiver, loot/defeated signals, snapshot/restore | Player input or HUD |
| WorldBuilder | Resource/enemy spawning and navigation region | Build once; request coalesced navigation rebake | HUD widgets |
| WorldRegistry | Stable runtime entity lookup | Register/unregister/get by stable ID | Gameplay decisions |
| GameHUD | HUD projection and player-facing controls | Save/load/pause/build/storage signals | Authoritative gameplay state |
| SaveManager | JSON serialization, validation, backup and recovery | save/load/has/clear | Gameplay decisions |
| SaveContract | Persistent schema validation | Validate player/payload/resource/building/enemy snapshots | Mutating live nodes |

## Domain invariants

- Item IDs and building IDs must exist in their canonical catalogs.
- Inventory has at most 24 distinct item stacks and each stack respects its item-specific maximum.
- Inventory transactions and cross-inventory transfers are all-or-nothing.
- JSON integer fields may decode as integral floats; only finite whole numbers are accepted and restore paths normalize them to int.
- Crafting validates unlock state, ingredients and post-consumption output capacity before committing.
- Resource nodes cannot yield after depletion and retain stable resource keys for save compatibility.
- Survival values remain finite and within 0..100.
- Building placement must be inside world bounds and clear of blocking colliders. Ground support surfaces and the player are excluded from overlap rejection.
- Building placement consumes one matching kit only after validation. Dismantling refunds one matching kit only if inventory capacity permits.
- A storage crate with contents cannot be dismantled. Storage transfers preserve both source and destination if the complete transfer cannot fit.
- Wooden walls and storage crates are included in navigation static-collider geometry; the navmesh bake is asynchronous and coalesced.
- Enemy snapshots contain unique stable IDs, a supported archetype and bounded health/cooldown.
- Progression unlocks the Stone Axe after gathering thresholds, Campfire after defeating the hostile creature, and wall/storage recipes after the Stone Axe objective.
- Save data is untrusted input. Validate schema, types, ranges, item IDs, resource registry, building transforms/contents, progression and enemy state before restore.
- UI state is derived from domain snapshots and signals.\n- Firearm IDs are stable data contracts; WeaponCatalog owns Pistol/AKM balance. WeaponController validates magazine/reserve bounds and persists weapon ID and ammo state.\n- Hitscan damage is applied to the first physics-ray target/ancestor exposing `receive_damage`; the player body is excluded from the query.

## Cross-module communication

Use direct typed references for local commands and signals for notifications. Avoid a global event bus. Keep ownership and direction explicit.

## Persistence contract

Save schema v1 stores player position/yaw/camera pitch, equipped tool, inventory, survival stats, resource depletion, building transforms and optional storage contents, world time, progression and a bounded collection of enemy snapshots including attack cooldown. Older schema-v1 saves without optional fields remain compatible. Unknown item/building/archetype IDs, invalid numeric values, malformed vectors, invalid storage contents, out-of-range resource counts and duplicate identities are rejected.

SaveManager delegates filesystem operations to SaveFileStore and preserves a last-known-good backup before replacing the primary. Automated fault injection covers temporary write, backup copy, rename and primary deletion failures. The replacement protocol is recoverable but not guaranteed to be atomic on every filesystem. A full multi-subsystem rollback transaction remains open.
