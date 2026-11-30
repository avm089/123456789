extends CharacterBody3D

var health := 100
var gm_invincible := false
var move_speed := 6.0
var yaw := 0.0
var pitch := 0.0
var mobile_move := Vector2.ZERO
var move_touch_id := -1
var move_touch_origin := Vector2.ZERO
var is_crouching := false
var is_aiming := false
var jump_requested := false
var standing_height := 1.7
var crouch_height := 1.1

func _ready():
    var collision := CollisionShape3D.new()
    collision.name = "BodyCollision"
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = standing_height
    collision.shape = capsule
    add_child(collision)

    var camera := Camera3D.new()
    camera.name = "Camera3D"
    camera.position = Vector3(0, 0.55, 0)
    camera.current = true
    add_child(camera)

func _physics_process(delta: float) -> void:
    var input_vector: Vector2 = mobile_move
    if Input.is_key_pressed(KEY_W): input_vector.y -= 1.0
    if Input.is_key_pressed(KEY_S): input_vector.y += 1.0
    if Input.is_key_pressed(KEY_A): input_vector.x -= 1.0
    if Input.is_key_pressed(KEY_D): input_vector.x += 1.0
    input_vector = input_vector.limit_length(1.0)

    var direction: Vector3 = (global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
    var speed: float = move_speed * (0.55 if is_crouching else 1.0)
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed

    if not is_on_floor():
        velocity.y -= 22.0 * delta
    else:
        velocity.y = 0.0
        if jump_requested:
            velocity.y = 7.0
    jump_requested = false
    move_and_slide()

func _input(event):
    if event is InputEventMouseMotion:
        yaw -= event.relative.x * 0.0025
        pitch = clamp(pitch - event.relative.y * 0.0025, -1.2, 1.2)
        _apply_look()
    elif event is InputEventScreenTouch:
        if event.pressed and event.position.x < get_viewport().size.x * 0.42 and move_touch_id == -1:
            move_touch_id = event.index
            move_touch_origin = event.position
            mobile_move = Vector2.ZERO
        elif not event.pressed and event.index == move_touch_id:
            move_touch_id = -1
            mobile_move = Vector2.ZERO
    elif event is InputEventScreenDrag:
        if event.index == move_touch_id:
            var drag_delta: Vector2 = event.position - move_touch_origin
            drag_delta /= 75.0
            mobile_move = Vector2(clamp(drag_delta.x, -1.0, 1.0), clamp(drag_delta.y, -1.0, 1.0))
        elif event.position.x > get_viewport().size.x * 0.42:
            yaw -= event.relative.x * 0.004
            pitch = clamp(pitch - event.relative.y * 0.004, -1.2, 1.2)
            _apply_look()

func _apply_look():
    rotation.y = yaw
    $Camera3D.rotation.x = pitch

func jump():
    if is_on_floor():
        jump_requested = true

func toggle_crouch():
    is_crouching = not is_crouching
    var capsule := $BodyCollision.shape as CapsuleShape3D
    capsule.height = crouch_height if is_crouching else standing_height
    $Camera3D.position.y = 0.25 if is_crouching else 0.55

func toggle_aim():
    is_aiming = not is_aiming
    $Camera3D.fov = 48.0 if is_aiming else 75.0

func take_damage(amount: int):
    if gm_invincible:
        return
    health = maxi(0, health - amount)
    if health == 0:
        health = 100
        global_position = Vector3(0, 1.2, 25)
