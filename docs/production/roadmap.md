# Production Roadmap

## Architecture and engineering quality

- [x] Extract world spawning from GameBootstrap into WorldBuilder
- [x] Extract HUD construction and state projection into GameHUD
- [x] Centralize stable item identifiers and per-item stack limits
- [x] Enforce strict inventory restore validation
- [x] Add candidate-state inventory transactions
- [x] Make crafting use a single atomic inventory transaction
- [x] Strengthen save schema and resource validation
- [x] Preserve last-known-good backup when primary save is valid
- [x] Add dependency-free domain regression test entry point
- [x] Add Godot 4.7.2 headless parse and main-scene smoke CI; clean domain/leak result still pending
- [ ] Execute Windows and Android runtime QA

## MVP gameplay implementation

- [x] Project foundation and modular gameplay services
- [x] Third-person keyboard/mouse movement, melee interaction and resource gathering
- [x] Survival stats and basic direct-pursuit enemy
- [x] Versioned JSON save/load with recoverable backup
- [x] Inventory/crafting HUD, bandage, food and water consumption
- [x] Multitouch virtual movement, camera-look and action controls (device QA pending)
- [x] Death overlay and explicit clean-run restart flow
- [x] NavigationAgent3D path-following integration with direct-pursuit fallback
- [x] Initial food/water resource gathering and consumption loop
- [x] Limited campfire placement, overlap validation and transform persistence
- [x] Stone axe equip state, placeholder visual and gameplay modifiers
- [ ] Prop-aware NavigationMesh baking and obstacle avoidance
- [ ] Persist enemy attack cooldown, AI target and loot/drop state
- [x] Targeted campfire dismantling (no material refund)
- [x] Five-step event-driven onboarding progression
- [x] Persistent in-game clock and pause/resume menu
- [x] Persist enemy position, health and defeated state
- [ ] Expanded base-building pieces, placement previews and dismantling refunds
- [x] Recipe unlock gates tied to gather/defeat milestones
- [ ] Progression rewards and additional quests
- [ ] Final character, animation, environment art, audio and localization
- [ ] Android lifecycle validation and device performance qualification
- [ ] Release signing, export presets and release checklist

The initial navigation polygon covers the flat open-world play area. It does not yet carve resource props or other obstacles out of the navigation mesh. Campfire is the only implemented building type and is a functional placeholder, not a complete base-building system. The stone axe visual is a primitive placeholder, not a production character rig attachment.

No phase is production-qualified based only on code presence. Runtime evidence must include engine/build, device, steps, logs, screenshots/video where relevant and regression results.
