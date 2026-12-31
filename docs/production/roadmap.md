# Production Roadmap

## MVP implementation status

- [x] Project foundation and modular gameplay services
- [x] Third-person keyboard/mouse movement, melee interaction, resource gathering
- [x] Survival stats and first enemy controller
- [x] Versioned JSON save/load with backup recovery (first pass)
- [x] ITEM-01 first-pass inventory/crafting HUD and bandage consumption
- [ ] Runtime qualification in Godot 4.7.2
- [ ] Android export and physical-device performance qualification

## ITEM-01 scope

- Inventory contents are shown in the HUD and refresh after gathering, crafting, using a bandage, and loading a save.
- Crafting buttons expose the three existing recipes and disable when ingredients or output capacity are unavailable.
- Bandages restore up to 35 health and are consumed only when health is below maximum.
- Keyboard shortcuts remain available: 1/2/3 craft, 4 use bandage.

The axe and campfire remain inventory items only. Equipping tools and placing buildables are not included in ITEM-01.
