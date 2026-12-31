# BARAHOOT | برهوت

A third-person, offline survival game for Android, built with **Godot 4.7.2** and **GDScript**.

> در جهانی که همه‌چیز مرده است، زنده‌ماندن آغاز ماجراست.

## Project status

**Foundation scaffold — gameplay production has not yet been qualified.**

This repository establishes the Godot project, initial playable movement sandbox, module boundaries, data contracts, QA expectations, and production roadmap. It is not a completed game and does not yet contain the full survival, combat, crafting, AI, building, or save/load systems.

## Product direction

- Platform: Android first
- Engine: Godot 4.7.2
- Language: GDScript
- Mode: single-player, offline (initial release)
- Camera: rotatable third-person
- Architecture: modular monolith
- Initial hardware target: mid-range Android devices
- Asset policy: use assets with verified commercial-use licenses; retain attribution and license records where required.

## Open the project

1. Install Godot **4.7.2**.
2. Import this repository folder by selecting `project.godot`.
3. Run the project (F6 is not required; use F5 / Project Run).
4. The current foundation scene provides a basic third-person movement sandbox.

## Controls

| Action | Keyboard |
|---|---|
| Move | WASD / Arrow keys |
| Sprint | Shift |
| Jump | Space |
| Look | Mouse |
| Release mouse | Escape |

Touch controls and Android device validation are not implemented yet.

## Repository map

```text
assets/       Licensed art, audio, materials and imported resources
data/         Data-driven item, recipe, enemy and building definitions
docs/         Architecture, gameplay, QA and production planning
scenes/       Bootstrap, world, player, enemies, resources, UI
scripts/      Core services and gameplay modules
tests/        Unit, integration and runtime QA plans
```

See [Architecture](docs/architecture/overview.md), [Roadmap](docs/production/roadmap.md), and [QA policy](docs/qa/acceptance-policy.md).

## Engineering rules

- Keep gameplay modules loosely coupled and communicate through explicit APIs/signals.
- UI renders state and issues commands; it does not own gameplay rules.
- Crafting must validate all requirements before consuming inventory.
- Save data is versioned, validated, and written atomically.
- Do not add licensed assets without recording source, license, and attribution.
- A successful import or parse is not a runtime PASS. Each feature requires reproducible evidence.
- No feature is marked production-ready without acceptance criteria and device/runtime QA.

## Current limitations

- No production character model, animations, combat, enemy AI, inventory, crafting, survival simulation, base building, or persistence.
- No touch HUD, Android export preset, store metadata, or performance qualification.
- The placeholder sandbox uses primitive geometry and is intended for engineering validation only.

## License

No project-wide license has been selected yet. Unless a license is added, all rights are reserved by default. Third-party assets remain governed by their individual licenses.
