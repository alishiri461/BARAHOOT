# Architecture overview

## Decision
BARAHOOT starts as a modular monolith: one offline single-player Godot project with explicit gameplay boundaries.

## Runtime composition
Bootstrap / Session -> World -> Player and Gameplay Domains (Combat, Survival, Inventory, Crafting, Building, AI) -> Infrastructure (Save, Audio, Configuration).

## Dependency rules
1. UI observes state and issues commands; it does not own domain rules.
2. Player movement does not mutate inventory.
3. Crafting validates all requirements before inventory mutation.
4. World systems do not depend on UI nodes.
5. Combat uses damage contracts, not concrete actor scene types.
6. Persistence serializes validated state and does not execute gameplay rules.
7. Signals notify cross-module changes; they do not replace command APIs.

## Identity and validation
Use stable StringName IDs (for example resource_wood). Validate authored definitions at load time. Domain operations return explicit success/failure.

## Performance
Initial target is 30 FPS on an agreed mid-range Android device; 60 FPS is a stretch target. These are unmeasured targets. Profile physical hardware before setting final budgets. Consider LOD, MultiMesh, simple collision, bounded AI updates and texture budgets.
