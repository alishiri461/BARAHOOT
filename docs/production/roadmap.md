# Production roadmap

| ID | Phase | Scope | Exit evidence |
|---|---|---|---|
| ARCH-01 | Foundation | Project settings and module boundaries | Import and parse validation |
| MVP-01 | Survival loop | Third-person movement, gathering, inventory, survival, enemy and melee | Runtime walkthrough and regression |
| SAVE-01 | Persistence | Versioned JSON save, validation, temporary write, backup recovery | Round-trip, invalid-file and interrupted-write tests |
| ITEM-01 | Crafting | Recipe UI, item use and transactional tests | Unit/integration tests |
| WORLD-01 | World | Final art, terrain, collision and navigation | Device profiling and visual QA |
| UI-01 | UX | Touch controls, inventory, crafting and pause screens | Android touch QA |
| BUILD-01 | Base building | Placement preview, collision, costs and persistence | Placement and save/load QA |
| COMBAT-02 | Combat | Animation, hit windows, effects and enemy variety | Runtime combat QA |
| ANDROID-01 | Release | Export, performance, lifecycle and packaging | Physical-device checklist |

SAVE-01 now has a first-pass persistence implementation for player transform, inventory, survival stats and gathered-resource depletion. Runtime and failure-injection qualification remain pending.

No feature is production-ready based only on code presence. Record engine version, device, steps, logs, screenshots/video and regression results. Never report runtime PASS without execution evidence.
