extends Area3D

signal collected(kind: String, amount: int, pickup_id: String)
@export var pickup_id := ""
@export_enum("ammo", "herb", "key", "fuse") var kind := "ammo"
@export var amount := 12
var bob_time := 0.0
var mesh_instance: MeshInstance3D

func _ready() -> void:
    var mesh := MeshInstance3D.new()
    mesh_instance = mesh
    var shape_mesh: Mesh
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    if kind == "ammo":
        var box := BoxMesh.new()
        box.size = Vector3(0.42, 0.22, 0.26)
        shape_mesh = box
        mat.albedo_color = Color(0.75, 0.58, 0.22)
    elif kind == "herb":
        var sphere := SphereMesh.new()
        sphere.radius = 0.28
        sphere.height = 0.56
        shape_mesh = sphere
        mat.albedo_color = Color(0.22, 0.65, 0.28)
    elif kind == "fuse":
        var fuse_mesh := BoxMesh.new()
        fuse_mesh.size = Vector3(0.22, 0.42, 0.22)
        shape_mesh = fuse_mesh
        mat.albedo_color = Color(0.22, 0.72, 0.82)
    else:
        var key_mesh := BoxMesh.new()
        key_mesh.size = Vector3(0.18, 0.55, 0.12)
        shape_mesh = key_mesh
        mat.albedo_color = Color(0.85, 0.68, 0.25)
    mesh.mesh = shape_mesh
    mesh.material_override = mat
    add_child(mesh)
    var collision := CollisionShape3D.new()
    var sphere_shape := SphereShape3D.new()
    sphere_shape.radius = 1.05
    collision.shape = sphere_shape
    add_child(collision)
    body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
    bob_time += delta
    if mesh_instance:
        mesh_instance.position.y = 0.20 + sin(bob_time * 2.5) * 0.10
        mesh_instance.rotation.y += delta * 0.8

func _on_body_entered(body: Node3D) -> void:
    if body.is_in_group("player"):
        collected.emit(kind, amount, pickup_id)
        queue_free()
