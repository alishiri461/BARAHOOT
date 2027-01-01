# Player & Combat Qualification Matrix

## Status policy

PASS requires reproducible evidence on the declared target. Static inspection and headless tests do not qualify GUI input, visual animation, hand contact or performance. NOT RUN means no target evidence is attached.

## Automated baseline

| ID | Scenario | Acceptance | Status |
|---|---|---|---|
| WPN-UNIT-01 | WeaponCatalog IDs and definitions | Pistol/AKM definitions exist, positive damage/range/cooldown, magazine/reserve values valid | PASS — CI run 53174375797 (151 assertions, 0 failures) |
| WPN-UNIT-02 | Equip | Unknown IDs rejected; known IDs initialize configured ammo | PASS — CI run 53174375797 (151 assertions, 0 failures) |
| WPN-UNIT-03 | Fire gate | Empty magazine, cooldown and reload block fire | PASS — CI run 53174375797 (151 assertions, 0 failures) |
| WPN-UNIT-04 | Hitscan | First valid damage receiver on camera ray receives configured damage | PASS — CI run 53174375797 (151 assertions, 0 failures) |
| WPN-UNIT-05 | Reload | Transfers only missing rounds, bounded by reserve and magazine capacity | PASS — CI run 53174375797 (151 assertions, 0 failures) |
| WPN-UNIT-06 | Persistence | Unknown IDs, invalid integer values, magazine overflow and reserve overflow rejected | PASS — CI run 53174375797 (151 assertions, 0 failures) |
| WPN-UNIT-07 | Regression | Existing domain and physics suite remains green | PASS — CI run 53174375797 (151 assertions, 0 failures) |

Verified automated evidence: Godot 4.7.2 workflow run 53174375797 on commit 7de539742699435808d3863276e8f89a977532d5; import/parse PASS, main-scene smoke PASS, 151 assertions PASS, 0 failed, no leak diagnostics. This evidence does not qualify GUI or visual gates.\n\n## Windows GUI — Keyboard / Mouse

| ID | Scenario | Steps | Expected | Status |
|---|---|---|---|---|
| WIN-PLR-01 | Four-direction movement | WASD separately and diagonally | Correct world-relative movement; no axis inversion | NOT RUN |
| WIN-PLR-02 | Walk / Sprint | Move, hold/release Shift | Speed transition and input release are stable | NOT RUN |
| WIN-PLR-03 | Jump | Press/release Space on ground and in air | One grounded jump; no repeated airborne jump | NOT RUN |
| WIN-PLR-04 | Mouse look | Move mouse horizontally/vertically; press ESC then click | Yaw/pitch responsive, pitch clamped, capture toggles | NOT RUN |
| WIN-PLR-05 | Movement regression | Move and look while weapon holstered/equipped/aiming | No camera-axis, movement or input regression | NOT RUN |
| WIN-COM-01 | Equip Pistol | Press 5 and use HUD equip | Pistol visible, ammo 12/48 | NOT RUN |
| WIN-COM-02 | Equip AKM | Press 6 and use HUD equip | AKM visible, ammo 30/120 | NOT RUN |
| WIN-COM-03 | Aim | Hold RMB then release | FOV and weapon presentation transition in/out; no stuck aim | NOT RUN |
| WIN-COM-04 | Fire | LMB single click and hold; test target at near/far range | One shot per valid fire interval; ammo decrements; hit/miss is correct | NOT RUN |
| WIN-COM-05 | Empty magazine | Fire until zero | Further shots rejected; ammo never negative | NOT RUN |
| WIN-COM-06 | Reload | Press R with partial/empty magazine and reserve | Reload duration correct; exact transfer; no overfill | NOT RUN |
| WIN-COM-07 | Reload interruption | Attempt fire/aim/equip during reload | Defined state policy enforced; no duplicated ammo | NOT RUN |
| WIN-COM-08 | Save/load | Save with each weapon and partial ammo, restart/load | Weapon ID, magazine and reserve round-trip exactly | NOT RUN |
| WIN-COM-09 | Hit reaction | Receive damage while moving/aiming | Brief reaction recovers; movement and camera remain controllable | NOT RUN |

## Visual animation qualification — requires final character assets

| ID | View | Required checks | Status |
|---|---|---|---|
| VIS-01 | Front | Idle/walk/jog/sprint; both hands; pistol muzzle orientation; no mesh intersection | BLOCKED — no humanoid rig/hand bones |
| VIS-02 | Side | Walk/run/strafe/jump; Pistol grip; AKM shoulder/foregrip; weapon axis | BLOCKED — no humanoid rig/hand bones |
| VIS-03 | Rear | Locomotion transitions; shoulder alignment; weapon stock and barrel orientation | BLOCKED — no humanoid rig/hand bones |
| VIS-04 | Pistol aim/fire/reload | Right-hand grip, left-hand support, recoil and reload timing | BLOCKED — no authored animations |
| VIS-05 | AKM aim/fire/reload | Right-hand grip, left-hand foregrip, stock contact, muzzle and reload timing | BLOCKED — no authored animations |
| VIS-06 | Hit reaction | Torso/upper-body reaction, blend-in/out, locomotion interruption/recovery | BLOCKED — no authored hit-reaction clips |

## Evidence template

For each GUI/visual test record: test ID; exact commit SHA; Godot 4.7.2; Windows version/build; GPU/renderer; input device; initial scene/save; numbered steps; expected and actual result; pass/fail; screenshot/video filename; Output log; regression notes; defect ID if failed.

## Release gate

Player & Combat cannot be Production Qualified while any WIN test is NOT RUN, any visual test is BLOCKED/NOT RUN, or automated CI is failing. The procedural camera weapon meshes are functional engineering placeholders, not evidence of final third-person weapon alignment or animation.