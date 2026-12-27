# Project Echo Research Station — Pass 18

## Chapter location
A sealed underground facility reached through the WARD 13 basement after Adam plays Elias Venn's final recording.

## Layout added
1. Reinforced service tunnel connecting the basement evidence room to the station.
2. Security entrance and access authorization point.
3. Alpha laboratory with experiment terminal and containment canisters.
4. Beta observation laboratory with experiment terminal and observation glass.
5. Server room and backup power relay.
6. Containment chamber housing the Echo core.
7. Emergency escape tunnel and surface hatch.

## Play sequence
1. Use Elias's recording to authorize entry.
2. Interact with the Alpha terminal.
3. Interact with the Beta terminal.
4. Restore backup power at the central relay.
5. Shut down the Echo core.
6. Follow the escape tunnel and interact with the surface hatch.

## Story revelations
- Alpha: the Echo changes the emotional meaning attached to memories; it does not simply erase them.
- Beta: Dr. Nadir ordered a restart, while Elias sabotaged the primary feed.
- Core shutdown: Adam stops Project Echo and receives Maya's radio message.

## Persistence
Checkpoint schema version 5 stores:
- research_station_entered
- research_log_alpha_found
- research_log_beta_found
- research_backup_power_restored
- research_core_disabled
- research_station_complete
- research_escape_complete

Versions 1–4 remain accepted with defaults for the new fields.

## Validation status
Source-level review only. No Godot executable was available for parser/runtime testing. The pass must still be opened in Godot 4.8 and tested for collision/navigation, scene readability, touch interaction, save/load behavior, Android performance, and export.
