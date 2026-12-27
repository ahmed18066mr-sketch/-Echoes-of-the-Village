# CORE GAMEPLAY LOOP — COMPLETION PASS

## Implemented loop
1. Arrival and village objective: reach the village and search for the iron key.
2. Exploration and combat: defeat threats, collect the key and fuse.
3. Restore generator power using both required items; north gate unlocks.
4. Escape through the gate to complete Chapter One and reveal WARD 13.
5. Hospital progression: obtain access card, inspect patient file, unlock basement, hear Elias’s recording.
6. Research station progression: enter with recording authorization, collect both logs, restore relay, disable Echo core, escape to surface.
7. Progression state, inventory, objective and player stats are serialized in the checkpoint; defeated enemies and collected pickups are restored.

## Completion hardening in this pass
- Reviewed the objective transitions and checkpoint serialization/loading paths in `scripts/main.gd`.
- Confirmed the project has explicit terminal states for Chapter One and Chapter Two, and saves at each progression interaction.
- Confirmed the HUD exposes objective text, interaction, save/load, and end-screen feedback.

## Validation status
Static source review only. Godot is not installed in this environment, so the project could not be imported, launched, or play-tested. Therefore this is a code/content completion pass, **not a verified playable release**. The main remaining acceptance check for this task is a full in-engine playthrough from the opening road through the research-station surface escape, including checkpoint reload at intermediate stages.
