# QA Test Matrix

All tests remain **NOT RUN** until executed in the target Godot runtime. No runtime or Android export evidence is implied by this document.

## SAVE-01

| ID | Test | Expected result | Status |
|---|---|---|---|
| SAVE-001 | Save a new game | Versioned save is created | NOT RUN |
| SAVE-002 | Restart with a valid save | Player, inventory, survival stats and resource depletion restore | NOT RUN |
| SAVE-003 | Corrupt primary save with valid backup | Backup is loaded | NOT RUN |
| SAVE-004 | Invalid player position/stat data | Restore is rejected without applying invalid state | NOT RUN |

## ITEM-01

| ID | Test | Expected result | Status |
|---|---|---|---|
| ITEM-001 | Gather wood, stone and fiber | Inventory HUD updates with correct quantities | NOT RUN |
| ITEM-002 | Craft stone axe with sufficient materials | Ingredients are removed and one axe is added | NOT RUN |
| ITEM-003 | Craft campfire kit with sufficient materials | Ingredients are removed and one kit is added | NOT RUN |
| ITEM-004 | Craft bandage with 3 fiber | Fiber is consumed and one bandage is added | NOT RUN |
| ITEM-005 | Attempt crafting without ingredients | Craft action is unavailable or rejected; inventory unchanged | NOT RUN |
| ITEM-006 | Use bandage below maximum health | One bandage is consumed and health increases by up to 35 | NOT RUN |
| ITEM-007 | Use bandage at maximum health or with none | Action is disabled/rejected and inventory unchanged | NOT RUN |
| ITEM-008 | Load save after crafting/using item | Inventory HUD and available craft actions reflect restored state | NOT RUN |

## CORE

| ID | Test | Expected result | Status |
|---|---|---|---|
| CORE-001 | Move in four directions | Player moves relative to facing/camera basis as designed | NOT RUN |
| CORE-002 | Sprint and jump | Movement and jump remain responsive | NOT RUN |
| CORE-003 | Mouse look and recapture | Camera pitch is clamped and mouse can be recaptured | NOT RUN |
| CORE-004 | Enemy pursuit and melee | Enemy pursues within range and takes melee damage | NOT RUN |

## Platform and performance

| ID | Test | Expected result | Status |
|---|---|---|---|
| AND-001 | Export and launch Android build | App launches and touch controls are usable | NOT RUN |
| PERF-001 | 10-minute mid-tier Android session | No critical frame-time or stability regression | NOT RUN |
