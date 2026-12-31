# Module Contracts

| Module | Owns | Public contract | Must not own |
|---|---|---|---|
| Composition root | Runtime lifecycle and dependency wiring | Create world/player/building service/HUD; coordinate save/load | Domain calculations or HUD internals |
| Item catalog | Stable item IDs, category and stack limits | Static lookup by item ID | Inventory quantities or UI labels || Numeric validation | Finite integral-number validation for JSON-decoded integer fields | is_integer_value(value) | Domain-specific bounds or coercion of fractional values |
| Player | Input, movement, camera, interaction dispatch, equipment state and player snapshot | Movement, gathering, crafting, consumption, building commands and player snapshot | Save file IO, HUD construction, recipe definitions |
| Combat / AI | Enemy health, perception state, attack timing | Damage receiver and defeated signal | Player input, inventory and HUD |
| Survival | Health/hunger/thirst simulation | Stat signals, damage, restore and snapshot | HUD layout, inventory or persistence |
| Inventory | Item quantities, capacity and atomic inventory transactions | Add/remove/query/restore/apply_transaction | Recipes, UI or save files |
| Crafting | Recipe definitions, validation and progression unlock gates | is_recipe_unlocked/can_craft/craft + crafted signal | File IO and UI nodes |
| Progression | Objective definitions, event-driven counters and current objective | Record gather/craft/defeat/build, snapshot and restore | Inventory mutation, UI nodes or save-file IO |
| World clock | Elapsed in-game seconds and day/time projection | Snapshot, restore and time_changed signal | Real-world clock mutation or lighting/weather simulation |
| Building | Placement validation, campfire construction, dismantling and snapshots | place_campfire/dismantle/get_snapshot/restore_snapshot | Save-file IO and HUD construction; currently receives inventory for kit consumption |
| World | Resource nodes, world spawning and stable entity registry | Interactable contract and world composition | HUD widgets |
| Presentation | Display state and issue player commands | HUD controls/signals | Authoritative gameplay state |
| Save | Schema validation, serialization, backup and recovery | save_game/load_game | Gameplay decisions or scene construction |

## Domain invariants

- Item identifiers must exist in ItemCatalog.
- Each item has one bounded stack; inventory supports at most 24 distinct item stacks.
- Inventory mutations reject zero/negative quantities and never partially apply a transaction.
- JSON-decoded integer fields may arrive as integral floats; NumericValidation accepts only finite whole numbers and restore paths normalize them to int.
- Crafting validates ingredients and resulting output capacity before committing.
- A resource node cannot yield after depletion and must have a stable resource key; depleted nodes remain registered so zero-yield state is persisted.
- Survival values remain finite and within 0..100.
- Building placement is bounded to the current flat world, rejects occupied positions and consumes one campfire kit only after placement validation.
- Equipped tool state must reference an owned tool item; the Stone Axe modifies melee damage and wood gathering.
- Progression consumes explicit gather/craft/defeat/build events, controls recipe unlocks and persists bounded counters and current step.
- WorldClock advances only while the scene tree is running and persists elapsed game seconds.
- Pause UI runs in always-process mode; gameplay simulation remains pausable.
- Save data is untrusted input. Validate schema, types, ranges, item IDs, resource counts, building transforms, progression and enemy state before applying it.
- When a save includes resource depletion, its resource-key set must match the active world registry exactly; unknown, missing or duplicate runtime identities are rejected before player state is changed.
- Session restore preflights building, world-clock, progression and enemy snapshots against active runtime entities before applying any player or world state.
- Enemy save snapshots are a bounded collection (maximum 64) of unique stable IDs; each record carries an archetype ID. The current runtime implements only hostile_basic.
- UI state is derived from domain state and refreshed through signals/snapshots.

## Cross-module communication

Use direct typed references for local composition and signals for state notifications. Do not use a global event bus as a substitute for clear ownership or command APIs. Keep signals descriptive and payloads small.

## Persistence contract

Save schema v1 stores player position, yaw, camera pitch, inventory, survival stats, resource depletion and optional campfire transforms, optional world_time/progression and an optional bounded collection of enemy position/health snapshots with unique IDs and archetype IDs. Older schema-v1 saves without the buildings field remain compatible. Unknown item IDs, invalid numeric values, malformed vectors, out-of-range resource counts, invalid progression/enemy state, unsupported building types and out-of-bounds building positions are rejected. The save manager retains a backup of a previously validated primary save. The file replacement sequence is recoverable but is not guaranteed to be atomic on every filesystem.


## Architecture review — 2027-01-01

Keep the Modular Monolith. The product is single-player/offline and has no independent service scaling or deployment boundary. Microservices, a remote backend or a global event bus would add complexity without satisfying a current requirement.

Current high-priority architecture debt:
1. PlayerController combines movement, camera, interaction, crafting, consumption, equipment and building commands. Extract PlayerMotor, InteractionController and PlayerInventoryCommands after runtime QA baseline.
2. BuildingService combines placement policy, physics overlap checks, inventory consumption and campfire node construction. Before adding more building types, introduce BuildingDefinition resources, a placement validator, an inventory transaction boundary and a scene factory.
3. Enemy save contract now accepts unique stable IDs and archetype IDs; runtime spawning, multiple authored instances, archetype catalog/version migration remain open.
4. Save restore now performs a complete read-only preflight across resources, buildings, clock, progression and enemy identities before mutation. Commit remains sequential; add prepared candidates/rollback for any future fallible commit operation.
5. Domain tests cover SaveManager valid-primary, backup-recovery and clear-save paths; injected filesystem failures, scene interactions, physics placement and lifecycle remain open.
6. Prop-aware navigation, placement preview, building refunds, final art/animation, Android lifecycle/performance and release validation remain open.

The architecture aligns with Godot's guidance to keep scenes focused, use dependency injection for external context, and use signals for notifications rather than broad global coupling. See the Godot 4.7 best-practices references linked in the review summary.
