extends CharacterBody3D

signal died

var target: Node3D
var health := 100
var move_speed := 2.5
var attack_timer := 0.0
var ranged_timer := 0.0

func _ready():
    var visual := MeshInstance3D.new()
    var capsule_mesh := CapsuleMesh.new()
    capsule_mesh.radius = 0.38
    capsule_mesh.height = 1.8
    visual.mesh = capsule_mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.22, 0.29, 0.22)
    visual.material_override = material
    add_child(visual)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 1.8
    collision.shape = shape
    add_child(collision)

func _physics_process(delta):
    if not is_instance_valid(target):
        return

    attack_timer -= delta
    ranged_timer -= delta
    var distance := global_position.distance_to(target.global_position)
    var direction := target.global_position - global_position
    direction.y = 0.0
    var flat_direction := direction.normalized()

    if distance > 24.0 and distance < 36.0:
        velocity.x = flat_direction.x * move_speed
        velocity.z = flat_direction.z * move_speed
    elif distance <= 24.0 and distance > 7.0:
        velocity.x = 0.0
        velocity.z = 0.0
        if ranged_timer <= 0.0:
            target.call("take_damage", 4)
            ranged_timer = 2.2
    elif distance <= 7.0:
        velocity.x = 0.0
        velocity.z = 0.0
        if attack_timer <= 0.0:
            target.call("take_damage", 8)
            attack_timer = 1.0
    else:
        velocity.x = 0.0
        velocity.z = 0.0

    if not is_on_floor():
        velocity.y -= 22.0 * delta
    else:
        velocity.y = 0.0
    move_and_slide()

    if flat_direction.length() > 0.1:
        look_at(global_position + flat_direction, Vector3.UP)

func take_damage(amount: int):
    health -= amount
    if health <= 0:
        died.emit()
        queue_free()
