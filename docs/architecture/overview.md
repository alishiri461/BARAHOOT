# BARAHOOT Architecture

## Architectural style

BARAHOOT is an offline, single-player Godot application implemented as a modular monolith. The architecture is organized around explicit domain boundaries and a composition root. It is not split into network services: there is no remote backend, multiplayer authority or independent deployment requirement.

## Runtime layers

| Layer | Responsibilities | Current implementation |
|---|---|---|
| Composition / Application | Build the session, wire dependencies, coordinate save/load | scripts/core/game_bootstrap.gd |
| Domain | Item identity, numeric guards, inventory invariants, crafting rules, survival rules, enemy behavior and resource-node rules | scripts/core/numeric_validation.gd, scripts/items, scripts/inventory, scripts/crafting, scripts/survival, scripts/ai, scripts/world/resource_node.gd |
| Presentation | HUD rendering and player commands; no authoritative gameplay rules | scripts/ui/game_hud.gd |
| World composition | Spawn world entities and register stable runtime identities | scripts/world/world_builder.gd, world_registry.gd |
| Infrastructure | Save file serialization, validation, backup and recovery | scripts/save |
| Scene composition | Authored node hierarchy and visual/collision resources | scenes |

## Dependency direction

- Presentation may call application-facing player/crafting commands and observe domain signals.
- Domain services do not reference HUD nodes, scene paths or file APIs.
- World composition creates domain entities; domain entities do not instantiate the HUD.
- Save infrastructure serializes validated snapshots and does not decide gameplay outcomes.
- The composition root is the only module that wires the world, player, HUD and save lifecycle.
- Stable item and resource identifiers are data contracts; changing them requires a save migration.

## Runtime composition

```text
main.tscn
  └─ GameBootstrap (composition root)
      ├─ WorldClock
      ├─ QuestService (session-owned)
      ├─ WorldBuilder
      │   ├─ ResourceNode*
      │   ├─ EnemyController*
      │   └─ WorldRegistry
      ├─ PlayerController
      │   ├─ SurvivalComponent
      │   ├─ InventoryService
      │   └─ CraftingService -> InventoryService
      ├─ BuildingService
      └─ GameHUD -> observes PlayerController services
      SaveManager (autoload / infrastructure)
```

## Key data flows

### Gather
1. PlayerController raycasts from the active camera.
2. It accepts only nodes in the interactables group.
3. It preflights inventory capacity for the resource yield.
4. ResourceNode decrements its remaining yield and returns a result.
5. InventoryService validates and commits the addition, then emits changed.
6. GameHUD refreshes from the inventory snapshot.

### Craft
1. CraftingService resolves a known recipe.
2. It validates ingredients and output capacity against the post-consumption candidate state.
3. InventoryService applies all removals and output insertion to a copied candidate.
4. A single commit replaces live state and emits one change signal.
5. CraftingService emits crafted; HUD reports the result.

### Save / load
1. Composition root requests a snapshot from the player and resource nodes.
2. SaveContract validates finite transforms, known item IDs, bounded stacks/stats and resource counts. NumericValidation accepts only finite integral values for integer fields, then restore normalizes them to int.
3. SaveManager writes a bounded JSON envelope to a temporary file.
4. A previously valid primary save is copied to backup before replacement.
5. On read, primary is validated; backup is tried only if primary is invalid.
6. A read-only preflight validates the full payload against active resource keys, building bounds, world-clock/progression contracts and the complete stable enemy-ID set.
7. Only after preflight succeeds are player and world snapshots applied; the HUD refreshes after the restore sequence completes.

## State and identity

- Item IDs are stable lowercase strings defined in ItemCatalog.
- Resource node keys are stable per world layout and are persisted as a depletion map.
- Inventory capacity is 24 distinct item stacks. Each item has an item-specific maximum stack.
- Save schema version is explicit. Any incompatible field or ID change must introduce a migration before changing the schema version.

## Error handling

Domain operations return bool or structured results for expected rejection. Invalid authored configuration and invariant violations emit errors. UI displays user-actionable failures without swallowing runtime errors. Persistence errors are logged and do not report success.

## Performance and platform constraints

The target is a mid-range Android device using GL Compatibility. This is a target, not a measured result. Keep world entities bounded, avoid per-frame allocations where practical, profile sustained frame time and memory on physical hardware; touch controls exist but still require physical-device QA.

## Known non-goals / remaining work

- No multiplayer or server authority.
- Final character animation/equipment presentation and expanded building placement are not implemented.
- NavigationAgent3D follows an initial flat navigation polygon; props/buildings are not carved out and obstacle avoidance is incomplete.
- Touch controls are implemented in scripts/ui; Android physical-device QA remains pending.
- Audio, localization pipeline and final asset streaming strategy remain open.
- No runtime qualification is implied by code review or repository changes.


## Architecture review update — 2027-01-01

The current code also has these explicit limitations:
- PlayerController is a gameplay facade but still combines movement, camera, interaction, crafting, consumables, equipment and building commands. Extract these responsibilities after a stable runtime QA baseline.
- BuildingService currently combines placement policy, physics overlap queries, inventory kit consumption and campfire node construction. Split definitions, validation, inventory transaction and scene factory before adding walls/storage.
- Enemy persistence now accepts a bounded collection of unique stable IDs and the implemented hostile_basic archetype. Runtime preflight matches the saved set to the authored world before applying entity state; additional archetypes and dynamic spawn/despawn remain open.
- Session restore now preflights resources, buildings, clock, progression and enemy identities before mutation. Commit is still sequential, so future modules with fallible restore operations need prepared candidates or rollback.
- Domain tests cover valid primary save, backup recovery and clear-save behavior; injected filesystem failures, full scene interactions, physics placement and Android lifecycle remain untested.
