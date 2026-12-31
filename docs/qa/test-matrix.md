# QA test matrix

Runtime status for all rows: **NOT RUN** until evidence is attached.

| ID | Area | Test | Expected result | Evidence |
|---|---|---|---|---|
| SAVE-001 | Save | Save valid player/inventory/survival/resource state | F5 reports GAME SAVED; JSON file exists | Log + file |
| SAVE-002 | Load | Change player position and inventory, then F9 | Previously saved state restored | Before/after capture |
| SAVE-003 | Restart | Save, close game, relaunch | Last valid state restored | Video + log |
| SAVE-004 | Backup | Save twice, corrupt primary JSON, load | Backup restored and warning emitted | Corrupt fixture + log |
| SAVE-005 | Invalid data | Invalid schema or out-of-range stat values | Payload rejected without partial player mutation | Test log |
| SAVE-006 | Resource state | Gather a node, save, restart/load | Gathered count remains depleted | Before/after capture |
| SAVE-007 | Inventory | Save at stack/slot limits and reload | Counts and capacity remain valid | Test log |
| SAVE-008 | Failure path | Simulate unwritable save directory / failed rename | Error reported; previous backup retained | Error log |
| CORE-001 | Movement | Walk in four directions | Direction and movement stable | Video |
| CORE-002 | Survival | Wait and receive enemy damage | Stats decrease and death triggers | Video + log |
| CORE-003 | Combat | Hit enemy in camera ray | Enemy health decreases and enemy can be defeated | Video |
| CORE-004 | Crafting | Gather ingredients and press recipe key | Ingredients consumed and output appears | Video |
| AND-001 | Android | Touch movement and action controls | All core actions usable on touch | Device video |
| PERF-001 | Android | Profile 10-minute session | No critical frame-time/memory regression | Profiler capture |
