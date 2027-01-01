# QA Test Matrix

## Latest automated evidence

Godot 4.7.2 workflow [53113826775](https://github.com/alishiri461/BARAHOOT/actions/runs/53113826775), commit `2ecd7804c3832daff06d27cf001defab6d6461b4`:
- Import / parse: PASS
- Main-scene startup smoke: PASS
- Domain and headless physics integration: 130 passed, 0 failed
- ObjectDB / resource leak checks: no warnings

PASS means the exact automated assertion ran in that workflow. PARTIAL means only part of the acceptance scenario was automated. NOT RUN means no evidence exists yet.

## Architecture / domain regression

| ID | Test | Status |
|---|---|---|
| ARCH-001 | Run domain regression suite | PASS |
| ARCH-002 | Instantiate main scene without parser/runtime errors | PASS (headless smoke) |
| ARCH-003 | Call WorldBuilder.build twice and verify no duplicate entities | NOT RUN |
| ARCH-004 | Load save after HUD binds and verify all observers remain connected | NOT RUN |
| DOM-001 | Unknown item IDs, stack limits and inventory bounds | PASS |
| DOM-002 | Fractional, negative and unknown item counts | PASS |
| DOM-003 | Failed inventory transaction leaves live state unchanged | PASS |
| DOM-004 | Crafting commits ingredients and output atomically | PASS |
| DOM-005 | Output stack overflow rejects crafting without consuming ingredients | PASS |
| DOM-006 | Cross-inventory transfer rejects overflow and preserves both inventories | PASS |
| DOM-007 | Storage deposit, snapshot restore and withdrawal | PASS |
| DOM-008 | Survival snapshot and food/water stat restoration | PASS |
| PLR-001 | Player scene creates and wires PlayerInteractor through the composition root | PASS (headless integration) |
| PLR-002 | Bandage use validates health/inventory and applies healing with one-item debit | PASS (headless integration) |
| PLR-003 | Dried dates and water apply configured survival effects and consume inventory | PASS (headless integration) |
| PLR-004 | Dead player cannot consume food or water | PASS (headless integration) |

## Save / restore

| ID | Test | Status |
|---|---|---|
| SAVE-001 | Save a valid payload to the primary slot | PASS |
| SAVE-002 | Full session save/reload including player, resources, buildings, storage, progression and enemies | PARTIAL |
| SAVE-003 | Corrupt primary with valid backup and recover backup | PASS |
| SAVE-004 | Reject invalid player transforms/stats before restore | PARTIAL |
| SAVE-005 | Reject invalid item IDs, stack counts and resource counts | PASS |
| SAVE-006 | Inject temporary-write, backup-copy and rename failures; previous valid save remains recoverable | PASS |
| SAVE-007 | Clear temporary, primary and backup files | PASS |
| SAVE-008 | Inject primary-save deletion failure and verify save slot remains recoverable | PASS (filesystem adapter) |
| SAVE-009 | Reject unknown, out-of-bounds, overlapping building data and invalid storage contents | PASS |
| SAVE-010 | Load minimal schema-v1 payload without optional world fields | PARTIAL |
| SAVE-011 | Restore actual EnemyController health, position, death and attack cooldown | PARTIAL |
| SAVE-012 | Prove invalid session preflight leaves every live subsystem unchanged | NOT RUN |

## Building / inventory

| ID | Test | Status |
|---|---|---|
| BUILD-001 | Place Campfire on clear ground and consume exactly one kit | PASS |
| BUILD-002 | Reject placement overlapping an existing building | PASS |
| BUILD-003 | Place Wooden Wall and Storage Crate | PASS |
| BUILD-004 | Restore multiple building candidates and persisted storage contents | PASS |
| BUILD-005 | Prevent dismantling a non-empty Storage Crate | PASS |
| BUILD-006 | Dismantle Wooden Wall and refund its kit | PASS |
| BUILD-007 | Withdraw storage contents, dismantle empty crate and refund its kit | PASS |
| BUILD-008 | Preview validity colors and placement ray behavior in GUI | NOT RUN |
| BUILD-009 | Building cap and collision against every resource/enemy/prop class | PARTIAL |
| BUILD-010 | Dismantle Campfire and verify refund | NOT RUN |
| BUILD-011 | Craft and unlock all base-building recipes in a live session | PARTIAL |
| BUILD-012 | Verify storage UI interactions and focus on Windows/Android | NOT RUN |

## Navigation / enemy

| ID | Test | Status |
|---|---|---|
| NAV-001 | Bake navigation from explicit static-collider geometry at startup | PARTIAL (startup smoke only) |
| NAV-002 | Re-bake after placing/removing buildings and verify path routing around walls | NOT RUN |
| NAV-003 | Measure bake duration and path quality at building cap | NOT RUN |
| ENEMY-001 | Validate unique enemy IDs, archetype and cooldown bounds in save contract | PASS |
| ENEMY-002 | Actual EnemyController attack cooldown restore and death/loot behavior | PASS (domain runtime) |
| ENEMY-003 | Enemy pursuit around placed walls and props | NOT RUN |
| ENEMY-004 | Multiple enemy runtime spawn/despawn and persistence | NOT RUN |
| ENEMY-005 | Enemy Line of Sight: clear target, blocked by static geometry, reacquire after blocker removal | PASS (headless physics integration) |
| ENEMY-006 | Archetype-keyed loot lookup, unknown archetype fallback and defensive-copy isolation | PASS (headless domain regression) |

## Windows GUI

| ID | Test | Status |
|---|---|---|
| WIN-001 | Movement, sprint, jump and mouse look | NOT RUN |
| WIN-002 | Gather, craft, equip, consume and melee combat | NOT RUN |
| WIN-003 | Building selection, preview, rotation by facing, placement and dismantle | NOT RUN |
| WIN-004 | Storage panel, Store All / Take All and non-empty dismantle guard | NOT RUN |
| WIN-005 | Save/load, pause/resume and new-run restart | NOT RUN |

## Android device

| ID | Test | Status |
|---|---|---|
| AND-001 | Export and launch Android build | NOT RUN |
| AND-002 | Virtual joystick, camera look and simultaneous multitouch | NOT RUN |
| AND-003 | Touch crafting, building preview/placement and storage | NOT RUN |
| AND-004 | Pause/resume, rotation and background/foreground lifecycle | NOT RUN |
| AND-005 | 10-minute sustained session, FPS, memory and thermal behavior | NOT RUN |

## Release / performance

| ID | Test | Status |
|---|---|---|
| PERF-001 | Sustained frame-time and memory budget on target Android device | NOT RUN |
| PERF-002 | Navigation rebake cost with representative world geometry | NOT RUN |
| REL-001 | Android export preset, signing and release package validation | NOT RUN |
