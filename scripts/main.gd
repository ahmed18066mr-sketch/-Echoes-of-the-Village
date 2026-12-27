extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const PICKUP_SCRIPT = preload("res://scripts/pickup.gd")
const HUD_SCRIPT = preload("res://scripts/hud.gd")

var player: CharacterBody3D
var hud: Control
var exit_unlocked := false
var has_iron_key := false
var has_generator_fuse := false
var generator_position := Vector3(21.0, 0.0, -1.0)
var exit_gate: StaticBody3D
var enemies_remaining := 0
var objective_text := "Follow the forest road to reach the village."
const SAVE_PATH := "user://chapter1_checkpoint.json"
var defeated_enemies := 0
var total_enemies := 0
var village_textures := {}
var defeated_enemy_ids: Array[int] = []
var collected_pickup_ids: Array[String] = []
var enemy_nodes: Dictionary = {}
var pickup_nodes: Dictionary = {}
var intro_story_played := false
var story_stage := 0
var hospital_entered := false
var hospital_records_found := false
var hospital_basement_unlocked := false
var hospital_finale_seen := false
var hospital_archive_read := false
var hospital_recording_heard := false
var research_station_entered := false
var research_log_alpha_found := false
var research_log_beta_found := false
var research_backup_power_restored := false
var research_core_disabled := false
var research_station_complete := false
var research_escape_complete := false
var chapter_one_complete := false
var research_horror_clock := 0.0

func _ready() -> void:
    _load_village_textures()
    _build_environment()
    _build_level()
    _add_global_visual_pass()
    _add_final_detail_pass()
    _add_world_surface_detail()
    _add_environment_art_pass()
    _add_architecture_and_road_pass()
    _add_research_horror_pass()
    player = CharacterBody3D.new()
    player.name = "Player"
    player.set_script(PLAYER_SCRIPT)
    add_child(player)
    player.add_to_group("player")
    player.global_position = Vector3(0, 0.2, 62)
    player.health_changed.connect(_on_health_changed)
    player.ammo_changed.connect(_on_ammo_changed)
    player.message.connect(_show_message)
    _load_checkpoint(false)

    # Rebuild only enemies that were not defeated before the saved checkpoint.
    # The checkpoint is loaded above, so defeated_enemies is already restored here.
    var enemy_positions := [
        Vector3(-8, 0.2, -4),
        Vector3(7, 0.2, -7),
        Vector3(0, 0.2, -15),
        Vector3(13, 0.2, 5)
    ]
    total_enemies = enemy_positions.size()
    enemies_remaining = total_enemies - defeated_enemy_ids.size()
    defeated_enemies = defeated_enemy_ids.size()
    for i in range(total_enemies):
        if not defeated_enemy_ids.has(i):
            _spawn_enemy(enemy_positions[i], i)

    _spawn_pickup("ammo", Vector3(-5, 0.35, 5), 12, "ammo_west")
    _spawn_pickup("ammo", Vector3(10, 0.35, -1), 12, "ammo_east")
    _spawn_pickup("herb", Vector3(5, 0.35, 9), 30, "herb_square")
    if not has_iron_key:
        _spawn_pickup("key", Vector3(-11, 0.35, -12), 1, "iron_key")
    if not has_generator_fuse:
        _spawn_pickup("fuse", Vector3(20.0, 0.35, -7.0), 1, "generator_fuse")

    hud = Control.new()
    hud.set_script(HUD_SCRIPT)
    hud.name = "HUD"
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(hud)
    hud.fire_pressed.connect(player.shoot)
    hud.reload_pressed.connect(player.reload_weapon)
    hud.aim_changed.connect(player.set_aiming)
    hud.sprint_changed.connect(player.set_sprinting)
    hud.interact_pressed.connect(_try_interact)
    hud.joystick_changed.connect(player.set_move_input)
    hud.look_dragged.connect(player.add_look_input)
    hud.save_pressed.connect(_save_checkpoint)
    hud.load_pressed.connect(_load_checkpoint.bind(true))
    hud.update_status(player.health, player.ammo, player.reserve_ammo, objective_text)
    _play_intro_story()


func _play_intro_story() -> void:
    if intro_story_played or story_stage > 0:
        return
    intro_story_played = true
    # Brief playable opening: establish the night approach, then return control to the player.
    var opening_camera: Camera3D = player.camera if player and "camera" in player else null
    if opening_camera:
        opening_camera.current = false
    var opening_rig := Node3D.new()
    opening_rig.name = "OpeningCinematicRig"
    add_child(opening_rig)
    var opening_camera_node := Camera3D.new()
    opening_camera_node.fov = 58.0
    opening_rig.add_child(opening_camera_node)
    opening_camera_node.current = true
    opening_rig.global_position = Vector3(0, 3.2, 70)
    opening_camera_node.look_at(Vector3(0, 1.1, 48), Vector3.UP)
    _show_message("PROJECT NIGHTFALL — ALDERA, 2029")
    await get_tree().create_timer(2.2).timeout
    if not is_inside_tree():
        return
    opening_rig.queue_free()
    if opening_camera and is_instance_valid(opening_camera):
        opening_camera.current = true
    _show_message("ECHOES OF THE VILLAGE")
    await get_tree().create_timer(3.0).timeout
    _show_message("CHAPTER ONE — THE SILENT VILLAGE")
    await get_tree().create_timer(3.0).timeout
    _show_message("October 17. Three nights since Maya Venn vanished.")
    await get_tree().create_timer(3.0).timeout
    _show_message("A final voice message led you to the road beyond Blackpine Forest.")
    await get_tree().create_timer(3.0).timeout
    _show_message("MAYA (recording): If you hear the church bell, don't answer it. He's listening.")
    await get_tree().create_timer(3.0).timeout
    _show_message("The road ends here. Find a way through the village.")



func _load_village_textures() -> void:
    village_textures = {
        "stone": load("res://assets/textures/weathered_stone.png"),
        "plaster": load("res://assets/textures/cracked_village_plaster.png"),
        "wood": load("res://assets/textures/aged_wood.png"),
        "mud": load("res://assets/textures/mud_ground.png"),
        "roof": load("res://assets/textures/roof_shingles.png"),
        "stone_normal": load("res://assets/textures/weathered_stone_normal.png"),
        "plaster_normal": load("res://assets/textures/cracked_village_plaster_normal.png"),
        "wood_normal": load("res://assets/textures/aged_wood_normal.png"),
        "mud_normal": load("res://assets/textures/mud_ground_normal.png"),
        "roof_normal": load("res://assets/textures/roof_shingles_normal.png"),
        "hospital_tile": load("res://assets/textures/hospital_ceramic_tile.png"),
        "hospital_tile_normal": load("res://assets/textures/hospital_ceramic_tile_normal.png"),
        "hospital_concrete": load("res://assets/textures/hospital_painted_concrete.png"),
        "hospital_concrete_normal": load("res://assets/textures/hospital_painted_concrete_normal.png"),
        "rust_metal": load("res://assets/textures/oxidized_metal.png"),
        "rust_metal_normal": load("res://assets/textures/oxidized_metal_normal.png"),
        "floor_concrete": load("res://assets/textures/aged_floor_concrete.png"),
        "floor_concrete_normal": load("res://assets/textures/aged_floor_concrete_normal.png"),
        "rubber": load("res://assets/textures/dark_rubber.png"),
        "rubber_normal": load("res://assets/textures/dark_rubber_normal.png"),
        "hospital_tile_roughness": load("res://assets/textures/hospital_ceramic_tile_roughness.png"),
        "hospital_concrete_roughness": load("res://assets/textures/hospital_painted_concrete_roughness.png"),
        "rust_metal_roughness": load("res://assets/textures/oxidized_metal_roughness.png"),
        "floor_concrete_roughness": load("res://assets/textures/aged_floor_concrete_roughness.png"),
        "rubber_roughness": load("res://assets/textures/dark_rubber_roughness.png")
    }

func _material_for_object(object_name: String, color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    material.metallic = 0.0
    material.metallic_specular = 0.28
    var key := ""
    var n := object_name.to_lower()
    if n.contains("roof") or n.contains("shingle"):
        key = "roof"
    elif n.contains("wood") or n.contains("stall") or n.contains("fence") or n.contains("beam") or n.contains("post") or n.contains("crate") or n.contains("cart") or n.contains("barrel"):
        key = "wood"
    elif n.contains("ground") or n.contains("path") or n.contains("road") or n.contains("dirt"):
        key = "mud"
    elif n.contains("chapel") or n.contains("stone") or n.contains("well") or n.contains("rubble") or n.contains("wall"):
        key = "stone"
    elif n.contains("house") or n.contains("building") or n.contains("lintel"):
        key = "plaster"
    if n.contains("hospital") or n.contains("ward") or n.contains("surgery") or n.contains("patient") or n.contains("archive") or n.contains("imaging") or n.contains("basement") or n.contains("nurses") or n.contains("reception"):
        if n.contains("floor") or n.contains("tile") or n.contains("grout"):
            key = "hospital_tile"
        elif n.contains("metal") or n.contains("frame") or n.contains("rack") or n.contains("rail") or n.contains("lamp") or n.contains("generator"):
            key = "rust_metal"
        elif n.contains("rubber") or n.contains("mat") or n.contains("mattress") or n.contains("pillow"):
            key = "rubber"
        else:
            key = "hospital_concrete"
    elif n.contains("ambulance") or n.contains("server") or n.contains("scanner"):
        key = "rust_metal"
    if key != "" and village_textures.has(key):
        material.albedo_texture = village_textures[key]
        var normal_key := key + "_normal"
        if village_textures.has(normal_key):
            material.normal_enabled = true
            material.normal_texture = village_textures[normal_key]
            material.normal_scale = 0.42
        material.uv1_scale = Vector3(2.2, 2.2, 2.2)
        var roughness_key := key + "_roughness"
        if village_textures.has(roughness_key):
            material.roughness_texture = village_textures[roughness_key]
        material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    if n.contains("metal") or n.contains("generator") or n.contains("surgery") or n.contains("scanner") or n.contains("server"):
        material.metallic = 0.48
        material.roughness = 0.42
    elif n.contains("glass") or n.contains("monitor") or n.contains("screen"):
        material.roughness = 0.24
    return material

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.018, 0.025, 0.032)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.24, 0.29, 0.34)
    env.ambient_light_energy = 0.52
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.glow_enabled = true
    env.glow_intensity = 0.38
    env.glow_strength = 0.55
    env.glow_bloom = 0.08
    env.adjustment_enabled = true
    env.adjustment_brightness = 0.96
    env.adjustment_contrast = 1.12
    env.adjustment_saturation = 0.82
    env.fog_enabled = true
    env.fog_light_color = Color(0.19, 0.23, 0.27)
    env.fog_density = 0.009
    world.environment = env
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-38, -28, 0)
    sun.light_color = Color(0.70, 0.77, 0.82)
    sun.light_energy = 0.34
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 75.0
    add_child(sun)


func _add_global_visual_pass() -> void:
    # Cold pools of light along the road and around the village create a consistent horror mood.
    for p in [Vector3(-3.4, 3.4, 49), Vector3(-3.4, 3.4, 34), Vector3(-8, 3.0, 2), Vector3(8, 3.0, 2)]:
        var road_light := OmniLight3D.new()
        road_light.position = p
        road_light.light_color = Color(0.48, 0.62, 0.72)
        road_light.light_energy = 0.34
        road_light.omni_range = 8.5
        road_light.shadow_enabled = false
        add_child(road_light)

    # Hospital ceiling fixtures: desaturated clinical light with red emergency accents.
    for p in [Vector3(-8.5, 6.8, -51), Vector3(8.5, 6.8, -51), Vector3(-8.5, 6.8, -62), Vector3(8.5, 6.8, -62), Vector3(0, 6.8, -70)]:
        var clinical := OmniLight3D.new()
        clinical.position = p
        clinical.light_color = Color(0.63, 0.78, 0.78)
        clinical.light_energy = 0.48
        clinical.omni_range = 10.0
        clinical.shadow_enabled = false
        add_child(clinical)
    for p in [Vector3(-10.8, 2.7, -52), Vector3(10.8, 2.7, -58), Vector3(0, 3.0, -77), Vector3(-6, 2.8, -88), Vector3(6, 2.8, -88)]:
        var warning := OmniLight3D.new()
        warning.position = p
        warning.light_color = Color(1.0, 0.12, 0.075)
        warning.light_energy = 0.34
        warning.omni_range = 7.0
        warning.shadow_enabled = false
        add_child(warning)

    # Small practical lights make the key landmarks readable without heavy real-time shadows.
    for p in [Vector3(-15, 3.1, -18), Vector3(15, 3.1, -13), Vector3(0, 2.8, -4)]:
        var practical := OmniLight3D.new()
        practical.position = p
        practical.light_color = Color(0.88, 0.55, 0.30)
        practical.light_energy = 0.38
        practical.omni_range = 7.5
        practical.shadow_enabled = false
        add_child(practical)

func _visual_box(n: String, pos: Vector3, size: Vector3, color: Color, roughness: float = 0.82, metallic: float = 0.0, emission: Color = Color.BLACK) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = n
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = metallic
    if emission != Color.BLACK:
        mat.emission_enabled = true
        mat.emission = emission
        mat.emission_energy_multiplier = 1.15
    mesh_instance.material_override = mat
    mesh_instance.position = pos
    add_child(mesh_instance)
    return mesh_instance

func _add_final_detail_pass() -> void:
    # Hospital ceiling panels and clinical luminous diffusers.
    for z in [-50.0, -57.0, -64.0, -71.0]:
        for x in [-8.5, 0.0, 8.5]:
            _visual_box("HospitalCeilingPanel", Vector3(x, 7.88, z), Vector3(4.6, 0.06, 1.35), Color(0.20, 0.23, 0.22))
            _visual_box("HospitalFluorescentDiffuser", Vector3(x, 7.82, z), Vector3(3.7, 0.035, 0.72), Color(0.65, 0.77, 0.72), 0.3, 0.0, Color(0.35, 0.55, 0.48))
    # Detailed surgical light heads and articulated arms.
    for x in [-0.7, 0.7]:
        _visual_box("SurgeryLampArm", Vector3(x, 5.45, -62.0), Vector3(0.12, 1.3, 0.12), Color(0.23, 0.27, 0.27), 0.34, 0.65)
        var lamp := MeshInstance3D.new()
        var cyl := CylinderMesh.new()
        cyl.top_radius = 0.72
        cyl.bottom_radius = 0.82
        cyl.height = 0.16
        lamp.mesh = cyl
        lamp.position = Vector3(x, 4.72, -62.0)
        var lm := StandardMaterial3D.new()
        lm.albedo_color = Color(0.72, 0.78, 0.72)
        lm.roughness = 0.28
        lm.emission_enabled = true
        lm.emission = Color(0.42, 0.55, 0.48)
        lm.emission_energy_multiplier = 0.8
        lamp.material_override = lm
        add_child(lamp)
    # Individual bedside monitor screens and status LEDs.
    for side in [-1.0, 1.0]:
        for i in range(3):
            var bx := side * 9.0
            var bz := -53.5 - float(i) * 6.4
            _visual_box("BedsideMonitorScreen", Vector3(bx, 2.02, bz - 1.40), Vector3(0.62, 0.44, 0.035), Color(0.025, 0.07, 0.075), 0.22, 0.1, Color(0.02, 0.32, 0.29))
            _visual_box("MonitorStatusLED", Vector3(bx + 0.26, 1.78, bz - 1.42), Vector3(0.06, 0.045, 0.025), Color(0.12, 0.8, 0.46), 0.2, 0.0, Color(0.1, 0.7, 0.32))
    # Hospital wall guards, tiled floor grout and wet reflective patches.
    for x in [-11.48, 11.48]:
        for z in [-49.0, -58.0, -67.0]:
            _visual_box("HospitalWallGuard", Vector3(x, 0.72, z), Vector3(0.08, 0.16, 5.2), Color(0.22, 0.27, 0.26), 0.5, 0.25)
    for z in range(-71, -47, 2):
        _visual_box("HospitalFloorGrout", Vector3(0, 0.125, float(z)), Vector3(23.2, 0.012, 0.025), Color(0.075, 0.085, 0.082))
    for x in range(-11, 12, 2):
        _visual_box("HospitalFloorGrout", Vector3(float(x), 0.126, -59.0), Vector3(0.025, 0.012, 24.8), Color(0.075, 0.085, 0.082))
    for p in [Vector3(-4.5, 0.135, -54.0), Vector3(5.2, 0.135, -63.0), Vector3(-1.8, 0.135, -76.0), Vector3(2.2, 0.135, -89.0)]:
        _visual_box("WetFloorPatch", p, Vector3(2.0, 0.012, 0.75), Color(0.10, 0.15, 0.16), 0.12, 0.32)
    # Warm window glow and damp forest-road patches.
    for p in [Vector3(-18.9, 3.5, -8.0), Vector3(18.9, 4.0, -13.0), Vector3(-19.9, 3.0, 12.0), Vector3(20.9, 3.3, 12.0)]:
        _visual_box("VillageWindowGlow", p, Vector3(0.055, 1.15, 1.45), Color(0.38, 0.25, 0.13), 0.3, 0.0, Color(0.22, 0.11, 0.035))
    for p in [Vector3(-2.8, 0.07, 47.0), Vector3(2.1, 0.07, 39.0), Vector3(-1.2, 0.07, 31.0)]:
        _visual_box("ForestRoadWetPatch", p, Vector3(1.8, 0.015, 0.85), Color(0.11, 0.14, 0.14), 0.16, 0.22)

func _add_world_surface_detail() -> void:
    # Dense but low-cost environmental dressing: cable trays, service pipes and fixtures.
    for z in [-51.0, -59.0, -67.0, -75.0]:
        _visual_box("HospitalCableTray", Vector3(0, 7.35, z), Vector3(20.0, 0.12, 0.42), Color(0.12, 0.15, 0.15), 0.48, 0.55)
        for x in [-9.0, -4.5, 0.0, 4.5, 9.0]:
            _visual_box("CableTrayBracket", Vector3(x, 7.12, z), Vector3(0.10, 0.38, 0.10), Color(0.18, 0.20, 0.19), 0.5, 0.5)
    # Wall-mounted service conduits and junction boxes.
    for side in [-1.0, 1.0]:
        for z in [-52.0, -61.0, -70.0]:
            _visual_box("HospitalVerticalConduit", Vector3(side * 11.35, 2.1, z), Vector3(0.09, 3.8, 0.09), Color(0.13, 0.17, 0.16), 0.5, 0.45)
            _visual_box("HospitalJunctionBox", Vector3(side * 11.20, 2.6, z - 1.1), Vector3(0.22, 0.48, 0.42), Color(0.20, 0.23, 0.21), 0.55, 0.35)
            _visual_box("JunctionStatusLight", Vector3(side * 11.06, 2.72, z - 1.1), Vector3(0.025, 0.08, 0.08), Color(0.65, 0.10, 0.07), 0.25, 0.0, Color(0.75, 0.035, 0.02))
    # Bed casters, bed rails and small equipment details.
    for side in [-1.0, 1.0]:
        for i in range(3):
            var bx := side * 9.0
            var bz := -53.5 - float(i) * 6.4
            for dx in [-1.65, 1.65]:
                for dz in [-0.55, 0.55]:
                    _visual_box("BedCaster", Vector3(bx + dx, 0.28, bz + dz), Vector3(0.18, 0.18, 0.18), Color(0.055, 0.065, 0.065), 0.3, 0.55)
            _visual_box("BedSideRail", Vector3(bx, 1.12, bz - 0.73), Vector3(3.1, 0.08, 0.08), Color(0.35, 0.39, 0.37), 0.35, 0.65)
            _visual_box("BedFootPanel", Vector3(bx, 1.10, bz + 0.82), Vector3(1.0, 0.42, 0.08), Color(0.28, 0.32, 0.30), 0.42, 0.35)
    # Emergency direction panels and room plaques add scale and readable landmarks.
    for z in [-50.0, -58.0, -66.0, -74.0]:
        _visual_box("WardDirectionPlaque", Vector3(-11.48, 3.25, z), Vector3(0.06, 0.48, 1.65), Color(0.08, 0.18, 0.17), 0.42, 0.15, Color(0.015, 0.09, 0.07))
        _visual_box("WardPlaqueStrip", Vector3(-11.43, 3.25, z), Vector3(0.025, 0.055, 1.2), Color(0.55, 0.62, 0.54), 0.35, 0.0, Color(0.14, 0.18, 0.12))
    # Ceiling air vents, each assembled from a frame and narrow slats.
    for z in [-54.0, -65.0, -73.0]:
        _visual_box("CeilingVentFrame", Vector3(8.0, 7.55, z), Vector3(1.65, 0.08, 0.95), Color(0.13, 0.16, 0.16), 0.5, 0.55)
        for i in range(5):
            _visual_box("CeilingVentSlat", Vector3(8.0, 7.61, z - 0.34 + float(i) * 0.17), Vector3(1.35, 0.035, 0.045), Color(0.36, 0.40, 0.38), 0.38, 0.62)
    # Forest floor clutter: scattered stones, broken branches and damp leaf-like slabs.
    for i in range(22):
        var x := sin(float(i) * 12.73) * 5.6
        var z := 48.0 - float(i) * 3.2
        var debris := _visual_box("ForestGroundDebris", Vector3(x, 0.10, z), Vector3(0.28 + float(i % 3) * 0.12, 0.08, 0.48), Color(0.13, 0.15, 0.12), 0.96)
        debris.rotation_degrees.y = float(i * 29 % 170)
    # Broken timber and extra roof/wall trim in the village.
    for p in [Vector3(-18.5, 0.16, -3.0), Vector3(19.0, 0.12, 7.0), Vector3(-19.0, 0.12, 16.0), Vector3(16.5, 0.12, -18.0)]:
        var plank := _visual_box("VillageBrokenPlank", p, Vector3(1.7, 0.10, 0.22), Color(0.20, 0.13, 0.08), 0.92)
        plank.rotation_degrees.y = 27.0
    # Subtle practical accent lights, with no real-time shadows for mobile performance.
    for p in [Vector3(-11.1, 2.7, -55.0), Vector3(11.1, 2.7, -64.0), Vector3(0.0, 2.6, -91.0)]:
        var accent := OmniLight3D.new()
        accent.position = p
        accent.light_color = Color(0.72, 0.16, 0.10)
        accent.light_energy = 0.22
        accent.omni_range = 4.2
        accent.shadow_enabled = false
        add_child(accent)


func _add_environment_art_pass() -> void:
    # Silhouette dressing along the forest approach: low-cost mesh props, no extra physics bodies.
    for i in range(18):
        var side := -1.0 if i % 2 == 0 else 1.0
        var z := 52.0 - float(i) * 5.4
        var x := side * (6.8 + float(i % 4) * 1.35)
        var trunk := MeshInstance3D.new()
        var trunk_mesh := CylinderMesh.new()
        trunk_mesh.top_radius = 0.16
        trunk_mesh.bottom_radius = 0.27
        trunk_mesh.height = 4.8 + float(i % 3) * 0.8
        trunk.mesh = trunk_mesh
        trunk.position = Vector3(x, trunk_mesh.height * 0.5, z)
        var bark := StandardMaterial3D.new()
        bark.albedo_color = Color(0.105, 0.085, 0.065)
        bark.roughness = 1.0
        trunk.material_override = bark
        add_child(trunk)
        for j in range(3):
            var crown := MeshInstance3D.new()
            var crown_mesh := SphereMesh.new()
            crown_mesh.radius = 1.15 + float((i + j) % 3) * 0.28
            crown_mesh.height = crown_mesh.radius * 1.5
            crown.mesh = crown_mesh
            crown.position = Vector3(x + sin(float(i * 3 + j)) * 0.65, 3.5 + float(j) * 0.85, z)
            var leaves := StandardMaterial3D.new()
            leaves.albedo_color = [Color(0.045, 0.075, 0.055), Color(0.065, 0.09, 0.06), Color(0.08, 0.085, 0.055)][(i + j) % 3]
            leaves.roughness = 1.0
            crown.material_override = leaves
            add_child(crown)

    # Roadside timber posts and broken wire create a more enclosed approach to the village.
    for side in [-1.0, 1.0]:
        for i in range(6):
            var z := 44.0 - float(i) * 7.2
            var x := side * 5.9
            _visual_box("RoadsideFencePost", Vector3(x, 0.85, z), Vector3(0.18, 1.7, 0.18), Color(0.16, 0.12, 0.085), 0.96)
            if i < 5:
                _visual_box("RoadsideFenceRail", Vector3(x, 0.72, z - 3.6), Vector3(0.12, 0.12, 7.0), Color(0.12, 0.095, 0.07), 0.98)

    # Hospital hazard bands and equipment labels add contrast and readable visual language.
    for z in [-51.0, -63.0, -75.0, -87.0]:
        _visual_box("HazardStripePanel", Vector3(-11.39, 0.42, z), Vector3(0.035, 0.42, 2.1), Color(0.62, 0.34, 0.08), 0.72)
        for j in range(5):
            _visual_box("HazardStripeMark", Vector3(-11.365, 0.42, z - 0.82 + float(j) * 0.41), Vector3(0.018, 0.42, 0.17), Color(0.055, 0.06, 0.055), 0.8)
    for p in [Vector3(-10.9, 2.1, -57.0), Vector3(10.9, 2.1, -69.0), Vector3(-10.9, 2.1, -82.0)]:
        _visual_box("MedicalWallPanel", p, Vector3(0.06, 0.72, 1.35), Color(0.22, 0.27, 0.25), 0.62, 0.18)
        _visual_box("MedicalPanelDisplay", p + Vector3(-0.04, 0.12, 0), Vector3(0.025, 0.24, 0.72), Color(0.025, 0.075, 0.075), 0.2, 0.05, Color(0.015, 0.22, 0.20))

    # Small debris clusters around the village edges; intentionally avoid the walkable center path.
    for i in range(24):
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := side * (19.5 + float(i % 3) * 1.2)
        var z := -18.0 + float(i) * 1.65
        var stone := MeshInstance3D.new()
        var rock := SphereMesh.new()
        rock.radius = 0.22 + float(i % 4) * 0.07
        rock.height = rock.radius * 0.72
        stone.mesh = rock
        stone.position = Vector3(x, 0.13, z)
        stone.rotation_degrees = Vector3(float(i * 11 % 35), float(i * 37 % 180), float(i * 7 % 28))
        var rock_mat := StandardMaterial3D.new()
        rock_mat.albedo_color = Color(0.16, 0.17, 0.15)
        rock_mat.roughness = 1.0
        stone.material_override = rock_mat
        add_child(stone)

    # Soft, restrained blue-green practical pools in the forest; shadows disabled for mobile.
    for p in [Vector3(-6.2, 2.7, 42.0), Vector3(6.2, 2.7, 26.0), Vector3(-6.2, 2.7, 10.0)]:
        var pool := OmniLight3D.new()
        pool.position = p
        pool.light_color = Color(0.27, 0.43, 0.42)
        pool.light_energy = 0.20
        pool.omni_range = 5.5
        pool.shadow_enabled = false
        add_child(pool)


func _add_architecture_and_road_pass() -> void:
    # Main approach road: layered shoulders, wheel ruts and irregular compacted-earth patches.
    for side in [-1.0, 1.0]:
        _visual_box("RoadRaisedShoulder", Vector3(side * 4.55, 0.015, 42.5), Vector3(1.0, 0.09, 43.0), Color(0.16, 0.155, 0.13), 0.98)
        _visual_box("RoadDrainageEdge", Vector3(side * 5.45, 0.035, 42.5), Vector3(0.16, 0.10, 43.0), Color(0.105, 0.11, 0.095), 1.0)
    for z in range(25, 62, 5):
        var offset := sin(float(z) * 0.31) * 0.65
        _visual_box("RoadWheelRut", Vector3(-1.75 + offset, 0.055, float(z)), Vector3(0.42, 0.018, 3.4), Color(0.17, 0.145, 0.115), 1.0)
        _visual_box("RoadWheelRut", Vector3(1.75 + offset, 0.056, float(z) - 1.2), Vector3(0.38, 0.018, 3.0), Color(0.17, 0.145, 0.115), 1.0)
    # Village lane paving: worn stone borders and staggered inset slabs.
    for side in [-1.0, 1.0]:
        _visual_box("VillageLaneCurb", Vector3(side * 4.75, 0.045, -2.0), Vector3(0.32, 0.18, 38.0), Color(0.25, 0.245, 0.21), 0.94)
        for i in range(13):
            var z := -20.0 + float(i) * 2.9
            _visual_box("LaneEdgeStone", Vector3(side * 4.75, 0.15, z), Vector3(0.36, 0.22, 1.05), Color(0.29, 0.28, 0.24), 0.96)
    for i in range(28):
        var z := -19.0 + float(i) * 1.28
        var x := sin(float(i) * 1.73) * 2.65
        var slab := _visual_box("UnevenVillagePaving", Vector3(x, 0.055, z), Vector3(0.9 + float(i % 3) * 0.22, 0.035, 0.72), Color(0.23, 0.225, 0.19), 0.98)
        slab.rotation_degrees.y = float((i * 17) % 19) - 9.0
    # Muddy verges and scattered gravel soften the hard rectangular terrain edges.
    for i in range(42):
        var z := 59.0 - float(i) * 1.85
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := side * (5.8 + float(i % 4) * 0.72)
        var gravel := MeshInstance3D.new()
        var gm := SphereMesh.new()
        gm.radius = 0.12 + float(i % 3) * 0.055
        gm.height = gm.radius * 0.55
        gravel.mesh = gm
        gravel.position = Vector3(x, 0.045, z)
        var gmat := StandardMaterial3D.new()
        gmat.albedo_color = [Color(0.24, 0.23, 0.19), Color(0.16, 0.17, 0.14), Color(0.29, 0.27, 0.22)][i % 3]
        gmat.roughness = 1.0
        gravel.material_override = gmat
        add_child(gravel)
    # House facade treatment: foundation courses, corner quoins, timber framing and layered roofs.
    _detail_house_facade(Vector3(-15, 0, -8), Vector3(8, 6, 9))
    _detail_house_facade(Vector3(14, 0, -13), Vector3(9, 7, 10))
    _detail_house_facade(Vector3(-16, 0, 12), Vector3(8, 5, 8))
    _detail_house_facade(Vector3(17, 0, 12), Vector3(8, 6, 8))
    # Chapel masonry courses and roof edge definition.
    for y in [0.48, 0.82, 1.16]:
        _visual_box("ChapelMasonryCourse", Vector3(-15, y, -10.0), Vector3(10.7, 0.10, 0.12), Color(0.22, 0.21, 0.18), 0.98)
    for side in [-1.0, 1.0]:
        _visual_box("ChapelRoofEave", Vector3(-15 + side * 5.95, 6.12, -18), Vector3(0.22, 0.22, 15.2), Color(0.075, 0.07, 0.065), 0.92)
    # Broken paving, weeds and drainage grates around the village square.
    for p in [Vector3(-10, 0.06, -1), Vector3(10, 0.06, -7), Vector3(-6, 0.06, 11), Vector3(7, 0.06, -17)]:
        _visual_box("SquareDrainGrate", p, Vector3(1.15, 0.035, 0.48), Color(0.075, 0.085, 0.08), 0.62, 0.45)
        for j in range(5):
            _visual_box("DrainGrateSlot", p + Vector3(-0.42 + float(j) * 0.21, 0.025, 0), Vector3(0.045, 0.018, 0.38), Color(0.025, 0.03, 0.028), 0.5, 0.35)

func _detail_house_facade(pos: Vector3, size: Vector3) -> void:
    var front := pos.z + size.z * 0.5
    var half := size.x * 0.5
    # Stone plinth and dark damp band at ground level.
    _visual_box("HouseStoneFoundation", pos + Vector3(0, 0.28, size.z * 0.5), Vector3(size.x + 0.18, 0.48, 0.22), Color(0.19, 0.18, 0.15), 0.98)
    _visual_box("HouseFacadeTimberHeader", pos + Vector3(0, size.y - 0.62, size.z * 0.5 + 0.24), Vector3(size.x + 0.25, 0.20, 0.16), Color(0.13, 0.095, 0.065), 0.96)
    for side in [-1.0, 1.0]:
        _visual_box("HouseCornerTimber", Vector3(pos.x + side * (half - 0.38), size.y * 0.5, front + 0.24), Vector3(0.20, size.y - 0.35, 0.16), Color(0.15, 0.105, 0.07), 0.96)
        _visual_box("HouseWindowFrame", Vector3(pos.x + side * (half * 0.60), size.y * 0.64, front + 0.31), Vector3(1.38, 1.14, 0.12), Color(0.12, 0.085, 0.06), 0.92)
        _visual_box("HouseWindowSill", Vector3(pos.x + side * (half * 0.60), size.y * 0.64 - 0.62, front + 0.40), Vector3(1.62, 0.14, 0.28), Color(0.22, 0.18, 0.13), 0.92)
    # Roof fascia and overlapping shingle strips.
    _visual_box("HouseRoofFasciaFront", Vector3(pos.x, size.y + 0.28, front + 0.36), Vector3(size.x + 1.0, 0.28, 0.18), Color(0.075, 0.07, 0.06), 0.94)
    for row in range(3):
        _visual_box("RoofShingleRow", Vector3(pos.x, size.y + 0.53 + float(row) * 0.045, pos.z + size.z * 0.5 - 1.1 - float(row) * 0.85), Vector3(size.x + 0.72, 0.055, 0.12), Color(0.105 + float(row) * 0.008, 0.09, 0.078), 0.94)
    # A recessed dark door and heavy timber surround make entrances read clearly.
    _visual_box("HouseDoorJambL", Vector3(pos.x - 1.22, size.y * 0.43, front + 0.30), Vector3(0.16, size.y * 0.86, 0.18), Color(0.12, 0.08, 0.055), 0.95)
    _visual_box("HouseDoorJambR", Vector3(pos.x + 1.22, size.y * 0.43, front + 0.30), Vector3(0.16, size.y * 0.86, 0.18), Color(0.12, 0.08, 0.055), 0.95)
    _visual_box("HouseDoorThreshold", Vector3(pos.x, 0.13, front + 0.39), Vector3(2.65, 0.18, 0.38), Color(0.24, 0.22, 0.18), 0.98)

func _build_level() -> void:
    # Extend the terrain southward so the player begins well outside the village.
    _box("Ground", Vector3(0, -0.6, 10), Vector3(70, 1.2, 170), Color(0.16, 0.17, 0.15))
    _box("NorthForestSubgrade", Vector3(0, -0.72, -112), Vector3(70, 1.2, 95), Color(0.10, 0.12, 0.11))
    _build_forest_approach()
    # Original village blockout: buildings frame a central route.
    _building(Vector3(-15, 0, -8), Vector3(8, 6, 9), Color(0.28, 0.22, 0.17))
    _building(Vector3(14, 0, -13), Vector3(9, 7, 10), Color(0.24, 0.20, 0.17))
    _building(Vector3(-16, 0, 12), Vector3(8, 5, 8), Color(0.25, 0.23, 0.19))
    _building(Vector3(17, 0, 12), Vector3(8, 6, 8), Color(0.27, 0.22, 0.18))
    _build_village_landmarks()
    _build_generator_station()
    _build_hospital()
    _build_research_station()
    _box("Path", Vector3(0, -0.02, -2), Vector3(9, 0.12, 38), Color(0.25, 0.23, 0.19))
    # Perimeter walls
    _box("NorthWallLeft", Vector3(-16.0, 1.8, -26), Vector3(20, 3.6, 0.8), Color(0.20, 0.19, 0.17))
    _box("NorthWallRight", Vector3(16.0, 1.8, -26), Vector3(20, 3.6, 0.8), Color(0.20, 0.19, 0.17))
    _box("WestWall", Vector3(-26, 1.8, 0), Vector3(0.8, 3.6, 52), Color(0.20, 0.19, 0.17))
    _box("EastWall", Vector3(26, 1.8, 0), Vector3(0.8, 3.6, 52), Color(0.20, 0.19, 0.17))
    _box("SouthWallLeft", Vector3(-17, 1.8, 26), Vector3(18, 3.6, 0.8), Color(0.20, 0.19, 0.17))
    _box("SouthWallRight", Vector3(17, 1.8, 26), Vector3(18, 3.6, 0.8), Color(0.20, 0.19, 0.17))
    exit_gate = _box("ExitGate", Vector3(0, 2.0, -25.3), Vector3(7, 4, 0.6), Color(0.10, 0.10, 0.09))
    for i in range(18):
        var x := -23.0 + float(i) * 2.7
        _box("FencePost", Vector3(x, 0.9, -22.5), Vector3(0.28, 1.8, 0.28), Color(0.22, 0.15, 0.10))
    # Crates and cover
    _box("Crate", Vector3(4, 0.7, 3), Vector3(1.4, 1.4, 1.4), Color(0.32, 0.22, 0.12))
    _box("Crate", Vector3(-5, 0.7, -3), Vector3(1.4, 1.4, 1.4), Color(0.32, 0.22, 0.12))
    _box("Cart", Vector3(9, 0.65, -12), Vector3(2.2, 1.3, 1.1), Color(0.20, 0.15, 0.10))
    # Sparse low-cost trees
    for p in [Vector3(-22,0,-3), Vector3(22,0,1), Vector3(-22,0,18), Vector3(22,0,-20), Vector3(6,0,-22)]:
        _tree(p)


func _build_village_landmarks() -> void:
    # A compact stone chapel anchors the north-west skyline.
    var chapel := Vector3(-15.0, 0.0, -18.0)
    var stone := Color(0.31, 0.29, 0.25)
    _box("ChapelFloor", chapel + Vector3(0, 0.12, 0), Vector3(11, 0.24, 14), Color(0.17, 0.16, 0.14))
    _box("ChapelLeftWall", chapel + Vector3(-5.2, 3.0, 0), Vector3(0.6, 6, 14), stone)
    _box("ChapelRightWall", chapel + Vector3(5.2, 3.0, 0), Vector3(0.6, 6, 14), stone.darkened(0.08))
    _box("ChapelRearWall", chapel + Vector3(0, 3.0, -6.7), Vector3(11, 6, 0.6), stone)
    _box("ChapelFrontLeft", chapel + Vector3(-3.6, 3.0, 6.7), Vector3(3.2, 6, 0.6), stone)
    _box("ChapelFrontRight", chapel + Vector3(3.6, 3.0, 6.7), Vector3(3.2, 6, 0.6), stone)
    _box("ChapelLintel", chapel + Vector3(0, 5.35, 6.7), Vector3(4, 1.3, 0.6), stone.darkened(0.12))
    _box("ChapelRoof", chapel + Vector3(0, 6.25, 0), Vector3(12, 0.55, 15), Color(0.12, 0.11, 0.10))
    # Bell tower, roof cap and simple cross silhouette.
    _box("BellTower", chapel + Vector3(0, 9.2, -4.4), Vector3(3.2, 6.5, 3.2), stone)
    _box("BellTowerCap", chapel + Vector3(0, 12.8, -4.4), Vector3(4.0, 0.6, 4.0), Color(0.10, 0.09, 0.08))
    _box("ChapelCrossStem", chapel + Vector3(0, 14.0, -4.4), Vector3(0.22, 2.2, 0.22), Color(0.16, 0.13, 0.09))
    _box("ChapelCrossBar", chapel + Vector3(0, 14.35, -4.4), Vector3(1.25, 0.2, 0.2), Color(0.16, 0.13, 0.09))
    _box("ChapelWindowL", chapel + Vector3(-5.53, 3.8, 0), Vector3(0.08, 1.5, 1.2), Color(0.055, 0.075, 0.08))
    _box("ChapelWindowR", chapel + Vector3(5.53, 3.8, 0), Vector3(0.08, 1.5, 1.2), Color(0.055, 0.075, 0.08))

    # Village square: stone well, market awnings, timber frames and clutter.
    _cylinder("VillageWellBase", Vector3(0, 0.65, -4), 1.35, 1.3, Color(0.30, 0.29, 0.26))
    _cylinder("VillageWellOpening", Vector3(0, 1.34, -4), 0.92, 0.12, Color(0.10, 0.10, 0.09))
    _box("WellBeam", Vector3(0, 2.5, -4), Vector3(2.8, 0.18, 0.18), Color(0.16, 0.11, 0.07))
    _box("WellRoof", Vector3(0, 3.0, -4), Vector3(3.0, 0.18, 1.8), Color(0.12, 0.10, 0.08))
    for x in [-7.0, 7.0]:
        _market_stall(Vector3(x, 0, -3.0), Color(0.30, 0.12, 0.09) if x < 0 else Color(0.22, 0.25, 0.18))
    for p in [Vector3(-9,0,5), Vector3(9,0,6), Vector3(-10,0,-17), Vector3(10,0,-18)]:
        _barrel_cluster(p)
    # Low stone boundary walls and broken timber fencing create irregular lanes.
    for i in range(7):
        var z := -19.0 + float(i) * 2.1
        _box("RuinedFence", Vector3(-22.0, 0.65, z), Vector3(0.18, 1.3, 1.7), Color(0.18, 0.12, 0.08))
    for i in range(6):
        var x := 14.0 + float(i) * 1.7
        _box("SquareStoneCurb", Vector3(x, 0.35, 19.0), Vector3(1.5, 0.7, 0.45), Color(0.24, 0.23, 0.20))
    # Warm lantern pools against the cold overcast environment.
    for p in [Vector3(-8,3.2,2), Vector3(8,3.2,2), Vector3(-18,3.2,-15), Vector3(18,3.2,-15)]:
        _lantern(p)
    # Rubble, sacks and stacked firewood around house fronts.
    for p in [Vector3(-10,0,13), Vector3(11,0,13), Vector3(-20,0,-4), Vector3(20,0,-7), Vector3(3,0,-20)]:
        _box("RubbleStone", p + Vector3(0,0.22,0), Vector3(1.0,0.45,0.7), Color(0.29,0.28,0.25))
        _box("RubbleWood", p + Vector3(0.45,0.18,0.35), Vector3(1.3,0.22,0.25), Color(0.19,0.13,0.08))

func _build_generator_station() -> void:
    # A small generator shed creates a second exploration objective beyond the key.
    var p := generator_position
    _box("GeneratorConcretePad", p + Vector3(0, 0.10, 0), Vector3(5.0, 0.20, 4.2), Color(0.20, 0.20, 0.18))
    _box("GeneratorBody", p + Vector3(0, 1.0, 0), Vector3(2.2, 1.8, 1.25), Color(0.16, 0.20, 0.18))
    _box("GeneratorTop", p + Vector3(0, 1.95, 0), Vector3(2.35, 0.16, 1.35), Color(0.10, 0.12, 0.11))
    _box("GeneratorPanel", p + Vector3(0, 1.15, 0.68), Vector3(0.9, 0.75, 0.08), Color(0.08, 0.10, 0.09))
    _box("GeneratorWarningLamp", p + Vector3(0.0, 1.65, 0.75), Vector3(0.22, 0.22, 0.12), Color(0.62, 0.12, 0.08))
    for x in [-1.15, 1.15]:
        _box("GeneratorVent", p + Vector3(x, 0.95, 0.68), Vector3(0.12, 0.85, 0.08), Color(0.07, 0.08, 0.07))
    _box("GeneratorFuelTank", p + Vector3(1.45, 0.75, -0.15), Vector3(0.55, 1.35, 0.8), Color(0.22, 0.24, 0.20))


func _build_hospital() -> void:
    # WARD 13: connected clinical wings, diagnostic rooms and a real basement extension.
    var wall := Color(0.27, 0.29, 0.28)
    var pale_wall := Color(0.39, 0.41, 0.38)
    var floor := Color(0.16, 0.17, 0.17)
    var metal := Color(0.23, 0.27, 0.27)
    var wood := Color(0.20, 0.16, 0.12)
    var z := -59.0

    # Approach, damaged entrance and exterior landmarks.
    _box("HospitalForecourt", Vector3(0, -0.02, -37), Vector3(30, 0.12, 20), Color(0.20, 0.20, 0.18))
    _box("HospitalEntrySteps", Vector3(0, 0.10, -45.0), Vector3(10, 0.22, 2.0), Color(0.31, 0.32, 0.29))
    _box("HospitalLeftOuter", Vector3(-12, 4, z), Vector3(0.8, 8, 26), wall)
    _box("HospitalRightOuter", Vector3(12, 4, z), Vector3(0.8, 8, 26), wall)
    _box("HospitalRearOuterLeft", Vector3(-7.0, 4, z - 13), Vector3(10, 8, 0.8), wall)
    _box("HospitalRearOuterRight", Vector3(7.0, 4, z - 13), Vector3(10, 8, 0.8), wall)
    _box("HospitalRearLintel", Vector3(0, 6.8, z - 13), Vector3(4.2, 2.4, 0.8), wall)
    _box("HospitalFrontLeft", Vector3(-8.0, 4, z + 13), Vector3(8, 8, 0.8), wall)
    _box("HospitalFrontRight", Vector3(8.0, 4, z + 13), Vector3(8, 8, 0.8), wall)
    _box("HospitalRoof", Vector3(0, 8.2, z), Vector3(24.8, 0.55, 27), Color(0.10, 0.11, 0.11))
    _box("HospitalFloor", Vector3(0, 0.02, z), Vector3(23.5, 0.18, 25.5), floor)
    _box("HospitalSign", Vector3(0, 7.0, z + 13.5), Vector3(8.5, 1.2, 0.25), Color(0.08, 0.16, 0.15))
    _box("HospitalSignGlow", Vector3(0, 7.0, z + 13.32), Vector3(7.6, 0.65, 0.06), Color(0.42, 0.66, 0.58))
    _box("HospitalEntryMat", Vector3(0, 0.14, -45.5), Vector3(5.0, 0.08, 2.0), Color(0.12, 0.17, 0.16))

    # Main hall and connected wards. Gaps are intentional doorways.
    _box("WardDividerLeftA", Vector3(-6.5, 2.0, z + 4.0), Vector3(0.45, 4, 8), wall)
    _box("WardDividerLeftB", Vector3(-6.5, 2.0, z - 8.0), Vector3(0.45, 4, 6), wall)
    _box("WardDividerRightA", Vector3(6.5, 2.0, z + 4.0), Vector3(0.45, 4, 8), wall)
    _box("WardDividerRightB", Vector3(6.5, 2.0, z - 8.0), Vector3(0.45, 4, 6), wall)
    _box("ReceptionDesk", Vector3(0, 1.0, z + 8.5), Vector3(6.0, 1.8, 1.2), wood)
    _box("ReceptionDeskTop", Vector3(0, 1.95, z + 8.5), Vector3(6.2, 0.12, 1.35), Color(0.30, 0.23, 0.17))
    _box("ReceptionMonitor", Vector3(-1.2, 2.35, z + 8.3), Vector3(0.8, 0.55, 0.18), Color(0.05, 0.18, 0.17))
    _box("ReceptionKeyboard", Vector3(0.0, 2.04, z + 8.1), Vector3(0.8, 0.05, 0.35), Color(0.12, 0.17, 0.18))
    _box("ReceptionChair", Vector3(0, 0.65, z + 6.7), Vector3(0.8, 0.9, 0.8), Color(0.12, 0.13, 0.13))
    _box("NursesStationSign", Vector3(0, 3.3, z + 7.0), Vector3(4.0, 0.45, 0.08), Color(0.13, 0.22, 0.20))

    # Patient wards: beds, privacy curtains, bedside lockers and wall monitors.
    for side in [-1.0, 1.0]:
        for i in range(3):
            var bx := side * 9.0
            var bz := z + 5.5 - float(i) * 6.4
            _box("PatientBedFrame", Vector3(bx, 0.55, bz), Vector3(4.2, 0.35, 1.8), Color(0.12, 0.17, 0.18))
            _box("PatientMattress", Vector3(bx, 0.82, bz), Vector3(3.8, 0.22, 1.55), Color(0.47, 0.48, 0.43))
            _box("BedPillow", Vector3(bx, 1.0, bz + 0.55), Vector3(0.9, 0.18, 0.65), Color(0.68, 0.67, 0.60))
            _box("BedsideLocker", Vector3(bx + side * 2.0, 0.55, bz - 0.8), Vector3(0.65, 1.1, 0.65), Color(0.28, 0.30, 0.28))
            _box("BedsideMonitor", Vector3(bx, 2.0, bz - 1.3), Vector3(0.85, 0.8, 0.15), Color(0.07, 0.17, 0.16))
            _box("PrivacyCurtainRail", Vector3(bx, 3.0, bz + 1.5), Vector3(4.5, 0.10, 0.10), Color(0.12, 0.17, 0.18))
            _box("PrivacyCurtain", Vector3(bx, 2.0, bz + 1.5), Vector3(4.0, 2.0, 0.08), Color(0.36, 0.42, 0.39))

    # Diagnostic / treatment rooms on the rear half of the wings.
    _box("ImagingRoomSign", Vector3(-9.2, 3.1, z - 3.5), Vector3(3.6, 0.45, 0.08), Color(0.12, 0.20, 0.22))
    _box("ImagingScannerBase", Vector3(-9.0, 1.0, z - 4.2), Vector3(3.0, 1.8, 2.4), Color(0.38, 0.40, 0.39))
    _box("ImagingScannerRing", Vector3(-9.0, 2.0, z - 4.2), Vector3(0.5, 2.8, 2.8), Color(0.53, 0.55, 0.51))
    _box("ExamTable", Vector3(9.0, 0.85, z - 4.0), Vector3(3.2, 0.35, 1.3), Color(0.12, 0.17, 0.18))
    _box("ExamCabinet", Vector3(10.5, 1.4, z - 7.0), Vector3(1.2, 2.6, 0.8), Color(0.35, 0.38, 0.35))
    _box("MedicineCabinet", Vector3(8.0, 1.5, z - 7.0), Vector3(1.0, 2.8, 0.65), Color(0.34, 0.37, 0.34))
    _box("SurgeryTable", Vector3(0, 0.9, z - 3.0), Vector3(3.4, 0.35, 1.5), Color(0.30, 0.34, 0.33))
    _box("SurgeryTableLegs", Vector3(0, 0.45, z - 3.0), Vector3(0.25, 0.8, 0.25), Color(0.12, 0.17, 0.18))
    _box("SurgeryLampStem", Vector3(0, 3.6, z - 3.0), Vector3(0.18, 2.0, 0.18), Color(0.12, 0.17, 0.18))
    _box("SurgeryLamp", Vector3(0, 4.7, z - 3.0), Vector3(2.0, 0.28, 1.2), Color(0.55, 0.56, 0.48))
    _box("SurgeryInstrumentCart", Vector3(3.8, 0.65, z - 3.0), Vector3(1.1, 1.0, 0.8), Color(0.12, 0.17, 0.18))

    # Archive with clearly separated shelves and labelled patient file props.
    for x in [-5.5, -4.0, 4.0, 5.5]:
        _box("ArchiveShelf", Vector3(x, 1.8, z - 10.0), Vector3(0.35, 3.5, 2.8), Color(0.18, 0.13, 0.09))
        for y in [0.8, 1.7, 2.6]:
            _box("ArchiveFiles", Vector3(x + 0.28, y, z - 10.0), Vector3(0.22, 0.42, 2.2), Color(0.34, 0.29, 0.20))
    _box("ArchiveCounter", Vector3(0, 0.9, z - 10.0), Vector3(3.8, 1.6, 1.0), wood)
    _box("ArchiveLabel", Vector3(0, 2.2, z - 10.0), Vector3(3.0, 0.4, 0.08), Color(0.12, 0.18, 0.16))

    # Basement access is a genuine opening, not a door that simply vanishes into a wall.
    _box("BasementDoor", Vector3(0, 1.6, z - 12.65), Vector3(3.2, 3.2, 0.18), Color(0.12, 0.15, 0.14))
    _box("BasementDoorFrameLeft", Vector3(-1.85, 1.8, z - 12.65), Vector3(0.22, 3.6, 0.35), Color(0.12, 0.17, 0.18))
    _box("BasementDoorFrameRight", Vector3(1.85, 1.8, z - 12.65), Vector3(0.22, 3.6, 0.35), Color(0.12, 0.17, 0.18))
    _box("BasementDoorHeader", Vector3(0, 3.55, z - 12.65), Vector3(3.9, 0.25, 0.35), Color(0.12, 0.17, 0.18))

    # Basement corridor and records laboratory continue beyond the main building.
    _box("BasementCorridorFloor", Vector3(0, -0.08, -79.0), Vector3(5.0, 0.16, 15.0), Color(0.12, 0.14, 0.14))
    _box("BasementLeftWall", Vector3(-2.6, 2.0, -79.0), Vector3(0.35, 4.0, 15.0), wall)
    _box("BasementRightWall", Vector3(2.6, 2.0, -79.0), Vector3(0.35, 4.0, 15.0), wall)
    _box("BasementRoomFloor", Vector3(0, -0.08, -89.0), Vector3(17.0, 0.16, 12.0), Color(0.10, 0.12, 0.12))
    # Rear wall is split by the research tunnel opening below.
    _box("BasementRoomLeftWall", Vector3(-8.5, 2.0, -89.0), Vector3(0.35, 4.0, 12.0), wall)
    _box("BasementRoomRightWall", Vector3(8.5, 2.0, -89.0), Vector3(0.35, 4.0, 12.0), wall)
    _box("BasementRoomDividerLeft", Vector3(-5.0, 1.8, -87.0), Vector3(0.25, 3.6, 4.0), wall)
    _box("BasementRoomDividerRight", Vector3(5.0, 1.8, -87.0), Vector3(0.25, 3.6, 4.0), wall)
    _box("BasementResearchDesk", Vector3(0, 0.9, -91.5), Vector3(4.5, 1.5, 1.2), wood)
    _box("BasementTapeRecorder", Vector3(0, 1.8, -91.5), Vector3(0.8, 0.35, 0.55), Color(0.08, 0.09, 0.08))
    _box("BasementReelLeft", Vector3(-0.22, 2.05, -91.5), Vector3(0.28, 0.28, 0.08), Color(0.12, 0.17, 0.18))
    _box("BasementReelRight", Vector3(0.22, 2.05, -91.5), Vector3(0.28, 0.28, 0.08), Color(0.12, 0.17, 0.18))
    _box("BasementEvidenceBoard", Vector3(0, 2.6, -94.5), Vector3(5.0, 2.5, 0.15), Color(0.24, 0.20, 0.15))
    _box("BasementServerRackLeft", Vector3(-6.5, 1.6, -90.0), Vector3(1.0, 3.2, 1.2), Color(0.08, 0.11, 0.12))
    _box("BasementServerRackRight", Vector3(6.5, 1.6, -90.0), Vector3(1.0, 3.2, 1.2), Color(0.08, 0.11, 0.12))
    _box("BasementGenerator", Vector3(-6.5, 0.9, -84.5), Vector3(2.0, 1.8, 1.5), Color(0.15, 0.18, 0.17))
    _box("BasementStorageCrates", Vector3(6.5, 0.55, -84.5), Vector3(2.0, 1.1, 1.5), wood)
    _box("BasementExitSign", Vector3(0, 3.2, -75.5), Vector3(2.4, 0.45, 0.08), Color(0.10, 0.34, 0.22))

    # Worn ceiling fixtures and emergency lights.
    for p in [Vector3(-9, 3.2, z + 8), Vector3(9, 3.2, z + 8), Vector3(0, 3.2, z), Vector3(0, 3.2, z - 9)]:
        var light := OmniLight3D.new()
        light.position = p
        light.light_color = Color(0.56, 0.72, 0.66)
        light.light_energy = 0.55
        light.omni_range = 8.0
        light.shadow_enabled = false
        add_child(light)
    for p in [Vector3(0, 2.8, -77), Vector3(-6, 2.8, -88), Vector3(6, 2.8, -88), Vector3(0, 2.8, -93)]:
        var emergency := OmniLight3D.new()
        emergency.position = p
        emergency.light_color = Color(0.48, 0.12, 0.10)
        emergency.light_energy = 0.42
        emergency.omni_range = 6.5
        emergency.shadow_enabled = false
        add_child(emergency)

    # Abandoned ambulance and scene dressing outside.
    _box("AmbulanceWreck", Vector3(15, 0.7, -39), Vector3(4.0, 1.4, 7.0), Color(0.22, 0.27, 0.25))
    _box("AmbulanceWindow", Vector3(15, 1.55, -38), Vector3(3.3, 0.55, 2.2), Color(0.07, 0.12, 0.13))
    _box("AmbulanceRearDoor", Vector3(15, 1.25, -42.55), Vector3(3.5, 1.8, 0.12), Color(0.40, 0.42, 0.39))
    _box("AmbulanceRedStripe", Vector3(15, 0.95, -39), Vector3(4.05, 0.22, 6.7), Color(0.42, 0.10, 0.08))


func _build_research_station() -> void:
    # Chapter Two destination: a compact, connected underground research facility.
    # The basement rear wall is split to create a walkable continuation into the tunnel.
    var concrete := Color(0.19, 0.22, 0.23)
    var pale := Color(0.29, 0.33, 0.33)
    var metal := Color(0.12, 0.17, 0.18)
    _box("BasementRoomBackWallLeft", Vector3(-5.7, 2.0, -95.0), Vector3(5.6, 4.0, 0.35), concrete)
    _box("BasementRoomBackWallRight", Vector3(5.7, 2.0, -95.0), Vector3(5.6, 4.0, 0.35), concrete)
    _box("BasementRoomBackLintel", Vector3(0, 3.65, -95.0), Vector3(5.8, 0.7, 0.35), concrete)

    # Reinforced service tunnel from WARD 13 to the buried facility.
    _box("ResearchTunnelFloor", Vector3(0, -0.10, -104.5), Vector3(5.8, 0.20, 20.0), Color(0.10, 0.13, 0.14))
    _box("ResearchTunnelLeftWall", Vector3(-3.0, 2.0, -104.5), Vector3(0.3, 4.0, 20.0), concrete)
    _box("ResearchTunnelRightWall", Vector3(3.0, 2.0, -104.5), Vector3(0.3, 4.0, 20.0), concrete)
    _box("ResearchTunnelCeiling", Vector3(0, 4.1, -104.5), Vector3(6.0, 0.25, 20.0), concrete.darkened(0.15))
    for z_pos in [-98.0, -103.0, -108.0]:
        _box("ResearchTunnelSupport", Vector3(0, 2.0, z_pos), Vector3(5.8, 0.18, 0.25), Color(0.12, 0.17, 0.18))
        var strip := OmniLight3D.new()
        strip.position = Vector3(0, 3.35, z_pos)
        strip.light_color = Color(0.30, 0.62, 0.60)
        strip.light_energy = 0.38
        strip.omni_range = 6.0
        strip.shadow_enabled = false
        add_child(strip)

    # Facility footprint and a deliberately readable central corridor.
    _box("ResearchStationFloor", Vector3(0, -0.10, -133.0), Vector3(32.0, 0.20, 38.0), Color(0.09, 0.12, 0.13))
    _box("ResearchStationRoof", Vector3(0, 5.2, -133.0), Vector3(32.0, 0.35, 38.0), concrete.darkened(0.25))
    _box("ResearchStationLeftWall", Vector3(-16.0, 2.55, -133.0), Vector3(0.35, 5.2, 38.0), concrete)
    _box("ResearchStationRightWall", Vector3(16.0, 2.55, -133.0), Vector3(0.35, 5.2, 38.0), concrete)
    _box("ResearchStationRearWallLeft", Vector3(-10.0, 2.55, -152.0), Vector3(12.0, 5.2, 0.35), concrete)
    _box("ResearchStationRearWallRight", Vector3(10.0, 2.55, -152.0), Vector3(12.0, 5.2, 0.35), concrete)
    _box("ResearchStationExitHeader", Vector3(0, 4.75, -152.0), Vector3(8.0, 1.0, 0.35), concrete)
    _box("ResearchStationExitHatch", Vector3(0, 2.0, -152.0), Vector3(7.6, 4.0, 0.22), Color(0.12, 0.17, 0.18))
    _box("ResearchEscapeTunnelFloor", Vector3(0, -0.10, -160.0), Vector3(7.8, 0.20, 16.0), Color(0.10, 0.13, 0.12))
    _box("ResearchEscapeTunnelLeft", Vector3(-4.0, 2.0, -160.0), Vector3(0.3, 4.0, 16.0), concrete)
    _box("ResearchEscapeTunnelRight", Vector3(4.0, 2.0, -160.0), Vector3(0.3, 4.0, 16.0), concrete)
    _box("ResearchEscapeTunnelRoof", Vector3(0, 4.1, -160.0), Vector3(8.0, 0.25, 16.0), concrete.darkened(0.2))
    _box("ResearchSurfaceHatch", Vector3(0, 2.0, -168.0), Vector3(7.6, 4.0, 0.22), Color(0.12, 0.17, 0.18))
    _box("ResearchStationFrontLeft", Vector3(-10.0, 2.55, -114.0), Vector3(12.0, 5.2, 0.35), concrete)
    _box("ResearchStationFrontRight", Vector3(10.0, 2.55, -114.0), Vector3(12.0, 5.2, 0.35), concrete)
    _box("ResearchStationEntryHeader", Vector3(0, 4.75, -114.0), Vector3(8.0, 1.0, 0.35), concrete)
    _box("ResearchStationSecurityDoor", Vector3(0, 2.0, -114.0), Vector3(7.6, 4.0, 0.22), Color(0.12, 0.17, 0.18))
    _box("ResearchStationDoorFrameL", Vector3(-4.0, 2.1, -113.8), Vector3(0.25, 4.2, 0.5), Color(0.12, 0.17, 0.18))
    _box("ResearchStationDoorFrameR", Vector3(4.0, 2.1, -113.8), Vector3(0.25, 4.2, 0.5), Color(0.12, 0.17, 0.18))

    # Split rooms keep navigation simple while providing distinct exploration spaces.
    for side in [-1.0, 1.0]:
        _box("ResearchLabPartition", Vector3(side * 6.5, 2.0, -123.5), Vector3(0.25, 4.0, 5.0), concrete)
        _box("ResearchLabPartition", Vector3(side * 6.5, 2.0, -130.5), Vector3(0.25, 4.0, 5.0), concrete)
    _box("ResearchObservationPartitionLeft", Vector3(-6.5, 2.0, -141.5), Vector3(7.0, 4.0, 0.25), concrete)
    _box("ResearchObservationPartitionRight", Vector3(6.5, 2.0, -141.5), Vector3(7.0, 4.0, 0.25), concrete)

    # Alpha lab: experiment bench and the first data terminal.
    _box("ResearchAlphaBench", Vector3(-10.5, 0.8, -126.0), Vector3(5.0, 1.5, 1.5), Color(0.12, 0.17, 0.18))
    _box("ResearchAlphaMonitor", Vector3(-10.5, 1.85, -126.35), Vector3(1.5, 0.85, 0.18), Color(0.04, 0.30, 0.28))
    _box("ResearchAlphaCanisterA", Vector3(-13.0, 1.0, -130.0), Vector3(0.75, 2.0, 0.75), Color(0.18, 0.27, 0.25))
    _box("ResearchAlphaCanisterB", Vector3(-11.8, 1.0, -130.0), Vector3(0.75, 2.0, 0.75), Color(0.18, 0.27, 0.25))

    # Beta observation lab: glass-like dark panels and a second evidence console.
    _box("ResearchBetaBench", Vector3(10.5, 0.8, -126.0), Vector3(5.0, 1.5, 1.5), Color(0.12, 0.17, 0.18))
    _box("ResearchBetaMonitor", Vector3(10.5, 1.85, -126.35), Vector3(1.5, 0.85, 0.18), Color(0.12, 0.22, 0.36))
    _box("ResearchObservationGlassL", Vector3(-4.5, 2.2, -145.0), Vector3(5.0, 3.0, 0.12), Color(0.035, 0.09, 0.11))
    _box("ResearchObservationGlassR", Vector3(4.5, 2.2, -145.0), Vector3(5.0, 3.0, 0.12), Color(0.035, 0.09, 0.11))

    # Central ECHO chamber, shielded core and redundant power relay.
    _box("EchoChamberBase", Vector3(0, 0.25, -147.5), Vector3(8.0, 0.5, 7.0), Color(0.10, 0.13, 0.15))
    _box("EchoCoreHousing", Vector3(0, 2.0, -147.5), Vector3(2.6, 3.4, 2.6), Color(0.12, 0.17, 0.19))
    _box("EchoCoreGlass", Vector3(0, 2.0, -146.1), Vector3(1.7, 2.6, 0.08), Color(0.08, 0.28, 0.31))
    _box("EchoCoreTop", Vector3(0, 3.85, -147.5), Vector3(3.2, 0.22, 3.2), Color(0.12, 0.17, 0.18))
    _box("ResearchPowerRelay", Vector3(0, 1.3, -137.0), Vector3(2.0, 2.4, 0.7), Color(0.12, 0.17, 0.18))
    _box("ResearchPowerRelayScreen", Vector3(0, 2.0, -136.6), Vector3(1.2, 0.55, 0.08), Color(0.36, 0.20, 0.06))
    for x_pos in [-13.5, -8.5, 8.5, 13.5]:
        _box("ResearchServerRack", Vector3(x_pos, 1.7, -138.0), Vector3(1.2, 3.4, 1.5), Color(0.07, 0.10, 0.12))
        for y_pos in [0.65, 1.35, 2.05, 2.75]:
            _box("ResearchServerIndicator", Vector3(x_pos, y_pos, -137.2), Vector3(0.55, 0.08, 0.06), Color(0.08, 0.55, 0.43))

    # Warning placards, cable trays, floor markings and practical lights.
    _box("ResearchWarningStripe", Vector3(0, 0.025, -133.0), Vector3(1.0, 0.025, 26.0), Color(0.34, 0.22, 0.07))
    for x_pos in [-14.0, 14.0]:
        _box("ResearchCableTray", Vector3(x_pos, 4.65, -133.0), Vector3(0.35, 0.22, 34.0), Color(0.12, 0.17, 0.18))
    for p in [Vector3(-10, 4.2, -121), Vector3(10, 4.2, -121), Vector3(-10, 4.2, -135), Vector3(10, 4.2, -135), Vector3(0, 4.2, -147)]:
        var light := OmniLight3D.new()
        light.position = p
        light.light_color = Color(0.32, 0.62, 0.65)
        light.light_energy = 0.52
        light.omni_range = 9.0
        light.shadow_enabled = false
        add_child(light)
    var alarm := OmniLight3D.new()
    alarm.position = Vector3(0, 3.2, -114.8)
    alarm.light_color = Color(0.75, 0.08, 0.05)
    alarm.light_energy = 0.5
    alarm.omni_range = 7.0
    alarm.shadow_enabled = false
    alarm.add_to_group("research_alarm_light")
    add_child(alarm)

func _add_research_horror_pass() -> void:
    # Environmental horror dressing: readable routes, unsettling silhouettes, evidence and damage.
    var rust := Color(0.22, 0.12, 0.09)
    var dark := Color(0.025, 0.035, 0.04)
    var sick := Color(0.20, 0.31, 0.27)
    var warning := Color(0.52, 0.10, 0.055)

    # Broken ceiling panels, exposed conduits and hanging cable bundles.
    for z_pos in [-119.0, -124.0, -132.0, -140.0, -148.0, -155.0]:
        _box("ResearchCeilingDamage", Vector3(-7.0, 4.92, z_pos), Vector3(3.4, 0.12, 1.15), dark)
        _box("ResearchExposedConduit", Vector3(7.0, 4.72, z_pos), Vector3(0.16, 0.18, 3.0), rust)
        var cable := MeshInstance3D.new()
        cable.name = "HangingCableSilhouette"
        var cable_mesh := CylinderMesh.new()
        cable_mesh.top_radius = 0.035
        cable_mesh.bottom_radius = 0.025
        cable_mesh.height = 1.15
        cable.mesh = cable_mesh
        cable.position = Vector3(-5.8, 4.15, z_pos + 0.4)
        cable.rotation_degrees.z = 12.0
        var cable_mat := StandardMaterial3D.new()
        cable_mat.albedo_color = Color(0.018, 0.022, 0.024)
        cable.material_override = cable_mat
        add_child(cable)

    # Stained floor patches and scattered debris stay low to preserve navigation.
    for i in range(12):
        var side := -1.0 if i % 2 == 0 else 1.0
        var z_pos := -118.0 - float(i) * 2.7
        var stain := MeshInstance3D.new()
        stain.name = "OldFluidStain"
        var stain_mesh := CylinderMesh.new()
        stain_mesh.top_radius = 0.55 + float(i % 3) * 0.16
        stain_mesh.bottom_radius = stain_mesh.top_radius
        stain_mesh.height = 0.018
        stain.mesh = stain_mesh
        stain.position = Vector3(side * (1.4 + float(i % 2) * 0.35), 0.012, z_pos)
        stain.rotation_degrees.y = float(i * 29)
        var stain_mat := StandardMaterial3D.new()
        stain_mat.albedo_color = Color(0.075, 0.035, 0.028, 0.82)
        stain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        stain_mat.roughness = 1.0
        stain.material_override = stain_mat
        add_child(stain)
        _box("ScatteredLabDebris", Vector3(side * (2.25 + float(i % 2) * 0.25), 0.10, z_pos - 0.45), Vector3(0.42, 0.18, 0.28), rust)

    # Alpha lab: overturned trolley, specimen shelves and warning placards.
    _box("AlphaOverturnedTrolley", Vector3(-13.0, 0.32, -123.0), Vector3(2.4, 0.18, 0.85), dark)
    _box("AlphaSpecimenShelf", Vector3(-14.2, 1.65, -133.0), Vector3(0.35, 3.0, 3.0), Color(0.12, 0.17, 0.18))
    for y_pos in [0.75, 1.45, 2.15]:
        _box("AlphaShelfTray", Vector3(-13.85, y_pos, -133.0), Vector3(0.8, 0.08, 2.7), rust)
    _box("AlphaQuarantineSign", Vector3(-13.0, 3.05, -123.9), Vector3(2.2, 0.72, 0.08), warning)
    _box("AlphaCrackedObservationPanel", Vector3(-5.7, 2.15, -129.0), Vector3(0.08, 2.2, 2.5), dark)

    # Beta lab: observation booth, damaged glass and abandoned chair.
    _box("BetaObservationConsole", Vector3(13.3, 1.0, -130.0), Vector3(2.0, 1.8, 0.8), dark)
    _box("BetaAbandonedChairSeat", Vector3(12.0, 0.65, -128.0), Vector3(0.9, 0.18, 0.9), rust)
    _box("BetaAbandonedChairBack", Vector3(12.0, 1.25, -128.38), Vector3(0.9, 1.0, 0.16), rust)
    _box("BetaGlassWarning", Vector3(0.0, 3.65, -144.85), Vector3(3.0, 0.42, 0.08), warning)
    for x_pos in [-2.0, 2.0]:
        _box("ObservationGlassCrack", Vector3(x_pos, 2.2, -144.72), Vector3(0.045, 2.3, 0.045), Color(0.35, 0.42, 0.42))

    # Server room detail: cooling ducts, backup batteries and a cold warning beacon.
    for x_pos in [-14.4, -9.4, 9.4, 14.4]:
        _box("ServerCoolingDuct", Vector3(x_pos, 3.55, -140.0), Vector3(0.42, 0.45, 5.2), dark)
        _box("ServerRackBase", Vector3(x_pos, 0.18, -140.0), Vector3(1.55, 0.28, 1.8), rust)
    _box("BackupBatteryCabinet", Vector3(2.5, 1.15, -137.0), Vector3(1.4, 2.2, 1.0), sick)
    _box("BackupBatteryWarning", Vector3(2.5, 2.0, -136.45), Vector3(0.9, 0.38, 0.06), warning)

    # Containment chamber: reinforced ribs and a warning ring around the core.
    for x_pos in [-5.0, 5.0]:
        _box("ContainmentReinforcement", Vector3(x_pos, 2.6, -147.5), Vector3(0.24, 5.0, 7.2), Color(0.12, 0.17, 0.18))
    for z_pos in [-151.0, -144.0]:
        _box("ContainmentReinforcement", Vector3(0, 2.6, z_pos), Vector3(10.0, 5.0, 0.24), Color(0.12, 0.17, 0.18))
    _box("ContainmentHazardRing", Vector3(0, 0.035, -147.5), Vector3(7.0, 0.035, 0.22), warning)
    _box("ContainmentControlPedestal", Vector3(-5.7, 1.05, -147.0), Vector3(1.1, 2.0, 1.0), dark)
    _box("ContainmentControlScreen", Vector3(-5.7, 1.85, -146.45), Vector3(0.75, 0.55, 0.06), sick)

    # A motionless human-shaped test subject silhouette behind the glass (non-interactive prop).
    var subject := Node3D.new()
    subject.name = "Subject014Silhouette"
    subject.position = Vector3(3.0, 0.0, -147.8)
    add_child(subject)
    var silhouette_mat := StandardMaterial3D.new()
    silhouette_mat.albedo_color = Color(0.012, 0.018, 0.021)
    silhouette_mat.roughness = 1.0
    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.34
    torso_mesh.height = 1.35
    torso.mesh = torso_mesh
    torso.position = Vector3(0, 1.25, 0)
    torso.material_override = silhouette_mat
    subject.add_child(torso)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.24
    head_mesh.height = 0.48
    head.mesh = head_mesh
    head.position = Vector3(0, 2.12, 0)
    head.material_override = silhouette_mat
    subject.add_child(head)
    _box("Subject014Label", Vector3(3.0, 3.15, -145.0), Vector3(1.7, 0.45, 0.08), warning)

    # Emergency lighting alternates warm red with weak cold-green pools.
    for p in [Vector3(-14.5, 3.6, -121.0), Vector3(14.5, 3.6, -131.0), Vector3(-14.5, 3.6, -143.0), Vector3(0, 3.8, -155.0)]:
        var red_light := OmniLight3D.new()
        red_light.name = "ResearchEmergencyPulse"
        red_light.position = p
        red_light.light_color = Color(0.72, 0.075, 0.045)
        red_light.light_energy = 0.55
        red_light.omni_range = 5.5
        red_light.shadow_enabled = false
        red_light.add_to_group("research_alarm_light")
        add_child(red_light)
    for p in [Vector3(-2.4, 3.7, -119.0), Vector3(2.4, 3.7, -135.0), Vector3(0, 3.7, -158.0)]:
        var green_light := OmniLight3D.new()
        green_light.name = "ResearchFailSafeLight"
        green_light.position = p
        green_light.light_color = Color(0.22, 0.48, 0.32)
        green_light.light_energy = 0.24
        green_light.omni_range = 4.2
        green_light.shadow_enabled = false
        add_child(green_light)

func _market_stall(pos: Vector3, canopy_color: Color) -> void:
    _box("StallCounter", pos + Vector3(0, 0.9, 0), Vector3(3.2, 0.25, 1.5), Color(0.20, 0.13, 0.08))
    _box("StallFront", pos + Vector3(0, 0.48, 0.62), Vector3(3.2, 0.75, 0.12), Color(0.25, 0.17, 0.10))
    for x in [-1.35, 1.35]:
        _box("StallPost", pos + Vector3(x, 1.65, -0.45), Vector3(0.14, 2.9, 0.14), Color(0.16, 0.11, 0.07))
    _box("StallCanopy", pos + Vector3(0, 3.0, -0.35), Vector3(3.8, 0.18, 2.2), canopy_color)
    for x in [-0.9, 0.0, 0.9]:
        _box("MarketCrate", pos + Vector3(x, 1.18, -0.1), Vector3(0.65, 0.48, 0.65), Color(0.30, 0.20, 0.11))

func _barrel_cluster(pos: Vector3) -> void:
    _cylinder("Barrel", pos + Vector3(0,0.55,0), 0.48, 1.1, Color(0.22,0.14,0.08))
    _cylinder("BarrelTop", pos + Vector3(0,1.12,0), 0.49, 0.08, Color(0.13,0.10,0.07))
    _box("WoodStack", pos + Vector3(1.0,0.35,0.25), Vector3(1.4,0.55,0.55), Color(0.25,0.16,0.09))

func _lantern(pos: Vector3) -> void:
    _box("LanternBracket", pos + Vector3(0,0.0,0.35), Vector3(0.65,0.12,0.12), Color(0.12,0.10,0.08))
    var lamp := OmniLight3D.new()
    lamp.name = "WarmVillageLantern"
    lamp.position = pos
    lamp.light_color = Color(1.0, 0.63, 0.30)
    lamp.light_energy = 0.65
    lamp.omni_range = 7.0
    lamp.shadow_enabled = false
    add_child(lamp)
    var glow := _box("LanternGlass", pos + Vector3(0,-0.35,0), Vector3(0.28,0.42,0.28), Color(0.75,0.43,0.18))

func _cylinder(n: String, pos: Vector3, radius: float, height: float, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = n
    body.position = pos
    var mesh := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = radius
    cylinder.bottom_radius = radius
    cylinder.height = height
    mesh.mesh = cylinder
    mesh.material_override = _material_for_object(n, color)
    body.add_child(mesh)
    var shape := CollisionShape3D.new()
    var cylinder_shape := CylinderShape3D.new()
    cylinder_shape.radius = radius
    cylinder_shape.height = height
    shape.shape = cylinder_shape
    body.add_child(shape)
    add_child(body)
    return body

func _build_forest_approach() -> void:
    # A clear dirt road leads from the spawn point into the village's south entrance.
    _box("ApproachRoad", Vector3(0, -0.015, 43), Vector3(8.0, 0.12, 43), Color(0.27, 0.24, 0.19))
    _box("RoadShoulderLeft", Vector3(-5.1, -0.02, 43), Vector3(2.0, 0.10, 43), Color(0.20, 0.20, 0.17))
    _box("RoadShoulderRight", Vector3(5.1, -0.02, 43), Vector3(2.0, 0.10, 43), Color(0.20, 0.20, 0.17))

    # Small bends and wheel-worn patches make the route feel less like a test corridor.
    _box("DirtPatchA", Vector3(-1.4, 0.052, 52), Vector3(1.8, 0.025, 5.0), Color(0.22, 0.19, 0.15))
    _box("DirtPatchB", Vector3(1.0, 0.052, 36), Vector3(1.4, 0.025, 6.0), Color(0.23, 0.20, 0.16))

    # Forest walls frame the road without blocking the walking route.
    var left_trees = [
        Vector3(-12, 0, 67), Vector3(-17, 0, 57), Vector3(-11, 0, 48),
        Vector3(-16, 0, 37), Vector3(-12, 0, 28), Vector3(-22, 0, 62),
        Vector3(-24, 0, 43), Vector3(-21, 0, 25)
    ]
    var right_trees = [
        Vector3(13, 0, 68), Vector3(18, 0, 57), Vector3(12, 0, 48),
        Vector3(17, 0, 37), Vector3(12, 0, 28), Vector3(23, 0, 63),
        Vector3(24, 0, 43), Vector3(21, 0, 25)
    ]
    for p in left_trees:
        _tree(p)
    for p in right_trees:
        _tree(p)

    # Rocks and broken fence pieces add landmarks along the approach.
    _box("RoadsideRockA", Vector3(-7.0, 0.45, 55), Vector3(1.8, 0.9, 1.4), Color(0.25, 0.25, 0.22))
    _box("RoadsideRockB", Vector3(7.2, 0.55, 33), Vector3(2.0, 1.1, 1.6), Color(0.23, 0.24, 0.22))
    for i in range(5):
        var z := 31.0 + float(i) * 2.0
        _box("BrokenFenceLeft", Vector3(-8.0, 0.65, z), Vector3(0.18, 1.3, 1.7), Color(0.20, 0.13, 0.08))

    # A simple abandoned vehicle silhouette beside the road, kept clear of the route.
    _box("AbandonedCarBody", Vector3(5.7, 0.72, 58), Vector3(2.2, 0.85, 4.0), Color(0.12, 0.15, 0.15))
    _box("AbandonedCarCabin", Vector3(5.7, 1.45, 58.1), Vector3(1.8, 0.8, 2.0), Color(0.09, 0.12, 0.13))
    _box("CarWindowFront", Vector3(5.7, 1.48, 57.05), Vector3(1.55, 0.52, 0.08), Color(0.07, 0.10, 0.12))
    _box("CarWindowBack", Vector3(5.7, 1.48, 59.15), Vector3(1.55, 0.52, 0.08), Color(0.07, 0.10, 0.12))

    # Entrance marker visible before the player reaches the village.
    _box("VillageEntrancePostL", Vector3(-5.8, 1.7, 23.0), Vector3(0.45, 3.4, 0.45), Color(0.18, 0.13, 0.09))
    _box("VillageEntrancePostR", Vector3(5.8, 1.7, 23.0), Vector3(0.45, 3.4, 0.45), Color(0.18, 0.13, 0.09))
    _box("VillageEntranceBeam", Vector3(0, 3.25, 23.0), Vector3(12.0, 0.45, 0.55), Color(0.17, 0.12, 0.08))
    _box("VillageSignBoard", Vector3(0, 2.35, 21.9), Vector3(3.8, 0.9, 0.18), Color(0.20, 0.14, 0.08))
    _box("VillageSignTextPlate", Vector3(0, 2.35, 21.78), Vector3(2.9, 0.48, 0.035), Color(0.34, 0.27, 0.16))
    for lamp_z in [49.0, 34.0]:
        _box("RoadLampPost", Vector3(-4.3, 2.0, lamp_z), Vector3(0.16, 4.0, 0.16), Color(0.12, 0.11, 0.09))
        _box("RoadLampArm", Vector3(-3.8, 3.8, lamp_z), Vector3(1.0, 0.12, 0.12), Color(0.12, 0.11, 0.09))
        _box("RoadLampHousing", Vector3(-3.35, 3.65, lamp_z), Vector3(0.42, 0.24, 0.42), Color(0.48, 0.36, 0.18))
    _box("RoadDebrisA", Vector3(3.1, 0.18, 44.0), Vector3(0.8, 0.35, 1.1), Color(0.24, 0.20, 0.15))
    _box("RoadDebrisB", Vector3(-2.8, 0.12, 38.0), Vector3(1.1, 0.22, 0.55), Color(0.17, 0.15, 0.12))

func _building(pos: Vector3, size: Vector3, color: Color) -> void:
    # Hollow house shell with a walkable doorway facing the central village lane.
    var wall := 0.42
    var door_width := 2.2
    var front_depth := size.z * 0.5
    var side_width := size.x * 0.5
    _box("HouseFloor", pos + Vector3(0, 0.08, 0), Vector3(size.x, 0.16, size.z), Color(0.20, 0.18, 0.15))
    _box("HouseBackWall", pos + Vector3(0, size.y * 0.5, -front_depth), Vector3(size.x, size.y, wall), color)
    _box("HouseLeftWall", pos + Vector3(-side_width, size.y * 0.5, 0), Vector3(wall, size.y, size.z), color.darkened(0.08))
    _box("HouseRightWall", pos + Vector3(side_width, size.y * 0.5, 0), Vector3(wall, size.y, size.z), color.darkened(0.08))
    var wing := (size.x - door_width) * 0.5
    _box("HouseFrontLeft", pos + Vector3(-(door_width + wing) * 0.5, size.y * 0.5, front_depth), Vector3(wing, size.y, wall), color.darkened(0.05))
    _box("HouseFrontRight", pos + Vector3((door_width + wing) * 0.5, size.y * 0.5, front_depth), Vector3(wing, size.y, wall), color.darkened(0.05))
    _box("HouseLintel", pos + Vector3(0, size.y - 0.35, front_depth), Vector3(door_width, 0.7, wall), color.darkened(0.12))
    _box("Roof", pos + Vector3(0, size.y + 0.25, 0), Vector3(size.x + 0.8, 0.5, size.z + 0.8), Color(0.13, 0.12, 0.11))
    # Interior clutter and readable exterior details.
    _box("InteriorTable", pos + Vector3(-size.x * 0.20, 0.55, -0.2), Vector3(1.6, 0.18, 1.0), Color(0.20, 0.13, 0.08))
    _box("InteriorCrate", pos + Vector3(size.x * 0.22, 0.45, -size.z * 0.20), Vector3(0.9, 0.9, 0.9), Color(0.29, 0.20, 0.12))
    _box("FrontWindowLeft", pos + Vector3(-size.x * 0.32, size.y * 0.62, front_depth + 0.24), Vector3(1.1, 0.9, 0.10), Color(0.07, 0.10, 0.11))
    _box("FrontWindowRight", pos + Vector3(size.x * 0.32, size.y * 0.62, front_depth + 0.24), Vector3(1.1, 0.9, 0.10), Color(0.07, 0.10, 0.11))

func _tree(pos: Vector3) -> void:
    _box("TreeTrunk", pos + Vector3(0, 1.2, 0), Vector3(0.55, 2.4, 0.55), Color(0.19, 0.12, 0.08))
    var crown := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 1.8
    mesh.height = 3.2
    crown.mesh = mesh
    crown.position = pos + Vector3(0, 3.3, 0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.10, 0.16, 0.12)
    crown.material_override = mat
    add_child(crown)

func _box(n: String, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = n
    body.position = pos
    var mesh := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mesh.mesh = bm
    var mat := _material_for_object(n, color)
    mesh.material_override = mat
    body.add_child(mesh)
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = size
    cs.shape = bs
    body.add_child(cs)
    add_child(body)
    return body

func _spawn_enemy(pos: Vector3, enemy_id: int) -> void:
    var enemy := CharacterBody3D.new()
    enemy.set_script(ENEMY_SCRIPT)
    enemy.enemy_id = enemy_id
    enemy.add_to_group("chapter_enemy")
    add_child(enemy)
    enemy.global_position = pos
    enemy.player = player
    enemy_nodes[enemy_id] = enemy
    enemy.defeated.connect(_on_enemy_defeated)

func _spawn_pickup(kind: String, pos: Vector3, amount: int, pickup_id: String) -> void:
    if collected_pickup_ids.has(pickup_id):
        return
    var item := Area3D.new()
    item.set_script(PICKUP_SCRIPT)
    item.add_to_group("chapter_pickup")
    item.kind = kind
    item.amount = amount
    item.pickup_id = pickup_id
    add_child(item)
    item.global_position = pos
    pickup_nodes[pickup_id] = item
    item.collected.connect(_on_pickup_collected)

func _process(_delta: float) -> void:
    research_horror_clock += _delta
    for alarm_light in get_tree().get_nodes_in_group("research_alarm_light"):
        if is_instance_valid(alarm_light):
            alarm_light.light_energy = 0.18 + absf(sin(research_horror_clock * 5.2)) * 0.95
    if player and exit_unlocked and player.global_position.z < -32.0 and not hospital_entered:
        hospital_entered = true
        story_stage = maxi(story_stage, 5)
        objective_text = "Search the reception desk for the WARD 13 access card."
        hud.update_objective(objective_text)
        _show_message("WARD 13 — Emergency power active. The hospital doors are open.")
        _save_checkpoint()
    if player and hospital_entered and player.global_position.z < -67.0 and not hospital_finale_seen:
        hospital_finale_seen = true
        objective_text = "Find the patient records in the archive room."
        hud.update_objective(objective_text)
        _show_message("MAYA (radio): This is where they kept the people who heard the signal.")
        _save_checkpoint()
    if player and player.global_position.z < 24.0 and objective_text == "Follow the forest road to reach the village.":
        objective_text = "Search the village for the old iron key."
        if hud:
            hud.update_objective(objective_text)
            hud.show_message("MAYA (radio): The village... I can see the church. Please tell me you are there.")
        story_stage = maxi(story_stage, 1)
        _save_checkpoint()

func _on_pickup_collected(kind: String, amount: int, pickup_id: String) -> void:
    if not collected_pickup_ids.has(pickup_id):
        collected_pickup_ids.append(pickup_id)
    pickup_nodes.erase(pickup_id)
    if kind == "ammo":
        player.add_ammo(amount)
        _show_message("Ammo collected.")
        _save_checkpoint()
    elif kind == "herb":
        player.heal(amount)
        _show_message("First-aid herb used.")
        _save_checkpoint()
    elif kind == "key":
        has_iron_key = true
        story_stage = maxi(story_stage, 2)
        objective_text = "Find the generator fuse near the eastern sheds."
        hud.update_objective(objective_text)
        _show_message("A name is scratched into the key: ELIAS VENN. Maya whispers: That was my father's name...")
        _save_checkpoint()
    elif kind == "fuse":
        has_generator_fuse = true
        story_stage = maxi(story_stage, 3)
        objective_text = "Restore power at the generator beside the eastern wall."
        hud.update_objective(objective_text)
        _show_message("MAYA (radio): Dad said the generator fed the old clinic. Don't go inside if the lights come on.")
        _save_checkpoint()

func _try_interact() -> void:
    var px_global := player.global_position.x
    var pz_global := player.global_position.z
    var station_door_distance := Vector2(px_global, pz_global - (-113.6)).length()
    var alpha_distance := Vector2(px_global + 10.5, pz_global - (-126.0)).length()
    var beta_distance := Vector2(px_global - 10.5, pz_global - (-126.0)).length()
    var relay_distance := Vector2(px_global, pz_global - (-137.0)).length()
    var core_distance := Vector2(px_global, pz_global - (-147.5)).length()
    var escape_hatch_distance := Vector2(px_global, pz_global - (-168.0)).length()

    if station_door_distance < 4.5 and not research_station_entered:
        if not hospital_recording_heard:
            _show_message("PROJECT ECHO ACCESS DENIED. The station requires Elias's final recording authorization.")
        else:
            research_station_entered = true
            var security_door := get_node_or_null("ResearchStationSecurityDoor")
            if security_door:
                security_door.queue_free()
            objective_text = "Search both research labs for the Alpha and Beta experiment logs."
            hud.update_objective(objective_text)
            _show_message("PROJECT ECHO — AUTHORIZED. The sealed station door unlocks. Emergency containment is failing.")
            _save_checkpoint()
        return

    if research_station_entered and not research_station_complete:
        if alpha_distance < 4.2 and not research_log_alpha_found:
            research_log_alpha_found = true
            _show_message("RESEARCH LOG ALPHA: The Echo does not erase memories. It replaces the emotional meaning attached to them. Subject 014 resisted the first overwrite.")
            if research_log_beta_found:
                objective_text = "Restore backup power at the central relay, then reach the Echo core."
            else:
                objective_text = "Find the Beta experiment log in the observation lab."
            hud.update_objective(objective_text)
            _save_checkpoint()
            return
        if beta_distance < 4.2 and not research_log_beta_found:
            research_log_beta_found = true
            _show_message("RESEARCH LOG BETA: Dr. Nadir ordered a full restart. Elias sabotaged the primary feed; the backup relay is the only remaining power source.")
            if research_log_alpha_found:
                objective_text = "Restore backup power at the central relay, then reach the Echo core."
            else:
                objective_text = "Find the Alpha experiment log in the west laboratory."
            hud.update_objective(objective_text)
            _save_checkpoint()
            return
        if relay_distance < 4.0 and not research_backup_power_restored:
            if not research_log_alpha_found or not research_log_beta_found:
                _show_message("BACKUP RELAY LOCKED. Two experiment logs are required to verify the shutdown sequence.")
            else:
                research_backup_power_restored = true
                objective_text = "The Echo core is online. Reach the containment chamber and shut it down."
                hud.update_objective(objective_text)
                _show_message("BACKUP POWER RESTORED. The chamber lights turn on. A warning repeats: DO NOT RESTART THE ECHO.")
                _save_checkpoint()
            return
        if core_distance < 5.0 and not research_core_disabled:
            if not research_backup_power_restored:
                _show_message("The core is isolated. Restore backup power at the central relay first.")
            else:
                research_core_disabled = true
                research_station_complete = true
                story_stage = maxi(story_stage, 7)
                var station_exit := get_node_or_null("ResearchStationExitHatch")
                if station_exit:
                    station_exit.queue_free()
                objective_text = "Escape the research station. Follow the tunnel to the surface hatch."
                hud.update_objective(objective_text)
                _show_message("ADAM: This ends now. PROJECT ECHO shutdown confirmed. MAYA (radio): Adam... I'm here. Please find me.")
                _save_checkpoint()
            return
        if core_distance < 5.0 and research_core_disabled:
            _show_message("The Echo core is silent. Follow the green emergency lights to the surface hatch.")
            return
    if research_station_entered and research_core_disabled and escape_hatch_distance < 4.5 and not research_escape_complete:
        research_escape_complete = true
        objective_text = "PROJECT ECHO shutdown complete. Chapter Two — The Buried Signal — complete."
        hud.update_objective(objective_text)
        var surface_hatch := get_node_or_null("ResearchSurfaceHatch")
        if surface_hatch:
            surface_hatch.queue_free()
        _show_message("ADAM reaches the forest surface. Behind him, the station falls silent. MAYA: You found me. The signal is gone... for now.")
        hud.show_end_screen()
        _save_checkpoint()
        return

    if hospital_entered:
        var px := player.global_position.x
        var pz := player.global_position.z
        var reception_distance := Vector2(px, pz - (-50.5)).length()
        var archive_distance := Vector2(px, pz - (-69.0)).length()
        var basement_door_distance := Vector2(px, pz - (-71.7)).length()
        var recorder_distance := Vector2(px, pz - (-91.5)).length()

        if reception_distance < 4.0 and not hospital_records_found:
            hospital_records_found = true
            objective_text = "Search the archive counter for Maya's patient record."
            hud.update_objective(objective_text)
            _show_message("ACCESS CARD FOUND. Reception log: MAYA VENN — SUBJECT 014. The signal responds to memory, not sound.")
            _save_checkpoint()
            return

        if archive_distance < 4.5 and hospital_records_found and not hospital_archive_read:
            hospital_archive_read = true
            objective_text = "Use the access card at the basement door."
            hud.update_objective(objective_text)
            _show_message("PATIENT FILE: Maya was transferred below WARD 13. Elias Venn signed the transfer. A note reads: DO NOT PLAY THE TAPE.")
            _save_checkpoint()
            return
        if archive_distance < 4.5 and not hospital_records_found:
            _show_message("The archive files are secured. Search reception for an access card.")
            return

        if basement_door_distance < 4.0 and not hospital_basement_unlocked:
            if not hospital_records_found:
                _show_message("Electronic lock: ACCESS CARD REQUIRED. The reception desk may have one.")
            elif not hospital_archive_read:
                _show_message("The basement lock needs the patient-file authorization code. Check the archive.")
            else:
                hospital_basement_unlocked = true
                var basement_door := get_node_or_null("BasementDoor")
                if basement_door:
                    basement_door.queue_free()
                objective_text = "Enter the basement and find Elias's tape recorder."
                hud.update_objective(objective_text)
                _show_message("ACCESS ACCEPTED. The heavy basement door releases with a metallic click.")
                _save_checkpoint()
            return

        if recorder_distance < 4.0 and hospital_basement_unlocked and not hospital_recording_heard:
            hospital_recording_heard = true
            _show_message("ELIAS (recording): Maya, if this reaches you, the station is beneath the old forest. Nader used the Echo to overwrite memories. I tried to shut it down. Do not let him restart it.")
            objective_text = "Leave WARD 13 and follow the forest route to the research station."
            hud.update_objective(objective_text)
            story_stage = maxi(story_stage, 6)
            _save_checkpoint()
            return
        if recorder_distance < 4.0 and hospital_recording_heard:
            _show_message("The tape has ended. The label reads: ELIAS VENN — PROJECT ECHO / FINAL WARNING.")
            return

        if pz < -73.0 and not hospital_basement_unlocked:
            _show_message("The basement access remains locked. Search reception, then read the patient file in the archive.")
            return

    var generator_distance := Vector2(player.global_position.x - generator_position.x, player.global_position.z - generator_position.z).length()
    var gate_distance := Vector2(player.global_position.x, player.global_position.z + 25.3).length()
    if generator_distance < 4.0 and not exit_unlocked:
        if not has_iron_key:
            _show_message("The generator panel is locked. Find the old iron key first.")
        elif not has_generator_fuse:
            _show_message("The generator is missing its fuse. Search the eastern sheds.")
        else:
            exit_unlocked = true
            story_stage = maxi(story_stage, 4)
            objective_text = "The north gate has power. Escape through the gate."
            if is_instance_valid(exit_gate):
                exit_gate.queue_free()
            hud.update_objective(objective_text)
            _show_message("The generator roars to life. Beyond the gate, a clinic sign flickers on: WARD 13.")
            _save_checkpoint()
        return
    if gate_distance < 6.0:
        if exit_unlocked:
            if not chapter_one_complete:
                chapter_one_complete = true
                story_stage = maxi(story_stage, 5)
                objective_text = "Chapter One complete. Continue north to WARD 13."
                hud.update_objective(objective_text)
                _show_message("MAYA (radio): You made it out... but the clinic just called your name. Chapter One: The Silent Village — complete.")
                hud.show_end_screen()
                _save_checkpoint()
            else:
                _show_message("WARD 13 waits beyond the north road. Chapter One is complete.")
        else:
            _show_message("The north gate is dead. Restore power at the generator.")
    else:
        _show_message("Search the village, collect the key and fuse, then restore generator power.")

func _on_health_changed(value: int) -> void:
    if hud:
        hud.update_health(value)
    if value <= 0:
        hud.show_game_over()

func _on_ammo_changed(current: int, reserve: int) -> void:
    if hud:
        hud.update_ammo(current, reserve)

func _show_message(value: String) -> void:
    if hud:
        hud.show_message(value)

func _on_enemy_defeated(enemy_id: int) -> void:
    if not defeated_enemy_ids.has(enemy_id):
        defeated_enemy_ids.append(enemy_id)
    enemy_nodes.erase(enemy_id)
    defeated_enemies = defeated_enemy_ids.size()
    enemies_remaining = maxi(0, total_enemies - defeated_enemies)
    _show_message("Threat neutralized. %d remaining." % enemies_remaining)
    if enemies_remaining == 0 and objective_text.find("key") >= 0:
        _show_message("The village is quiet. Search for the iron key.")
    _save_checkpoint()

func _save_checkpoint() -> void:
    if player == null:
        return
    var data := {
        "version": 5,
        "player_position": [player.global_position.x, player.global_position.y, player.global_position.z],
        "health": player.health,
        "ammo": player.ammo,
        "reserve_ammo": player.reserve_ammo,
        "exit_unlocked": exit_unlocked,
        "has_iron_key": has_iron_key,
        "has_generator_fuse": has_generator_fuse,
        "objective": objective_text,
        "defeated_enemies": defeated_enemies,
        "defeated_enemy_ids": defeated_enemy_ids,
        "collected_pickup_ids": collected_pickup_ids,
        "story_stage": story_stage,
        "hospital_entered": hospital_entered,
        "hospital_records_found": hospital_records_found,
        "hospital_basement_unlocked": hospital_basement_unlocked,
        "hospital_finale_seen": hospital_finale_seen,
        "hospital_archive_read": hospital_archive_read,
        "hospital_recording_heard": hospital_recording_heard,
        "research_station_entered": research_station_entered,
        "research_log_alpha_found": research_log_alpha_found,
        "research_log_beta_found": research_log_beta_found,
        "research_backup_power_restored": research_backup_power_restored,
        "research_core_disabled": research_core_disabled,
        "research_station_complete": research_station_complete,
        "research_escape_complete": research_escape_complete,
        "chapter_one_complete": chapter_one_complete
    }
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))
        file.close()
        _show_message("Checkpoint saved.")

func _load_checkpoint(show_feedback: bool = true) -> void:
    if player == null or not FileAccess.file_exists(SAVE_PATH):
        if show_feedback:
            _show_message("No checkpoint found yet.")
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        if show_feedback:
            _show_message("Checkpoint could not be opened.")
        return
    var parsed = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY or not [1, 2, 3, 4, 5].has(int(parsed.get("version", 0))):
        if show_feedback:
            _show_message("Checkpoint data is invalid.")
        return
    var coords = parsed.get("player_position", [0.0, 0.2, 64.0])
    if coords is Array and coords.size() == 3:
        player.global_position = Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
    player.health = clampi(int(parsed.get("health", 100)), 0, 100)
    player.ammo = clampi(int(parsed.get("ammo", 12)), 0, 12)
    player.reserve_ammo = maxi(0, int(parsed.get("reserve_ammo", 48)))
    exit_unlocked = bool(parsed.get("exit_unlocked", false))
    has_iron_key = bool(parsed.get("has_iron_key", exit_unlocked))
    has_generator_fuse = bool(parsed.get("has_generator_fuse", exit_unlocked))
    objective_text = str(parsed.get("objective", objective_text))
    story_stage = clampi(int(parsed.get("story_stage", 0)), 0, 7)
    hospital_entered = bool(parsed.get("hospital_entered", false))
    hospital_records_found = bool(parsed.get("hospital_records_found", false))
    hospital_basement_unlocked = bool(parsed.get("hospital_basement_unlocked", false))
    hospital_finale_seen = bool(parsed.get("hospital_finale_seen", false))
    hospital_archive_read = bool(parsed.get("hospital_archive_read", false))
    hospital_recording_heard = bool(parsed.get("hospital_recording_heard", false))
    research_station_entered = bool(parsed.get("research_station_entered", false))
    research_log_alpha_found = bool(parsed.get("research_log_alpha_found", false))
    research_log_beta_found = bool(parsed.get("research_log_beta_found", false))
    research_backup_power_restored = bool(parsed.get("research_backup_power_restored", false))
    research_core_disabled = bool(parsed.get("research_core_disabled", false))
    research_station_complete = bool(parsed.get("research_station_complete", false))
    research_escape_complete = bool(parsed.get("research_escape_complete", false))
    chapter_one_complete = bool(parsed.get("chapter_one_complete", story_stage >= 5 and exit_unlocked))
    if research_station_entered:
        var saved_station_door := get_node_or_null("ResearchStationSecurityDoor")
        if saved_station_door:
            saved_station_door.queue_free()
    if research_core_disabled:
        var saved_station_exit := get_node_or_null("ResearchStationExitHatch")
        if saved_station_exit:
            saved_station_exit.queue_free()
    if research_escape_complete:
        var saved_surface_hatch := get_node_or_null("ResearchSurfaceHatch")
        if saved_surface_hatch:
            saved_surface_hatch.queue_free()
    defeated_enemies = maxi(0, int(parsed.get("defeated_enemies", 0)))
    defeated_enemy_ids.clear()
    var saved_enemy_ids = parsed.get("defeated_enemy_ids", [])
    if saved_enemy_ids is Array:
        for value in saved_enemy_ids:
            var enemy_id := int(value)
            if enemy_id >= 0 and enemy_id < 4 and not defeated_enemy_ids.has(enemy_id):
                defeated_enemy_ids.append(enemy_id)
    # Migrate older count-only checkpoints deterministically.
    if defeated_enemy_ids.is_empty() and defeated_enemies > 0:
        for i in range(mini(defeated_enemies, 4)):
            defeated_enemy_ids.append(i)
    defeated_enemies = defeated_enemy_ids.size()
    collected_pickup_ids.clear()
    var saved_pickups = parsed.get("collected_pickup_ids", [])
    if saved_pickups is Array:
        for value in saved_pickups:
            var pickup_id := str(value)
            if not collected_pickup_ids.has(pickup_id):
                collected_pickup_ids.append(pickup_id)
    if exit_unlocked and is_instance_valid(exit_gate):
        exit_gate.queue_free()
    if hospital_basement_unlocked:
        var basement_door := get_node_or_null("BasementDoor")
        if basement_door:
            basement_door.queue_free()
    elif not exit_unlocked and not is_instance_valid(exit_gate):
        exit_gate = _box("ExitGate", Vector3(0, 2.0, -25.3), Vector3(7, 4, 0.6), Color(0.10, 0.10, 0.09))
    player.health_changed.emit(player.health)
    player.ammo_changed.emit(player.ammo, player.reserve_ammo)
    if hud:
        hud.update_status(player.health, player.ammo, player.reserve_ammo, objective_text)
        _rebuild_dynamic_world()
    if show_feedback:
        _show_message("Checkpoint loaded.")

func _rebuild_dynamic_world() -> void:
    for node in get_tree().get_nodes_in_group("chapter_enemy"):
        node.queue_free()
    for node in get_tree().get_nodes_in_group("chapter_pickup"):
        node.queue_free()
    enemy_nodes.clear()
    pickup_nodes.clear()
    var positions := [
        Vector3(-8, 0.2, -4),
        Vector3(7, 0.2, -7),
        Vector3(0, 0.2, -15),
        Vector3(13, 0.2, 5)
    ]
    total_enemies = positions.size()
    defeated_enemies = defeated_enemy_ids.size()
    enemies_remaining = total_enemies - defeated_enemies
    for i in range(total_enemies):
        if not defeated_enemy_ids.has(i):
            _spawn_enemy(positions[i], i)
    _spawn_pickup("ammo", Vector3(-5, 0.35, 5), 12, "ammo_west")
    _spawn_pickup("ammo", Vector3(10, 0.35, -1), 12, "ammo_east")
    _spawn_pickup("herb", Vector3(5, 0.35, 9), 30, "herb_square")
    if not has_iron_key:
        _spawn_pickup("key", Vector3(-11, 0.35, -12), 1, "iron_key")
    if not has_generator_fuse:
        _spawn_pickup("fuse", Vector3(20.0, 0.35, -7.0), 1, "generator_fuse")
