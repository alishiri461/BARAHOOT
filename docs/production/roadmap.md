# Production roadmap

| ID | Phase | Scope | Exit evidence |
|---|---|---|---|
| ARCH-01 | Foundation | Project settings and module boundaries | Import and parse validation |
| MVP-01 | Survival loop | Third-person movement, gathering, inventory, survival, enemy and melee | Runtime walkthrough and regression |
| ITEM-01 | Crafting | Recipe UI, item use and transactional tests | Unit/integration tests |
| WORLD-01 | World | Final art, terrain, collision and navigation | Device profiling and visual QA |
| UI-01 | UX | Touch controls, inventory, crafting and pause screens | Android touch QA |
| BUILD-01 | Base building | Placement preview, collision, costs and persistence | Placement and save/load QA |
| SAVE-01 | Persistence | Versioned save, validation, atomic write and recovery | Round-trip and corruption tests |
| COMBAT-02 | Combat | Animation, hit windows, effects and enemy variety | Runtime combat QA |
| ANDROID-01 | Release | Export, performance, lifecycle and packaging | Physical-device checklist |

MVP-01 is a first-pass gameplay slice using primitive geometry. It is not a content-complete game. Character animation, polished art, full touch UX, base building, save/load, audio, balancing and Android release qualification remain open.

No feature is production-ready based only on code presence. Record engine version, device, steps, logs, screenshots/video and regression results. Never report runtime PASS without execution evidence.
