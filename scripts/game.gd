extends Node3D
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
var player
var enemies: Array[Node3D] = []
var mode := "battle"
var ammo := 30
var reserve_ammo := 120
var kills := 0
var loot := 0
var capture_progress := 0.0
var battle_won := false
var menu_layer: CanvasLayer
var hud_layer: CanvasLayer
var status_label: Label

func _ready():
    _build_world()
    _build_ui()
    menu_layer.visible = true
    hud_layer.visible = false

func _build_world():
    var world = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.55, 0.58, 0.60)
    world.environment = env
    add_child(world)
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-45, -30, 0)
    sun.light_energy = 1.3
    add_child(sun)
    _add_box("Ground", Vector3(0,-0.5,0), Vector3(90,1,90), Color(0.32,0.31,0.27))
    _add_box("Warehouse", Vector3(0,2.5,-22), Vector3(18,6,10), Color(0.35,0.38,0.37))
    _add_box("CaptureZone", Vector3(0,0.03,-4), Vector3(8,0.08,8), Color(0.65,0.43,0.12))
    _add_box("ExtractionZone", Vector3(0,0.04,34), Vector3(10,0.08,10), Color(0.12,0.55,0.30))
    for i in range(8):
        _add_box("Cover", Vector3(-24+(i%4)*16,1,-8+int(i/4)*24), Vector3(5,2,2), Color(0.42,0.43,0.40))
    for i in range(6):
        _add_box("Container", Vector3(-20+i*8,1.5,15), Vector3(6,3,3), Color(0.24,0.34,0.31))
    for i in range(5):
        _add_loot_pickup(Vector3(-16 + i * 8, 0.7, 4 + (i % 2) * 8))

func _add_loot_pickup(pos: Vector3):
    var area := Area3D.new()
    area.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.9, 0.7, 0.9)
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.75, 0.58, 0.18)
    material.metallic = 0.35
    mesh_instance.material_override = material
    area.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.4, 1.2, 1.4)
    collision.shape = shape
    area.add_child(collision)
    area.body_entered.connect(func(body):
        if body == player and mode == "extraction":
            var value := randi_range(120, 450)
            loot += value
            area.queue_free()
    )
    add_child(area)

func _add_box(label: String, pos: Vector3, dimensions: Vector3, tint: Color):
    var body = StaticBody3D.new()
    body.name = label
    body.position = pos
    var visual = MeshInstance3D.new()
    var mesh = BoxMesh.new()
    mesh.size = dimensions
    visual.mesh = mesh
    var material = StandardMaterial3D.new()
    material.albedo_color = tint
    visual.material_override = material
    body.add_child(visual)
    var collision = CollisionShape3D.new()
    var shape = BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _build_ui():
    menu_layer = CanvasLayer.new()
    add_child(menu_layer)
    var panel = ColorRect.new()
    panel.color = Color(0.025,0.04,0.05,0.96)
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(panel)
    var column = VBoxContainer.new()
    column.set_anchors_preset(Control.PRESET_CENTER)
    column.position = Vector2(-210,-130)
    column.size = Vector2(420,260)
    panel.add_child(column)
    var heading = Label.new()
    heading.text = "DELTA / WARZONE OFFLINE"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",25)
    column.add_child(heading)
    _add_menu_button(column,"全面战场 · 据点攻防","battle")
    _add_menu_button(column,"烽火地带 · 搜刮撤离","extraction")
    var note = Label.new()
    note.text = "离线单人原型 · WASD移动 / 鼠标视角"
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(note)
    hud_layer = CanvasLayer.new()
    add_child(hud_layer)
    var root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud_layer.add_child(root)
    status_label = Label.new()
    status_label.position = Vector2(20,18)
    status_label.add_theme_font_size_override("font_size",19)
    root.add_child(status_label)
    var stick_hint = Panel.new()
    stick_hint.position = Vector2(35, 475)
    stick_hint.size = Vector2(205, 205)
    stick_hint.modulate = Color(0.8, 0.9, 1.0, 0.22)
    stick_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(stick_hint)
    var stick_label = Label.new()
    stick_label.text = "移动摇杆"
    stick_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    stick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stick_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    stick_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    stick_hint.add_child(stick_label)

    _add_hud_button(root,"开火",Vector2(1080,520),Vector2(150,90),_shoot)
    _add_hud_button(root,"换弹",Vector2(1080,425),Vector2(150,75),_reload)
    _add_hud_button(root,"瞄准",Vector2(910,360),Vector2(140,58),_toggle_aim)
    _add_hud_button(root,"蹲下",Vector2(910,425),Vector2(140,58),_toggle_crouch)
    _add_hud_button(root,"跳跃",Vector2(910,490),Vector2(140,58),_jump)
    _add_hud_button(root,"撤离",Vector2(910,610),Vector2(140,60),_extract)
    _add_hud_button(root,"菜单",Vector2(1080,20),Vector2(150,50),_back_to_menu)

func _add_menu_button(parent: Control, label: String, selected_mode: String):
    var button = Button.new()
    button.text = label
    button.custom_minimum_size = Vector2(410,58)
    button.pressed.connect(func(): _start_mode(selected_mode))
    parent.add_child(button)

func _add_hud_button(parent: Control, label: String, pos: Vector2, dimensions: Vector2, callback: Callable):
    var button = Button.new()
    button.text = label
    button.position = pos
    button.size = dimensions
    button.pressed.connect(callback)
    parent.add_child(button)

func _start_mode(selected_mode: String):
    mode = selected_mode
    ammo = 30
    reserve_ammo = 120
    kills = 0
    loot = 0
    capture_progress = 0.0
    battle_won = false
    if is_instance_valid(player):
        player.queue_free()
    for foe in enemies:
        if is_instance_valid(foe):
            foe.queue_free()
    enemies.clear()
    player = CharacterBody3D.new()
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0,1.2,25)
    add_child(player)
    for i in range(8):
        var foe = CharacterBody3D.new()
        foe.set_script(ENEMY_SCRIPT)
        foe.position = Vector3(-18+(i%4)*12,1,-18+int(i/4)*12)
        foe.set("target", player)
        foe.connect("died", _on_enemy_died)
        add_child(foe)
        enemies.append(foe)
    menu_layer.visible = false
    hud_layer.visible = true

func _process(delta):
    if hud_layer.visible and is_instance_valid(player):
        var mode_name = "全面战场" if mode == "battle" else "烽火地带"
        var objective_text = ""
        if mode == "battle" and not battle_won:
            if player.global_position.distance_to(Vector3(0, 1, -4)) < 9.0:
                capture_progress = minf(100.0, capture_progress + delta * 12.0)
            if capture_progress >= 100.0:
                battle_won = true
            objective_text = " | 据点占领 %.0f%%" % capture_progress
        elif mode == "battle" and battle_won:
            objective_text = " | 据点已占领·任务完成"
        else:
            objective_text = " | 搜刮物资并前往绿色撤离区"
        status_label.text = "%s | 生命 %d | 弹药 %d/%d | 击杀 %d | 物资 $%d%s" % [mode_name,player.health,ammo,reserve_ammo,kills,loot,objective_text]

func _toggle_aim():
    if is_instance_valid(player):
        player.call("toggle_aim")

func _toggle_crouch():
    if is_instance_valid(player):
        player.call("toggle_crouch")

func _jump():
    if is_instance_valid(player):
        player.call("jump")

func _shoot():
    if ammo <= 0 or not is_instance_valid(player):
        return
    ammo -= 1
    var camera = player.get_node("Camera3D") as Camera3D
    var ray_start = camera.global_position
    var ray_end = ray_start + -camera.global_transform.basis.z * 90.0
    var query = PhysicsRayQueryParameters3D.create(ray_start,ray_end)
    query.exclude = [player]
    var result = get_world_3d().direct_space_state.intersect_ray(query)
    if not result.is_empty() and result.collider.has_method("take_damage"):
        result.collider.take_damage(34)

func _reload():
    var amount = mini(30-ammo,reserve_ammo)
    ammo += amount
    reserve_ammo -= amount

func _on_enemy_died():
    kills += 1
    if mode == "extraction":
        loot += randi_range(80,300)

func _extract():
    if mode != "extraction":
        status_label.text = "当前是全面战场模式"
    elif player.global_position.distance_to(Vector3(0,1,34)) < 12:
        status_label.text = "撤离成功！带出物资 $%d" % loot
    else:
        status_label.text = "前往南侧绿色撤离区"

func _back_to_menu():
    menu_layer.visible = true
    hud_layer.visible = false

func _input(event):
    if event is InputEventKey and event.pressed:
        if event.keycode == KEY_R:
            _reload()
        elif event.keycode == KEY_ESCAPE:
            _back_to_menu()
        elif event.keycode == KEY_SPACE:
            _shoot()
