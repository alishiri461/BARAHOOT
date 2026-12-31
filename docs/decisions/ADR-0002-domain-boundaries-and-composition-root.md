# ADR-0002: Domain boundaries and composition root

- Status: Accepted
- Date: 2026-12-31
- Context: The first playable slice combined world generation, HUD construction, save orchestration and domain behavior in one bootstrap script. Inventory and crafting mutation rules were duplicated across callers, and item identifiers were not centrally validated.
- Decision:
  1. Keep the project as a modular monolith.
  2. Make GameBootstrap the composition root only.
  3. Extract world spawning to WorldBuilder and UI rendering to GameHUD.
  4. Centralize item IDs and stack constraints in ItemCatalog.
  5. Make InventoryService the only owner of inventory mutation and provide candidate-state atomic transactions.
  6. Keep recipe definitions and craft validation in CraftingService.
  7. Keep persistence schema validation in SaveContract and file operations in SaveManager.
  8. Use direct typed references for commands and signals for notifications; do not add a global event bus dependency without a concrete cross-cutting use case.
- Consequences:
  - Domain invariants can be tested without loading the full game scene.
  - Bootstrap has fewer reasons to change.
  - Save data rejects unknown item IDs and malformed counts.
  - Additional content must register its item definition before it can enter inventory or saves.
  - The save replacement flow remains best-effort recoverable, not a filesystem-level atomic transaction.
- Alternatives rejected:
  - Microservices: no network, deployment or independent scaling requirement.
  - A large dependency-injection framework: unnecessary for a small offline Godot game.
  - A generic global event bus for every interaction: obscures ownership and makes flows harder to trace.
