extends CharacterBody3D

signal defeated(enemy_id: int)
@export var enemy_id := -1

@export var move_speed := 1.55
@export var attack_range := 1.55
@export var attack_damage := 8
var health := 100
var player: Node3D
var attack_timer := 0.0
var hit_flash := 0.0
var visual: MeshInstance3D

func _ready() -> void:
    if player == null:
        player = get_tree().get_first_node_in_group("player")
    visual = MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.40
    capsule.height = 1.8
    visual.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.34, 0.25, 0.20)
    mat.roughness = 1.0
    visual.material_override = mat
    visual.position.y = 0.9
    add_child(visual)
    var col := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.40
    shape.height = 1.8
    col.shape = shape
    col.position.y = 0.9
    add_child(col)

func _physics_process(delta: float) -> void:
    attack_timer = maxf(0.0, attack_timer - delta)
    if player == null or not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player")
        return
    var offset := player.global_position - global_position
    offset.y = 0.0
    var distance := offset.length()
    if distance > attack_range:
        var direction := offset.normalized()
        velocity.x = move_toward(velocity.x, direction.x * move_speed, 5.0 * delta)
        velocity.z = move_toward(velocity.z, direction.z * move_speed, 5.0 * delta)
        if distance > 0.1:
            look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z))
    else:
        velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
        if attack_timer <= 0.0 and player.has_method("take_damage"):
            player.take_damage(attack_damage)
            attack_timer = 1.25
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = -0.1
    move_and_slide()

func take_damage(amount: int) -> void:
    health -= amount
    if visual:
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.65, 0.20, 0.16)
        visual.material_override = mat
        get_tree().create_timer(0.12).timeout.connect(_restore_color)
    if health <= 0:
        defeated.emit(enemy_id)
        queue_free()

func _restore_color() -> void:
    if visual and is_instance_valid(visual):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.34, 0.25, 0.20)
        visual.material_override = mat
