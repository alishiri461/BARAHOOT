# QA Acceptance Policy

Statuses: NOT STARTED, IN PROGRESS, BLOCKED, PASS. PASS requires every acceptance criterion and reproducible evidence.

## Required evidence

Record engine version, build/commit, device and OS, renderer, test steps, expected and actual results, logs, screenshots or recordings where visual, performance measurements, and regression outcome.

Do not claim Android performance from editor or desktop results. Test physical devices representative of the target tier. Record frame time, memory, thermal behavior and sustained-session battery impact.

## Architecture and domain gates

- Inventory: invalid IDs, invalid types, negative/zero quantities, stack limits and slot limits are rejected.
- Transactions: failed craft or transfer leaves the full inventory snapshot unchanged.
- Crafting: ingredient removal and output insertion commit as one inventory mutation.
- Save: invalid schema, malformed values, unknown item IDs and invalid resource counts are rejected before player mutation.
- Recovery: corrupt primary with valid backup loads backup; failed replacement retains recoverable prior state.
- Composition: world, player and HUD instantiate without cyclic scene dependencies.
- Signals: UI reflects domain changes and does not mutate authoritative state directly.

## Status discipline

Code review or static inspection is not runtime evidence. Do not mark a runtime, export, device, visual or performance gate PASS until it has been executed on the declared target and evidence is attached.
