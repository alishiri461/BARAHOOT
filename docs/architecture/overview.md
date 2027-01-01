# BARAHOOT Architecture

## Architectural decision

BARAHOOT remains a **Modular Monolith**: one offline Godot application, one authoritative local session, no remote backend and no independent service deployment. Microservices and a global event bus are not justified for this product.

The design separates domain policy, runtime scene construction, application orchestration and presentation. Scene nodes are adapters around game state; persistent state is represented by validated snapshots rather than serialized scene trees.

## Runtime layers

| Layer | Responsibility | Main modules |
|---|---|---|
| Composition / Application | Build session, inject dependencies, coordinate save/load and lifecycle | `GameBootstrap` |
| Player application facade | Player state, command dispatch, interaction and player snapshot | `PlayerController` |
| Player locomotion | Movement, jump, camera look and input interpretation | `PlayerMotor` |
| Player combat | Firearm state, aim, hitscan, reload and weapon presentation | `WeaponController`, `WeaponCatalog` |
| Domain | Item identity, inventory, crafting, survival, progression and enemy rules | `ItemCatalog`, `InventoryService`, `CraftingService`, `SurvivalComponent`, `QuestService`, `EnemyController` |
| Building domain/application | Stable definitions, collision policy, scene construction, placement/removal, storage | `BuildingCatalog`, `BuildingPlacementValidator`, `BuildingFactory`, `BuildingService`, `StorageContainer` |
| World composition | Spawn resources/enemies, own world registry and navigation region | `WorldBuilder`, `WorldRegistry` |
| Presentation | HUD, storage panel, touch controls and player commands | `GameHUD`, `TouchControls` |
| Infrastructure | JSON envelope, schema validation, backup and recovery | `SaveManager`, `SaveFileStore`, `SaveContract`, `NumericValidation` |

## Dependency rules

- The composition root is the only place that wires player, world, progression, building service and HUD.
- Domain modules do not construct HUD nodes or perform file IO.
- `BuildingFactory` constructs nodes but does not decide whether placement is legal or consume inventory.
- `BuildingPlacementValidator` performs read-only geometry checks and has no inventory side effects.
- `BuildingService` coordinates placement, kit consumption, dismantle refunds, snapshots and navigation-change notifications.
- `PlayerMotor` owns locomotion and camera input; `WeaponController` owns firearm runtime state/presentation; `WeaponCatalog` owns static firearm definitions; `PlayerController` retains gameplay command orchestration.
- Inventory transfers and crafting use candidate-state commits. Failed transfers leave both inventories unchanged.
- Signals announce completed state changes; direct typed references are used for local command calls.
- Item, resource, building and enemy IDs are persistent data contracts. Renaming them requires migration.

## Runtime composition

```text
main.tscn
└── GameBootstrap
    ├── WorldClock
    ├── QuestService
    ├── WorldBuilder
    │   ├── NavigationRegion3D
    │   ├── ResourceNode*
    │   ├── EnemyController*
    │   └── WorldRegistry
    ├── BuildingService
    │   ├── StaticBody3D: Campfire*
    │   ├── StaticBody3D: WoodenWall*
    │   └── StaticBody3D: StorageCrate*
    │       └── StorageContainer
    ├── PlayerController
    │   ├── PlayerMotor (RefCounted)
    │   ├── SurvivalComponent
    │   ├── InventoryService
    │   ├── CraftingService
    │   └── WeaponController (Node3D; child of Camera3D)
    └── GameHUD
        ├── TouchControls
        └── StorageOverlay

SaveManager is an autoload infrastructure adapter.
```

## Key data flows

### Gather and craft

1. PlayerController resolves the camera target and validates the interaction contract.
2. Inventory capacity is checked before a resource node is allowed to decrement its yield.
3. InventoryService commits the new stack and emits a snapshot.
4. CraftingService checks progression unlocks, ingredients and post-consumption output capacity.
5. InventoryService applies all ingredient removals and output insertion in one candidate-state commit.
6. QuestService consumes explicit gather/craft/defeat/build events; GameHUD projects the resulting state.

### Base building

1. Player selects a known BuildingCatalog ID.
2. PlayerController raycasts only against the `build_surfaces` group and updates a non-colliding green/red placement preview.
3. BuildingPlacementValidator checks bounds and a type-specific physics shape against the active world.
4. BuildingService creates a candidate through BuildingFactory, consumes exactly one matching kit, then adds the node.
5. Wooden walls and storage crates join `navigation_geometry`; a navigation rebake is requested.
6. Dismantling checks refund capacity first. A non-empty storage crate cannot be dismantled. Successful removal refunds one matching kit.

### Storage transfer

1. Player interacts with a storage crate and opens the storage overlay.
2. Store All / Take All requests an InventoryService cross-inventory transfer.
3. The destination candidate is validated for item IDs, stack limits and slot capacity.
4. Both inventories commit together or neither changes.
5. Storage contents are included in the building snapshot and restored with the crate.

### Save / load

1. GameBootstrap collects player, resource, building, clock, progression and enemy snapshots.
2. SaveContract validates schema, finite values, IDs, ranges, inventory and building data.
3. SaveManager writes a bounded JSON envelope to a temporary file and preserves the last valid primary as backup before replacement.
4. Load validates primary, then backup if needed.
5. GameBootstrap performs a read-only preflight against the active resource registry, building collision space, progression and enemy registry.
6. BuildingService prepares building candidates off-tree before replacing the live building set.
7. Other subsystems are restored after preflight; the commit is still sequential rather than a general rollback transaction.

## Navigation

The world starts with a fallback flat navigation polygon. WorldBuilder configures NavigationMesh to parse static colliders in the explicit `navigation_geometry` group. Ground, resource props and placed buildings are members of that group. Baking is asynchronous; repeated requests are coalesced while a bake is running.

This is pathfinding obstacle carving, not a complete dynamic avoidance system. Physics collision remains authoritative. Navigation bake cost and path quality still require runtime profiling with representative props/building counts.

Godot 4.7 references:
- [Using navigation meshes](https://docs.godotengine.org/en/4.7/tutorials/navigation/navigation_using_navigationmeshes.html)
- [Using NavigationObstacles](https://docs.godotengine.org/en/4.7/tutorials/navigation/navigation_using_navigationobstacles.html)
- [Using NavigationServer](https://docs.godotengine.org/en/4.7/tutorials/navigation/navigation_using_navigationservers.html)

## Persistent state and compatibility

- Save schema remains version 1; new building and enemy fields are optional or type-discriminated.
- Storage contents are bounded by the same 24-slot / per-item stack rules as player inventory.
- Enemy records have stable unique IDs, a known archetype and bounded attack cooldown.
- Resource depletion keys must match the active world registry exactly.
- Any future incompatible field change requires a schema migration, not silent coercion.

## Known remaining work

- PlayerController still owns interaction dispatch, consumables, equipment and build commands. Extract these after a stable runtime baseline; avoid broad refactoring before Windows QA.
- Save restore preflights all known data, but there is no general rollback transaction across every live subsystem.
- SaveManager now has injected write, backup-copy, rename and delete failure tests. Filesystem-specific crash durability and platform behavior still require device-level verification.
- Enemy runtime population currently contains one authored hostile_basic instance. Spawn/despawn pools and archetype catalog are not implemented.
- Dynamic navigation rebake and path-following require visual runtime validation and performance profiling.
- Final character rigs, animation, environment art, audio, localization and Android lifecycle/performance remain open.
- No Windows GUI or physical Android qualification is implied by headless CI.
