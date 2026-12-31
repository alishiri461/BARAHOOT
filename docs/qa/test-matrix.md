# QA Test Matrix

All tests remain **NOT RUN** until executed in Godot 4.7.2. Code presence is not runtime evidence.

## ARCH / Domain regression

| ID | Test | Expected result | Status |
|---|---|---|---|
| ARCH-001 | Run domain regression script | All inventory, transaction, crafting and save-contract checks pass | NOT RUN |
| ARCH-002 | Instantiate main scene | Composition root creates one world, player and HUD without parser/runtime errors | NOT RUN |
| ARCH-003 | Call WorldBuilder.build twice | Second call is rejected without duplicate world entities | NOT RUN |
| ARCH-004 | Load save after HUD binds | HUD inventory and crafting observers remain connected after service replacement | NOT RUN |
| DOM-001 | Add unknown item or exceed stack limit | Inventory rejects mutation and preserves state | NOT RUN |
| DOM-002 | Restore fractional, negative or unknown item counts | Restore rejects snapshot without replacing live state | NOT RUN |
| DOM-003 | Fail an inventory transaction | Inventory snapshot remains equivalent in content | NOT RUN |
| DOM-004 | Craft with sufficient ingredients | Ingredients and output are committed in one inventory change | NOT RUN |
| DOM-005 | Craft when output stack is full | Craft is rejected and ingredients remain unchanged | NOT RUN |

## SAVE-01

| ID | Test | Expected result | Status |
|---|---|---|---|
| SAVE-001 | Save a new game | Versioned JSON save is created | NOT RUN |
| SAVE-002 | Restart with a valid save | Player, inventory, survival stats, resources and campfires restore | NOT RUN |
| SAVE-003 | Corrupt primary save with valid backup | Backup is loaded | NOT RUN |
| SAVE-004 | Invalid player position/stat data | Restore is rejected without applying invalid state | NOT RUN |
| SAVE-005 | Save with unknown inventory ID or invalid resource count | Save is rejected before writing | NOT RUN |
| SAVE-006 | Fail temporary-file replacement | Previous valid save remains recoverable | NOT RUN |
| SAVE-007 | Select START NEW RUN | Temporary, primary and backup save files are removed before scene reload | NOT RUN |
| SAVE-008 | Save deletion fails | Scene does not reload and the HUD reports restart failure | NOT RUN |
| SAVE-009 | Load building array with unknown type, invalid transform or overlapping placements | Save contract rejects the entire payload | NOT RUN |
| SAVE-010 | Load older schema-v1 save without world_time/progression/enemies | Defaults remain active and load succeeds | NOT RUN |
| SAVE-011 | Save/reload damaged or defeated enemy | Enemy health, position and defeated state restore without respawn | NOT RUN |

## ITEM / BUILDING

| ID | Test | Expected result | Status |
|---|---|---|---|
| ITEM-001 | Gather wood, stone and fiber | Inventory HUD updates with correct quantities | NOT RUN |
| ITEM-002 | Craft stone axe with sufficient materials | Ingredients are removed and one axe is added | NOT RUN |
| ITEM-003 | Craft campfire kit with sufficient materials | Ingredients are removed and one kit is added | NOT RUN |
| ITEM-004 | Craft bandage with 3 fiber | Fiber is consumed and one bandage is added | NOT RUN |
| ITEM-005 | Eat dates / drink water | Correct survival values are restored and one item is consumed | NOT RUN |
| ITEM-006 | Place campfire on clear ground | One kit is consumed and a campfire appears | NOT RUN |
| ITEM-007 | Place campfire while aiming at resource / enemy / blocked area | Placement is rejected and inventory is unchanged | NOT RUN |
| ITEM-008 | Place beyond building limit | Placement is rejected and inventory is unchanged | NOT RUN |
| ITEM-009 | Save and reload placed campfires | Building transforms and count are restored | NOT RUN |
| ITEM-010 | Equip and unequip Stone Axe | Tool placeholder appears/disappears and state is reflected in HUD | NOT RUN |
| ITEM-011 | Gather wood with Stone Axe equipped | One extra wood is granted without violating stack capacity | NOT RUN |
| ITEM-012 | Attack enemy with Stone Axe equipped | Melee damage modifier is applied once per valid attack | NOT RUN |
| ITEM-013 | Dismantle targeted campfire | Only targeted campfire in range is removed; no refund | NOT RUN |
| ITEM-014 | Place campfire on clear ground | Ground surface is ignored; props and other buildings block placement | NOT RUN |

## CORE / Gameplay

| ID | Test | Expected result | Status |
|---|---|---|---|
| CORE-001 | Move in four directions | Player moves relative to facing/camera basis as designed | NOT RUN |
| CORE-002 | Sprint and jump | Movement and jump remain responsive | NOT RUN |
| CORE-003 | Mouse look and recapture | Camera pitch is clamped and mouse can be recaptured | NOT RUN |
| CORE-004 | Enemy pursuit and melee | Enemy pursues within range and takes melee damage | NOT RUN |
| CORE-005 | Enemy navigation with a valid map | Agent follows a valid path and uses direct fallback when no path is ready | NOT RUN |
| CORE-006 | Reduce health to zero | Player input is disabled and death overlay is displayed | NOT RUN |
| CORE-007 | Restore a dead player snapshot | Death overlay is displayed immediately after load | NOT RUN |
| CORE-008 | Select START NEW RUN | A clean scene starts with full default survival stats and empty inventory | NOT RUN |

## PROGRESSION / TIME / PAUSE

| ID | Test | Expected result | Status |
|---|---|---|---|
| PROG-001 | Start a new run | First objective is Gather 5 wood | NOT RUN |
| PROG-002 | Gather wood and stone targets | Objective advances at each threshold | NOT RUN |
| PROG-003 | Craft axe, defeat enemy and place campfire | Onboarding chain reaches complete state | NOT RUN |
| PROG-004 | Save/reload progression | Current step and counters restore | NOT RUN |
| PROG-005 | Gather 5 wood and 3 stone | Stone Axe recipe unlocks; it remains unavailable before both thresholds | NOT RUN |
| PROG-006 | Defeat hostile creature | Campfire Kit recipe unlocks; it remains unavailable before defeat | NOT RUN |
| TIME-001 | Advance clock across midnight | Day/time labels roll over correctly | NOT RUN |
| TIME-002 | Pause and resume | Gameplay and clock stop while paused | NOT RUN |
| TIME-003 | Save/reload | Elapsed world time restores | NOT RUN |

## Android touch input

| ID | Test | Expected result | Status |
|---|---|---|---|
| AND-001 | Export and launch Android build | App launches without startup errors | NOT RUN |
| AND-002 | Drag left virtual stick | Player moves in the expected direction and stops on release | NOT RUN |
| AND-003 | Drag right look area | Camera yaw/pitch respond and pitch remains clamped | NOT RUN |
| AND-004 | Hold RUN while moving | Sprint speed is applied and returns to walk speed on release | NOT RUN |
| AND-005 | Tap JMP / USE / ATK | Corresponding action fires once per tap | NOT RUN |
| AND-006 | Use movement and action fingers simultaneously | Multitouch remains functional without input cancellation | NOT RUN |
| AND-007 | Open pause overlay | HUD remains interactive while gameplay is frozen | NOT RUN |
| AND-008 | Rotate, pause/resume and background the app | Input and session lifecycle recover without stuck controls | NOT RUN |

## Platform and performance

| ID | Test | Expected result | Status |
|---|---|---|---|
| PERF-001 | 10-minute mid-tier Android session | No critical frame-time or stability regression | NOT RUN |
| PERF-002 | Record sustained frame time and memory | Measurements meet the agreed device budget | NOT RUN |
| WIN-001 | Launch and play Windows build | Keyboard/mouse controls and HUD remain functional | NOT RUN |
