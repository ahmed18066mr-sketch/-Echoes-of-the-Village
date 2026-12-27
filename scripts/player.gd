extends CharacterBody3D

signal health_changed(value: int)
signal ammo_changed(current: int, reserve: int)
signal message(value: String)

@export var walk_speed := 4.0
@export var sprint_speed := 6.0
@export var acceleration := 16.0
@export var gravity := 20.0
@export var mouse_sensitivity := 0.003
var health := 100
var ammo := 12
var reserve_ammo := 48
var is_aiming := false
var is_sprinting := false
var move_input := Vector2.ZERO
var look_input := Vector2.ZERO
var yaw := 0.0
var pitch := -0.12
var fire_cooldown := 0.0
var camera: Camera3D
var camera_pivot: Node3D
var weapon_mesh: MeshInstance3D

func _ready() -> void:
    _create_character()
    _create_camera()
    _create_weapon()
    health_changed.emit(health)
    ammo_changed.emit(ammo, reserve_ammo)

func _create_character() -> void:
    var visual := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.36
    capsule.height = 1.65
    visual.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.16, 0.25, 0.30)
    visual.material_override = mat
    visual.position.y = 0.85
    add_child(visual)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.36
    shape.height = 1.7
    collision.shape = shape
    collision.position.y = 0.85
    add_child(collision)

func _create_camera() -> void:
    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 1.48, 0)
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0.82, 0.32, 4.0)
    camera.fov = 72.0
    camera.current = true
    camera_pivot.add_child(camera)
    _update_camera()

func _create_weapon() -> void:
    weapon_mesh = MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.12, 0.12, 0.58)
    weapon_mesh.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.08, 0.09, 0.10)
    weapon_mesh.material_override = mat
    weapon_mesh.position = Vector3(0.34, -0.28, -0.62)
    camera.add_child(weapon_mesh)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        add_look_input(event.relative)
    elif event is InputEventScreenDrag:
        if event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
            add_look_input(event.relative * 1.4)
    elif event.is_action_pressed("shoot"):
        shoot()
    elif event.is_action_pressed("reload"):
        reload_weapon()
    elif event.is_action_pressed("aim"):
        set_aiming(true)
    elif event.is_action_released("aim"):
        set_aiming(false)

func _physics_process(delta: float) -> void:
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    if look_input.length() > 0.0:
        yaw -= look_input.x * mouse_sensitivity
        pitch = clampf(pitch - look_input.y * mouse_sensitivity, -0.72, 0.32)
        look_input = Vector2.ZERO
        _update_camera()

    var keys := Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    )
    var input := move_input if move_input.length() > 0.05 else keys
    input = input.limit_length(1.0)
    var forward := Vector3(-sin(yaw), 0, -cos(yaw))
    var right := Vector3(cos(yaw), 0, -sin(yaw))
    var direction := (right * input.x + forward * input.y).normalized()
    var speed := sprint_speed if is_sprinting or Input.is_action_pressed("sprint") else walk_speed
    if is_aiming:
        speed *= 0.68
    velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * delta)
    velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * delta)
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = -0.15
    move_and_slide()
    if direction.length() > 0.1 and not is_aiming:
        rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 10.0)
    elif is_aiming:
        rotation.y = yaw
    if camera:
        camera.fov = lerpf(camera.fov, 54.0 if is_aiming else 72.0, delta * 8.0)

func set_move_input(value: Vector2) -> void:
    move_input = value

func add_look_input(value: Vector2) -> void:
    look_input += value

func set_aiming(value: bool) -> void:
    is_aiming = value

func set_sprinting(value: bool) -> void:
    is_sprinting = value

func _update_camera() -> void:
    if camera_pivot:
        camera_pivot.rotation.y = yaw - rotation.y
        camera_pivot.rotation.x = pitch

func shoot() -> void:
    if fire_cooldown > 0.0:
        return
    if ammo <= 0:
        message.emit("Out of ammo. Reload.")
        return
    ammo -= 1
    fire_cooldown = 0.28
    ammo_changed.emit(ammo, reserve_ammo)
    var origin := camera.global_position
    var direction := -camera.global_transform.basis.z
    var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 65.0)
    query.exclude = [self]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var target = hit.get("collider")
        if target and target.has_method("take_damage"):
            target.take_damage(40)
    # Short muzzle flash using a temporary light.
    var flash := OmniLight3D.new()
    flash.light_color = Color(1.0, 0.72, 0.35)
    flash.light_energy = 1.8
    flash.omni_range = 3.0
    camera.add_child(flash)
    flash.position = Vector3(0.35, -0.25, -0.85)
    get_tree().create_timer(0.06).timeout.connect(flash.queue_free)

func reload_weapon() -> void:
    if ammo >= 12 or reserve_ammo <= 0:
        message.emit("Cannot reload.")
        return
    var needed := 12 - ammo
    var loaded := mini(needed, reserve_ammo)
    ammo += loaded
    reserve_ammo -= loaded
    ammo_changed.emit(ammo, reserve_ammo)
    message.emit("Reloaded.")

func add_ammo(amount: int) -> void:
    reserve_ammo += amount
    ammo_changed.emit(ammo, reserve_ammo)

func heal(amount: int) -> void:
    health = mini(100, health + amount)
    health_changed.emit(health)

func take_damage(amount: int) -> void:
    health = maxi(0, health - amount)
    health_changed.emit(health)
