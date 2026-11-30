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
var gm_panel: Panel
var gm_inventory_label: Label
var inventory: Dictionary = {}
const ITEM_CATALOG := [
    {"id":"rifle","name":"突击步枪","category":"武器"}, {"id":"sniper","name":"精确射手步枪","category":"武器"},
    {"id":"shotgun","name":"霰弹枪","category":"武器"}, {"id":"pistol","name":"手枪","category":"武器"},
    {"id":"smg","name":"冲锋枪","category":"武器"}, {"id":"lmg","name":"轻机枪","category":"武器"},
    {"id":"ammo_556","name":"5.56毫米弹药","category":"弹药"}, {"id":"ammo_762","name":"7.62毫米弹药","category":"弹药"},
    {"id":"ammo_9","name":"9毫米弹药","category":"弹药"}, {"id":"ammo_12","name":"12号霰弹","category":"弹药"},
    {"id":"scope","name":"光学瞄准镜","category":"配件"}, {"id":"suppressor","name":"消音器","category":"配件"},
    {"id":"grip","name":"垂直握把","category":"配件"}, {"id":"mag","name":"扩容弹匣","category":"配件"},
    {"id":"armor","name":"防弹衣","category":"护甲"}, {"id":"helmet","name":"防弹头盔","category":"护甲"},
    {"id":"medkit","name":"医疗包","category":"医疗"}, {"id":"bandage","name":"绷带","category":"医疗"},
    {"id":"stim","name":"急救针","category":"医疗"}, {"id":"backpack","name":"大型背包","category":"装备"},
    {"id":"grenade","name":"破片手雷","category":"投掷物"}, {"id":"smoke","name":"烟雾弹","category":"投掷物"},
    {"id":"keycard","name":"区域门禁卡","category":"任务道具"}, {"id":"intel","name":"情报文件","category":"任务道具"},
    {"id":"cash","name":"战场现金","category":"货币"}
]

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
    _add_hud_button(root,"GM权限",Vector2(910,20),Vector2(150,50),_toggle_gm_panel)
    _build_gm_panel(root)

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
    inventory.clear()
    if is_instance_valid(gm_panel):
        gm_panel.visible = false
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

func _build_gm_panel(root: Control):
    gm_panel = Panel.new()
    gm_panel.position = Vector2(330, 65)
    gm_panel.size = Vector2(570, 590)
    gm_panel.visible = false
    root.add_child(gm_panel)
    var layout = VBoxContainer.new()
    layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layout.add_theme_constant_override("separation", 7)
    gm_panel.add_child(layout)
    var title = Label.new()
    title.text = "离线 GM 管理台 · 全物品权限"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 22)
    layout.add_child(title)
    gm_inventory_label = Label.new()
    gm_inventory_label.text = "背包：空"
    gm_inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(gm_inventory_label)
    var actions = HBoxContainer.new()
    layout.add_child(actions)
    var all_button = Button.new()
    all_button.text = "一键添加全部物品（每种 x99）"
    all_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    all_button.pressed.connect(_grant_all_items)
    actions.add_child(all_button)
    var close_button = Button.new()
    close_button.text = "关闭"
    close_button.pressed.connect(func(): gm_panel.visible = false)
    actions.add_child(close_button)
    var scroll = ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(scroll)
    var item_list = VBoxContainer.new()
    item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(item_list)
    var current_category := ""
    for item in ITEM_CATALOG:
        if item.category != current_category:
            current_category = item.category
            var heading = Label.new()
            heading.text = "【%s】" % current_category
            item_list.add_child(heading)
        var item_button = Button.new()
        item_button.text = "添加：%s +10" % item.name
        item_button.pressed.connect(func(): _grant_item(item.id, 10))
        item_list.add_child(item_button)
    var heal_button = Button.new()
    heal_button.text = "恢复生命至 100"
    heal_button.pressed.connect(func():
        if is_instance_valid(player):
            player.health = 100
            _refresh_gm_inventory()
    )
    layout.add_child(heal_button)
    var ammo_button = Button.new()
    ammo_button.text = "补满弹药"
    ammo_button.pressed.connect(func():
        ammo = 30
        reserve_ammo = 999
    )
    layout.add_child(ammo_button)
    var invincible_button = Button.new()
    invincible_button.text = "切换无敌模式"
    invincible_button.pressed.connect(_gm_toggle_invincible)
    layout.add_child(invincible_button)
    var clear_button = Button.new()
    clear_button.text = "清除全部敌人"
    clear_button.pressed.connect(_gm_clear_enemies)
    layout.add_child(clear_button)
    var extract_button = Button.new()
    extract_button.text = "传送到撤离点"
    extract_button.pressed.connect(_gm_teleport_extract)
    layout.add_child(extract_button)
    var win_button = Button.new()
    win_button.text = "完成当前任务"
    win_button.pressed.connect(_gm_complete_objective)
    layout.add_child(win_button)

func _gm_toggle_invincible():
    if is_instance_valid(player):
        player.gm_invincible = not player.gm_invincible
        status_label.text = "GM：无敌模式 " + ("已开启" if player.gm_invincible else "已关闭")

func _gm_clear_enemies():
    for foe in enemies:
        if is_instance_valid(foe):
            foe.queue_free()
    enemies.clear()
    status_label.text = "GM：当前区域敌人已清除"

func _gm_teleport_extract():
    if is_instance_valid(player):
        player.global_position = Vector3(0, 1.2, 34)
        status_label.text = "GM：已传送到撤离点"

func _gm_complete_objective():
    if mode == "battle":
        capture_progress = 100.0
        battle_won = true
    else:
        loot = maxi(loot, 100000)
        if is_instance_valid(player):
            player.global_position = Vector3(0, 1.2, 34)
        status_label.text = "GM：撤离任务已完成，物资 $%d" % loot

func _toggle_gm_panel():
    if is_instance_valid(gm_panel):
        gm_panel.visible = not gm_panel.visible
        _refresh_gm_inventory()

func _grant_item(item_id: String, amount: int):
    inventory[item_id] = int(inventory.get(item_id, 0)) + amount
    if item_id == "cash":
        loot += amount * 100
    _refresh_gm_inventory()

func _grant_all_items():
    for item in ITEM_CATALOG:
        inventory[item.id] = maxi(int(inventory.get(item.id, 0)), 99)
    loot += 100000
    ammo = 30
    reserve_ammo = 999
    if is_instance_valid(player):
        player.health = 100
    _refresh_gm_inventory()
    status_label.text = "GM：已解锁全部物品，每种至少 99 个"

func _refresh_gm_inventory():
    if not is_instance_valid(gm_inventory_label):
        return
    var lines: Array[String] = []
    for item in ITEM_CATALOG:
        var count := int(inventory.get(item.id, 0))
        if count > 0:
            lines.append("%s x%d" % [item.name, count])
    gm_inventory_label.text = "背包：" + ("、".join(lines) if not lines.is_empty() else "空")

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
