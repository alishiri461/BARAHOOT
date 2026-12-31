# Production Roadmap

## Architecture refactor

- [x] Extract world spawning from GameBootstrap into WorldBuilder
- [x] Extract HUD construction and state projection into GameHUD
- [x] Centralize stable item identifiers and per-item stack limits
- [x] Enforce strict inventory restore validation
- [x] Add candidate-state inventory transactions
- [x] Make crafting use a single atomic inventory transaction
- [x] Strengthen save schema and resource validation
- [x] Preserve last-known-good backup when primary save is invalid
- [x] Add dependency-free domain regression test entry point
- [ ] Execute Godot 4.7.2 headless parse and domain tests
- [ ] Execute Windows and Android runtime QA

## MVP implementation

- [x] Project foundation and modular gameplay services
- [x] Third-person keyboard/mouse movement, melee interaction and resource gathering
- [x] Survival stats and basic direct-pursuit enemy
- [x] Versioned JSON save/load with recoverable backup
- [x] Inventory/crafting HUD and bandage consumption
- [ ] Final character, animation, environment art, audio and localization
- [ ] Android touch controls and lifecycle validation
- [ ] Final world collision/navigation and device performance qualification

No phase is production-qualified based only on code presence. Runtime evidence must include engine/build, device, steps, logs, screenshots/video where relevant and regression results.
