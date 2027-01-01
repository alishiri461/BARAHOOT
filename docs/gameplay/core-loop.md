# Gameplay loop

Explore -> Gather -> Craft -> Survive/Fight -> Build/Store -> Progress -> Explore.

## Implemented onboarding progression

- Gather 5 wood and 3 stone to unlock the Stone Axe recipe.
- Craft the Stone Axe, then defeat the hostile creature to unlock the Campfire Kit recipe.
- Place a campfire to complete the initial onboarding chain.
- Wooden Wall and Storage Crate recipes unlock after the Stone Axe objective.
- Bandages remain available independently of the objective chain.

## Implemented base-building loop

- Craft a Campfire Kit, Wood Wall Kit or Storage Kit.
- Select a building type in the HUD; aim at valid ground and inspect the green/red preview.
- Confirm placement. Occupied positions and blocking props are rejected before kit consumption.
- Interact with a Storage Crate to open its panel. Store All and Take All are atomic inventory transfers.
- Dismantle a building to recover its matching kit. A storage crate must be empty before dismantling.

## MVP scope

- Third-person movement, camera, jump and touch controls
- One bounded open-world test region
- Wood, stone, fiber, food and water gathering
- Bounded inventory and recipe crafting
- Health, hunger and thirst
- One melee tool and one hostile archetype
- Campfire, wooden wall and storage crate
- Persistent world time, progression and save/load

Out of scope initially: multiplayer, remote services, large-scale enemy simulation, complex economy and advanced customization. Verify reference mechanics before locking detailed behavior. Do not copy proprietary source, models, textures, audio, branding or other protected content.
