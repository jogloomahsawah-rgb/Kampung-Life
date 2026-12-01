extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const TILE_W := 72.0
const TILE_H := 36.0
const SAVE_PATH := "user://kampung_life_save.json"

var player: KLPlayer
var cash: int = 250000
var bank: int = 0
var energy: int = 100
var hunger: int = 90
var day: int = 1
var hour: int = 8
var minute: int = 0
var job_name := "Belum bekerja"
var inventory := {"Beras": 2, "Air Mineral": 3}
var nearby_name := "Jalan desa"
var status_label: Label
var time_label: Label
var toast_label: Label
var joystick_origin := Vector2.ZERO
var joystick_touch := -1
var joystick_vector := Vector2.ZERO
var interact_button: Button
var work_button: Button
var save_button: Button
var clock_accumulator := 0.0

# Grid coordinates used for points of interest.
var shop_grid := Vector2(5, 3)
var house_grid := Vector2(2, 6)
var market_grid := Vector2(-5, 1)
var farm_grid := Vector2(-3, -5)

func _ready() -> void:
    _load_game()
    _build_world()
    _build_hud()
    player.position = Vector2(0, 0)
    get_viewport().size_changed.connect(_layout_hud)
    _layout_hud()
    _show_toast("Selamat datang di Desa Sukamaju!")

func _build_world() -> void:
    player = KLPlayer.new()
    player.name = "Player"
    player.position = Vector2.ZERO
    add_child(player)
    var camera := Camera2D.new()
    camera.position_smoothing_enabled = true
    camera.position_smoothing_speed = 5.0
    camera.zoom = Vector2(1.0, 1.0)
    player.add_child(camera)
    camera.make_current()

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(16, 14)
    panel.custom_minimum_size = Vector2(290, 104)
    layer.add_child(panel)
    var v := VBoxContainer.new()
    panel.add_child(v)
    var title := Label.new()
    title.text = "KAMPUNG LIFE  |  DESA SUKAMAJU"
    title.add_theme_font_size_override("font_size", 16)
    v.add_child(title)
    status_label = Label.new()
    v.add_child(status_label)
    time_label = Label.new()
    v.add_child(time_label)
    toast_label = Label.new()
    toast_label.position = Vector2(0, 126)
    toast_label.add_theme_color_override("font_color", Color("#fff3b0"))
    v.add_child(toast_label)

    var controls := HBoxContainer.new()
    controls.add_theme_constant_override("separation", 8)
    layer.add_child(controls)
    controls.name = "ActionControls"
    work_button = _make_button("KERJA +Rp75rb", _on_work)
    controls.add_child(work_button)
    interact_button = _make_button("INTERAKSI", _on_interact)
    controls.add_child(interact_button)
    save_button = _make_button("SIMPAN", _save_game)
    controls.add_child(save_button)
    controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    controls.position = Vector2(-410, -68)
    _refresh_hud()

func _make_button(label: String, callback: Callable) -> Button:
    var b := Button.new()
    b.text = label
    b.custom_minimum_size = Vector2(126, 48)
    b.pressed.connect(callback)
    return b

func _layout_hud() -> void:
    var controls := get_node_or_null("CanvasLayer/ActionControls")
    if controls:
        controls.position = Vector2(-410, -68)

func _process(delta: float) -> void:
    clock_accumulator += delta
    if clock_accumulator >= 5.0:
        clock_accumulator = 0.0
        minute += 10
        if minute >= 60:
            minute = 0
            hour += 1
        if hour >= 24:
            hour = 0
            day += 1
            hunger = maxi(0, hunger - 8)
            energy = mini(100, energy + 20)
        _refresh_hud()
    _update_nearby()

func _draw() -> void:
    # Procedural isometric village ground. This is a playable placeholder map.
    for x in range(-18, 19):
        for y in range(-14, 15):
            var p := _grid_to_world(Vector2(x, y))
            var color := Color("#8dbb75")
            if (x + y) % 7 == 0:
                color = Color("#86b36d")
            if abs(x) <= 1 or abs(y) <= 1:
                color = Color("#b7a889")
            if x < -8 and y < -3:
                color = Color("#6fae9b")
            var diamond := PackedVector2Array([
                p + Vector2(0, -TILE_H/2), p + Vector2(TILE_W/2, 0),
                p + Vector2(0, TILE_H/2), p + Vector2(-TILE_W/2, 0)
            ])
            draw_colored_polygon(diamond, color)
            draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color(0.12,0.22,0.15,0.10), 1.0)
    _draw_building(shop_grid, "WARUNG", Color("#d89c55"))
    _draw_building(house_grid, "RUMAH", Color("#c66f5c"))
    _draw_building(market_grid, "PASAR", Color("#d7c36e"))
    _draw_building(farm_grid, "SAWAH", Color("#83a95e"))
    _draw_tree(Vector2(-7, -5))
    _draw_tree(Vector2(-9, -2))
    _draw_tree(Vector2(8, -4))
    _draw_tree(Vector2(9, 5))
    _draw_tree(Vector2(-6, 7))

func _grid_to_world(g: Vector2) -> Vector2:
    return Vector2((g.x - g.y) * TILE_W * 0.5, (g.x + g.y) * TILE_H * 0.5)

func _draw_building(grid: Vector2, label: String, wall: Color) -> void:
    var p := _grid_to_world(grid)
    var base := p + Vector2(0, -5)
    var w := 56.0
    var h := 28.0
    var top := PackedVector2Array([base+Vector2(0,-h),base+Vector2(w/2,0),base+Vector2(0,h),base+Vector2(-w/2,0)])
    draw_colored_polygon(PackedVector2Array([base+Vector2(-w/2,0),base+Vector2(0,h),base+Vector2(0,h+35),base+Vector2(-w/2,35)]), wall.darkened(0.22))
    draw_colored_polygon(PackedVector2Array([base+Vector2(w/2,0),base+Vector2(0,h),base+Vector2(0,h+35),base+Vector2(w/2,35)]), wall.darkened(0.12))
    draw_colored_polygon(top, wall.lightened(0.15))
    draw_string(ThemeDB.fallback_font, p+Vector2(-28, 53), label, HORIZONTAL_ALIGNMENT_CENTER, 90, 11, Color("#17251b"))

func _draw_tree(grid: Vector2) -> void:
    var p := _grid_to_world(grid)
    draw_set_transform(p+Vector2(0,14), 0.0, Vector2(2.1, 0.55))
    draw_circle(Vector2.ZERO, 8.0, Color(0,0,0,0.16))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    draw_rect(Rect2(p.x-4,p.y-8,8,24), Color("#79543a"))
    draw_circle(p+Vector2(0,-18), 18, Color("#3d8050"))
    draw_circle(p+Vector2(-10,-14), 11, Color("#55965a"))

func _update_nearby() -> void:
    var options := {
        "Warung": shop_grid,
        "Rumah": house_grid,
        "Pasar": market_grid,
        "Sawah": farm_grid
    }
    nearby_name = "Jalan desa"
    var best := 999999.0
    for key in options:
        var d := player.position.distance_to(_grid_to_world(options[key]))
        if d < best:
            best = d
            nearby_name = key if d < 95 else "Jalan desa"
    _refresh_hud()

func _on_work() -> void:
    if energy < 15:
        _show_toast("Energi habis. Istirahat di rumah.")
        return
    cash += 75000
    energy -= 15
    hunger = maxi(0, hunger - 5)
    if job_name == "Belum bekerja":
        job_name = "Pekerja harian"
    _show_toast("Kerja selesai! Kamu mendapat Rp75.000.")
    _refresh_hud()

func _on_interact() -> void:
    match nearby_name:
        "Warung":
            if cash >= 12000:
                cash -= 12000
                inventory["Air Mineral"] = int(inventory.get("Air Mineral", 0)) + 1
                hunger = mini(100, hunger + 5)
                _show_toast("Membeli air mineral seharga Rp12.000.")
            else:
                _show_toast("Uang tidak cukup untuk belanja.")
        "Rumah":
            energy = mini(100, energy + 35)
            hunger = mini(100, hunger + 8)
            _show_toast("Beristirahat di rumah. Energi pulih.")
        "Pasar":
            if cash >= 25000:
                cash -= 25000
                inventory["Beras"] = int(inventory.get("Beras", 0)) + 1
                _show_toast("Membeli 1 karung beras seharga Rp25.000.")
            else:
                _show_toast("Uang tidak cukup untuk membeli beras.")
        "Sawah":
            cash += 30000
            energy = maxi(0, energy - 8)
            _show_toast("Membantu panen. Mendapat Rp30.000.")
        _:
            _show_toast("Dekati warung, rumah, pasar, atau sawah untuk berinteraksi.")
    _refresh_hud()

func _refresh_hud() -> void:
    if not is_instance_valid(status_label):
        return
    status_label.text = "Tunai: Rp%s  |  Bank: Rp%s\nEnergi: %d%%  |  Lapar: %d%%\nPekerjaan: %s  |  Dekat: %s" % [
        _format_money(cash), _format_money(bank), energy, hunger, job_name, nearby_name
    ]
    time_label.text = "Hari %d  •  %02d:%02d" % [day, hour, minute]

func _format_money(value: int) -> String:
    var s := str(value)
    var out := ""
    var count := 0
    for i in range(s.length()-1, -1, -1):
        out = s[i] + out
        count += 1
        if count % 3 == 0 and i > 0:
            out = "." + out
    return out

func _show_toast(message: String) -> void:
    if is_instance_valid(toast_label):
        toast_label.text = message

func _save_game() -> void:
    var data := {
        "cash": cash, "bank": bank, "energy": energy, "hunger": hunger,
        "day": day, "hour": hour, "minute": minute, "job_name": job_name,
        "inventory": inventory, "player_x": player.position.x, "player_y": player.position.y
    }
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(data))
        _show_toast("Progres tersimpan di perangkat.")
    else:
        _show_toast("Gagal menyimpan progres.")
    _refresh_hud()

func _load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if not f:
        return
    var parsed = JSON.parse_string(f.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    cash = int(parsed.get("cash", cash))
    bank = int(parsed.get("bank", bank))
    energy = int(parsed.get("energy", energy))
    hunger = int(parsed.get("hunger", hunger))
    day = int(parsed.get("day", day))
    hour = int(parsed.get("hour", hour))
    minute = int(parsed.get("minute", minute))
    job_name = str(parsed.get("job_name", job_name))
    inventory = parsed.get("inventory", inventory)
    # Player is created after _load_game; coordinates restored in _ready below.
    call_deferred("_restore_player_position", float(parsed.get("player_x", 0)), float(parsed.get("player_y", 0)))

func _restore_player_position(px: float, py: float) -> void:
    if is_instance_valid(player):
        player.position = Vector2(px, py)

func _input(event: InputEvent) -> void:
    # Touch joystick: hold the lower-left quadrant and drag from touch origin.
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x < get_viewport_rect().size.x * 0.48 and event.position.y > get_viewport_rect().size.y * 0.48:
            joystick_touch = event.index
            joystick_origin = event.position
            joystick_vector = Vector2.ZERO
        elif not event.pressed and event.index == joystick_touch:
            joystick_touch = -1
            joystick_vector = Vector2.ZERO
            if is_instance_valid(player):
                player.touch_move = Vector2.ZERO
    elif event is InputEventScreenDrag and event.index == joystick_touch:
        joystick_vector = (event.position - joystick_origin).limit_length(75.0) / 75.0
        if is_instance_valid(player):
            player.touch_move = joystick_vector
