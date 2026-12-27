# WARD 13 Hospital — Expanded Playable Area

This update expands the hospital blockout into a connected, explorable clinical complex and fixes the broken function declaration that previously prevented the main script from being valid GDScript.

## Main floor
- Exterior approach, entrance steps, WARD 13 signage, reception counter and nurse station.
- Two patient wings with six beds, bedside lockers, monitors and privacy curtains.
- Imaging / diagnostic room, examination room, medicine cabinets and operating theatre.
- Archive counter, four shelving bays and patient-file props.
- Rear basement access with a framed doorway.

## Basement
- A traversable corridor continues beyond the main building.
- A separate records / research room contains a desk, tape recorder, evidence board, server racks, storage and emergency lighting.
- The basement is physically built into the level rather than represented only by a door interaction.

## Interaction sequence
1. Restore generator power and pass through the north gate.
2. Search reception to obtain the access-card authorization.
3. Interact with the archive counter to read Maya Venn's patient file and learn the basement authorization code.
4. Interact with the basement door to unlock the passage.
5. Walk down the basement corridor to the tape recorder and interact with it to hear Elias Venn's warning.
6. The objective updates to leave WARD 13 and follow the forest route.

Hospital progress (reception authorization, archive read, basement unlock and recording heard) is stored in the checkpoint JSON. Older version-4 checkpoints remain loadable; missing new fields default safely to false.

## Validation limits
- The archive ZIP was regenerated and integrity-tested after editing.
- Static checks confirmed balanced delimiters and the corrected function declarations.
- Godot 4.8 is not installed in this environment. The scene has not been launched, so runtime behavior, collision feel, lighting and Android performance still need to be tested in Godot on the target device.
- This is a Godot project update, not an APK.
