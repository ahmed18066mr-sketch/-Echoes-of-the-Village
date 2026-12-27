# Hackethics138 — Chapter 1 Update: Checkpoints & Combat Progress

Godot 4.8 project. This is an original survival-horror project, not a copy of protected Resident Evil assets, characters, maps, audio, or story.

## Added in this update
- Manual checkpoint save/load buttons in the mobile HUD.
- F5 saves and F9 loads when testing with a keyboard.
- Automatic checkpoint save on reaching the village and collecting supplies/key.
- Checkpoint stores player position, health, magazine ammo, reserve ammo, key/gate state, objective, and defeated-enemy count.
- Enemy defeat signal and remaining-threat feedback.
- Restoring an unlocked gate state when loading a checkpoint.

## Existing chapter systems
- Third-person movement and follow camera.
- Touch movement stick, look drag, fire, aim, reload, sprint, interact.
- Forest-road spawn, roadside landmarks, abandoned vehicle, village entry.
- Hollow house shells, village lane, cover props, key-locked north exit.
- Basic enemy pursuit/contact damage, ammo and healing pickups.

## Run
Extract the ZIP, import `project.godot` in Godot 4.8, and run `main.tscn`.

## Honest status
This update is code-authored but has not been runtime-tested in Godot here. It is not an APK and is not a finished game. Environment/characters still use procedural placeholder meshes. Checkpoint restores player state and gate/objective state; it does not yet persist every collected pickup or the live positions/health of individual enemies. Next milestone: full enemy state persistence, proper character animation, sound, interactive interiors, menus/settings, and Android device testing.

## Village atmosphere expansion
- Added a stone chapel landmark with a bell tower and cross silhouette.
- Added a central stone well, two market stalls, barrels, wood stacks, rubble and broken fencing.
- Added warm lantern point lights against a cool foggy environment.
- Added distance fog for a more restrained survival-horror mood.
- All new structures use procedural meshes and collision bodies; no external assets are required.

This is still a blockout/greybox-style environment pass. It has not been launched in Godot in this environment, so runtime and visual validation remain outstanding.

## Village Atmosphere Update 2
- Added five original 2048x2048 material textures: weathered stone, aged plaster, aged wood, muddy ground, and roof shingles.
- Village props, house shells, roads, and landmarks select matching texture materials by object name.
- Textures are source assets inside `assets/textures/` and can be replaced or edited.
- This remains a procedural environment build. It has not been runtime-tested in Godot 4.8 in this environment.
- ZIP size is not a quality metric; no filler files or duplicated data were added merely to inflate the archive.


## Checkpoint consistency fix (work in progress)
- Loading a checkpoint now restores the defeated-enemy count before spawning enemies.
- Enemies already defeated at the saved checkpoint are not respawned.
- The iron key pickup is not recreated after the north gate has been unlocked.
- This change has been statically inspected only; it still requires a Godot 4.8 runtime test.

## Checkpoint persistence update (2026-12-27)
- Checkpoints now store stable IDs for defeated enemies rather than relying only on a defeated count. This prevents the wrong enemies from respawning when the player defeats them in a different order.
- Collected ammo, healing, and key pickups are persisted by stable pickup IDs.
- Manual checkpoint loading rebuilds the dynamic enemy/pickup state from the loaded checkpoint and restores the north gate state.
- Version 1 checkpoints are accepted and migrated to the new version 2 data shape.
- Static source review only. Godot 4.8 is not installed in this environment, so parser/runtime validation and Android export remain pending.

## Checkpoint persistence update (2026-12-27)
- Checkpoints now store stable IDs for defeated enemies rather than relying only on a defeated count. This prevents the wrong enemies from respawning when the player defeats them in a different order.
- Collected ammo, healing, and key pickups are persisted by stable pickup IDs.
- Manual checkpoint loading rebuilds the dynamic enemy/pickup state from the loaded checkpoint and restores the north gate state.
- Version 1 checkpoints are accepted and migrated to the new version 2 data shape.
- Static source review only. Godot 4.8 is not installed in this environment, so parser/runtime validation and Android export remain pending.


## Village power-restoration objective (2026-12-27)
- Added a generator station as a new explorable landmark on the eastern side of the village.
- The chapter now requires both the old iron key and a separate generator fuse before the north gate can be powered.
- Added a distinct fuse pickup, staged objective messages, and generator-panel interaction feedback.
- Checkpoint format upgraded to version 3 and stores key/fuse possession; older version 1 and 2 saves remain accepted.
- The fuse and key are independently restored after loading, and the gate only opens after the generator is activated.
- This update is source-authored and statically reviewed; it has not been run in Godot because the engine is not installed in this environment.

## Story pass — Echoes of the Village (2026-12-27)

### Original story premise
Three nights after Maya Venn disappears, the player follows a corrupted voice message to the road beyond Blackpine Forest. Maya's final recording warns: “If you hear the church bell, don't answer it. He's listening.” The road leads to a silent village whose power system is tied to an abandoned clinic marked **WARD 13**.

### Chapter One: The Silent Village
- Opening sequence introduces the date, Maya's disappearance, Blackpine Forest, and the warning about the bell.
- On reaching the village, Maya contacts the player over a failing radio.
- The iron key carries the name Elias Venn, revealing Maya's connection to the village.
- Finding the generator fuse triggers a warning that the generator powers the old clinic.
- Restoring power reveals the clinic sign, **WARD 13**, beyond the north gate.
- Leaving the village closes Chapter One with a new radio transmission: the clinic appears to know the player's name.

### Story implementation notes
- Story beats are delivered through the existing HUD message system; no new UI dependencies were introduced.
- Story progression is stored in checkpoint data as `story_stage` (version 3 saves remain compatible because the field defaults to 0).
- The story is original and uses no Resident Evil characters, dialogue, maps, or assets.
- This is a first narrative pass. It does not yet include voice acting, cinematic camera sequences, in-world readable documents, branching dialogue, or the later hospital/research-station chapters.
- Static source review only; Godot runtime and Android export have not been tested in this environment.

## Complete story arc and finale (2026-12-27)
- Added `story/COMPLETE_STORY.md`, a complete original narrative from the opening message through the Ward 13 finale and epilogue.
- The story resolves the mystery of Maya, Elias, the Bellkeeper/Tomas, and Dr. Nadir.
- Includes three distinct endings (Dawn, The Truth, The Last Echo), an optional hidden scene, a complete chapter outline, gameplay beats, and an implementation checklist.
- This is the complete narrative design, not a claim that all later chapter environments, cutscenes, dialogue systems, or endings are already playable. Those still require implementation and Godot runtime testing.


## WARD 13 Hospital

See `HOSPITAL_UPDATE.md` for the expanded hospital layout, basement route, interaction sequence, save-state details, and validation limits.

See `GRAPHICS_MAX_PASS.md` for the latest added material sets and environmental detail pass.

## Research Station — Pass 18 (2026-12-27)
- Added a continuous passage from the WARD 13 basement evidence room into a sealed underground Project Echo research station.
- Added connected Alpha and Beta labs, an observation chamber, server racks, a backup power relay, a contained Echo core, and an emergency surface tunnel.
- Added a playable objective sequence: authorize entry with Elias's recording, retrieve both experiment logs, restore backup power, disable the Echo core, and escape through the surface hatch.
- Added checkpoint persistence for station entry, both logs, backup power, core shutdown, and escape completion. Save data is version 5; older versions 1–4 remain accepted.
- The main character remains Adam. Maya, Elias, and Dr. Nadir remain non-playable story characters.
- This pass is statically inspected and ZIP-integrity checked only. Godot 4.8 is not installed in this environment, so no engine parse/runtime test, collision test, visual screenshot, performance test, or APK export has been performed.
