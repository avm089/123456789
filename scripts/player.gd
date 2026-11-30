extends CharacterBody3D
var health := 100
var move_speed := 6.0
var yaw := 0.0
var pitch := 0.0

func _ready():
    var collision = CollisionShape3D.new()
    var capsule = CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.7
    collision.shape = capsule
    add_child(collision)
    var camera = Camera3D.new()
    camera.name = "Camera3D"
    camera.position = Vector3(0,0.55,0)
    camera.current = true
    add_child(camera)

func _physics_process(delta):
    var input_vector = Vector2.ZERO
    if Input.is_key_pressed(KEY_W): input_vector.y -= 1
    if Input.is_key_pressed(KEY_S): input_vector.y += 1
    if Input.is_key_pressed(KEY_A): input_vector.x -= 1
    if Input.is_key_pressed(KEY_D): input_vector.x += 1
    input_vector = input_vector.normalized()
    var direction = (global_transform.basis * Vector3(input_vector.x,0,input_vector.y)).normalized()
    velocity.x = direction.x * move_speed
    velocity.z = direction.z * move_speed
    if not is_on_floor():
        velocity.y -= 22.0 * delta
    else:
        velocity.y = 0
    move_and_slide()

func _unhandled_input(event):
    if event is InputEventMouseMotion:
        yaw -= event.relative.x * 0.0025
        pitch = clamp(pitch-event.relative.y*0.0025,-1.2,1.2)
        rotation.y = yaw
        $Camera3D.rotation.x = pitch
    elif event is InputEventScreenDrag and event.position.x > get_viewport().size.x * 0.4:
        yaw -= event.relative.x * 0.004
        pitch = clamp(pitch-event.relative.y*0.004,-1.2,1.2)
        rotation.y = yaw
        $Camera3D.rotation.x = pitch

func take_damage(amount: int):
    health = maxi(0,health-amount)
    if health == 0:
        health = 100
        global_position = Vector3(0,1.2,25)
