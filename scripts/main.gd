extends Node2D

const TILE_W := 72.0
const TILE_H := 36.0
var state: KLGameState
var jobs: KLJobManager
var economy: KLEconomyManager
var business: KLBusinessManager
var properties: KLPropertyManager
var npcs: KLNPCManager
var firebase: KLFirebaseService
var player: CharacterBody2D
var hud: Label
var toast_label: Label
var nearby := "Jalan Desa"
var clock_tick := 0.0
var autosave_elapsed := 0.0
var world_3d_view: Node3D
var world_viewport: SubViewport
var world_view_container: SubViewportContainer
var mission_label: Label
var mission_detail: Label
var action_menu: PanelContainer
var controls_layer: CanvasLayer
var mobile_controls: KLMobileControls
var village_world: KLVillageWorld
var village_life: KLVillageLife
var day_cycle: KLDayCycle
var needs_system: KLNeedsSystem
var inventory_system: KLInventorySystem
var dialogue_system: KLDialogueSystem
var npc_interactions: KLNPCInteractions
var shop_system: KLShopSystem
var quest_system: KLQuestSystem
var lifecycle: KLPlayerLifecycle
var career_system: KLCareerSystem
var career_ui: KLCareerUI
var transport_system: KLTransportSystem
var transport_ui: KLTransportUI
var housing_system: KLHousingSystem
var housing_ui: KLHousingUI
var construction_system: KLConstructionSystem
var construction_ui: KLConstructionUI
var farm_system: KLFarmSystem
var farm_ui: KLFarmUI
var livestock_system: KLLivestockSystem
var livestock_ui: KLLivestockUI
var customer_system: KLBusinessCustomerSystem
var customer_ui: KLBusinessCustomerUI
var expansion_system: KLBusinessExpansionSystem
var expansion_ui: KLBusinessExpansionUI
var action_panel: VBoxContainer
var npc_labels: Array[Dictionary] = []

var points := {
	"Warung Makan": Vector2(5, 2), "Rumah": Vector2(1, 5),
	"Pasar Desa": Vector2(-5, 1), "Sawah Timur": Vector2(-4, -5),
	"Bengkel Pak Darto": Vector2(8, -3), "Agen Ekspedisi": Vector2(-8, 5),
	"Penggilingan": Vector2(0, -8), "Balai Desa": Vector2(0, 5)
}

func _ready() -> void:
	_setup_3d_view()
	village_world = KLVillageWorld.new()
	village_world.name = "VillageWorld"
	add_child(village_world)
	village_world.visible = false
	village_life = KLVillageLife.new()
	village_life.name = "VillageLife"
	add_child(village_life)
	day_cycle = KLDayCycle.new()
	day_cycle.name = "DayCycle"
	day_cycle.set_time(8, 0)
	add_child(day_cycle)
	inventory_system = KLInventorySystem.new()
	inventory_system.name = "InventorySystem"
	add_child(inventory_system)
	state = get_node("/root/GameState")
	jobs = KLJobManager.new(); economy = KLEconomyManager.new()
	business = KLBusinessManager.new(); properties = KLPropertyManager.new()
	npcs = KLNPCManager.new()
	firebase = KLFirebaseService.new(); add_child(firebase)
	firebase.cloud_success.connect(_toast)
	firebase.cloud_error.connect(_toast)
	firebase.cloud_loaded.connect(_on_cloud_loaded)
	firebase.id_token = state.id_token
	firebase.user_id = state.uid
	state.load_local()
	village_world.setup(state)
	career_system = KLCareerSystem.new()
	career_system.name = "CareerSystem"
	career_system.setup(state)
	add_child(career_system)
	career_ui = KLCareerUI.new()
	career_ui.name = "CareerUI"
	career_ui.setup(career_system)
	add_child(career_ui)
	shop_system = KLShopSystem.new()
	shop_system.name = "ShopSystem"
	shop_system.setup(state)
	add_child(shop_system)
	quest_system = KLQuestSystem.new()
	quest_system.name = "QuestSystem"
	quest_system.setup(state)
	add_child(quest_system)
	lifecycle = KLPlayerLifecycle.new()
	lifecycle.name = "PlayerLifecycle"
	lifecycle.setup(state)
	add_child(lifecycle)
	dialogue_system = KLDialogueSystem.new()
	dialogue_system.name = "DialogueSystem"
	add_child(dialogue_system)
	npc_interactions = KLNPCInteractions.new()
	npc_interactions.name = "NPCInteractions"
	npc_interactions.setup(state, dialogue_system)
	add_child(npc_interactions)
	_build_player()
	housing_system = KLHousingSystem.new()
	housing_system.name = "HousingSystem"
	housing_system.setup(state)
	add_child(housing_system)
	housing_ui = KLHousingUI.new()
	housing_ui.name = "HousingUI"
	housing_ui.setup(housing_system)
	add_child(housing_ui)
	transport_system = KLTransportSystem.new()
	transport_system.name = "TransportSystem"
	transport_system.setup(state, player, points)
	add_child(transport_system)
	transport_ui = KLTransportUI.new()
	transport_ui.name = "TransportUI"
	transport_ui.setup(transport_system)
	add_child(transport_ui)
	construction_system = KLConstructionSystem.new()
	construction_system.name = "ConstructionSystem"
	construction_system.setup(state, village_world)
	add_child(construction_system)
	construction_ui = KLConstructionUI.new()
	construction_ui.name = "ConstructionUI"
	construction_ui.setup(construction_system)
	add_child(construction_ui)
	farm_system = KLFarmSystem.new()
	farm_system.name = "FarmSystem"
	farm_system.setup(state, village_world)
	add_child(farm_system)
	farm_ui = KLFarmUI.new()
	farm_ui.name = "FarmUI"
	farm_ui.setup(farm_system)
	add_child(farm_ui)
	livestock_system = KLLivestockSystem.new()
	livestock_system.name = "LivestockSystem"
	livestock_system.setup(state)
	add_child(livestock_system)
	livestock_ui = KLLivestockUI.new()
	livestock_ui.name = "LivestockUI"
	livestock_ui.setup(livestock_system)
	add_child(livestock_ui)
	customer_system = KLBusinessCustomerSystem.new()
	customer_system.name = "BusinessCustomerSystem"
	customer_system.setup(state)
	add_child(customer_system)
	customer_ui = KLBusinessCustomerUI.new()
	customer_ui.name = "BusinessCustomerUI"
	customer_ui.setup(customer_system)
	add_child(customer_ui)
	expansion_system = KLBusinessExpansionSystem.new()
	expansion_system.name = "BusinessExpansionSystem"
	expansion_system.setup(state)
	add_child(expansion_system)
	expansion_ui = KLBusinessExpansionUI.new()
	expansion_ui.name = "BusinessExpansionUI"
	expansion_ui.setup(expansion_system)
	add_child(expansion_ui)
	_build_hud()
	mobile_controls = KLMobileControls.new()
	mobile_controls.interact_callback = _interact
	mobile_controls.work_callback = _work
	mobile_controls.rest_callback = _rest
	add_child(mobile_controls)
	_refresh()

func _build_player() -> void:
	player = CharacterBody2D.new()
	player.name = "Player"
	add_child(player)
	player.position = Vector2.ZERO
	player.visible = false
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(0,-20),Vector2(12,-6),Vector2(9,12),Vector2(-9,12),Vector2(-12,-6)])
	body.color = Color("#315b83")
	player.add_child(body)
	var head := Polygon2D.new()
	head.polygon = PackedVector2Array([Vector2(0,-31),Vector2(8,-23),Vector2(0,-15),Vector2(-8,-23)])
	head.color = Color("#e9b58b")
	player.add_child(head)

func _setup_3d_view() -> void:
	var background_layer := CanvasLayer.new()
	background_layer.name = "3D Background"
	background_layer.layer = 1
	add_child(background_layer)

	world_view_container = SubViewportContainer.new()
	world_view_container.name = "World View"
	world_view_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_view_container.stretch = true
	world_view_container.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	world_view_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_layer.add_child(world_view_container)

	world_viewport = SubViewport.new()
	world_viewport.size = Vector2i(1280, 720)
	world_viewport.own_world_3d = true
	world_viewport.world_3d = World3D.new()
	world_viewport.transparent_bg = false
	world_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_viewport.gui_disable_input = true
	world_view_container.add_child(world_viewport)

	world_3d_view = Node3D.new()
	world_3d_view.set_script(load("res://scripts/village_3d_view.gd"))
	world_viewport.add_child(world_3d_view)
	world_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _build_hud() -> void:
	controls_layer = CanvasLayer.new()
	controls_layer.layer = 2
	add_child(controls_layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls_layer.add_child(root)

	# Top glass status bar.
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18
	top.offset_top = 14
	top.offset_right = -18
	top.offset_bottom = 104
	var top_style := StyleBoxFlat.new()
	top_style.bg_color = Color(0.08,0.10,0.09,0.82)
	top_style.set_corner_radius_all(14)
	top_style.set_border_width_all(1)
	top_style.border_color = Color("#8d875d")
	top_style.content_margin_left = 16
	top_style.content_margin_right = 16
	top_style.content_margin_top = 8
	top_style.content_margin_bottom = 8
	top.add_theme_stylebox_override("panel",top_style)
	root.add_child(top)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation",18)
	top.add_child(top_row)

	var clock_box := VBoxContainer.new()
	clock_box.custom_minimum_size.x = 190
	top_row.add_child(clock_box)
	var clock_title := Label.new()
	clock_title.text = "%02d:%02d" % [state.hour,state.minute]
	clock_title.name = "ClockValue"
	clock_title.add_theme_font_size_override("font_size",27)
	clock_title.add_theme_color_override("font_color",Color("#fff0d1"))
	clock_box.add_child(clock_title)
	var location := Label.new()
	location.text = "SENIN, HARI %d  •  DESA SUKAMAJU" % state.day
	location.add_theme_font_size_override("font_size",10)
	location.add_theme_color_override("font_color",Color("#d5c9ad"))
	clock_box.add_child(location)

	var rep_box := VBoxContainer.new()
	rep_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(rep_box)
	var rep_title := Label.new()
	rep_title.text = "REPUTASI WARGA"
	rep_title.add_theme_font_size_override("font_size",11)
	rep_title.add_theme_color_override("font_color",Color("#e5c57c"))
	rep_box.add_child(rep_title)
	var rep_value := Label.new()
	rep_value.name = "ReputationValue"
	rep_value.text = "★ ★ ★ ★ ★"
	rep_value.add_theme_font_size_override("font_size",17)
	rep_value.add_theme_color_override("font_color",Color("#e6c47a"))
	rep_box.add_child(rep_value)

	var energy_box := VBoxContainer.new()
	energy_box.custom_minimum_size.x = 180
	top_row.add_child(energy_box)
	var energy_title := Label.new()
	energy_title.name = "EnergyValue"
	energy_title.text = "ENERGI %d%%" % state.energy
	energy_title.add_theme_font_size_override("font_size",11)
	energy_title.add_theme_color_override("font_color",Color("#e6e0cd"))
	energy_box.add_child(energy_title)
	var energy_bar := ProgressBar.new()
	energy_bar.name = "EnergyBar"
	energy_bar.min_value = 0
	energy_bar.max_value = 100
	energy_bar.value = state.energy
	energy_bar.custom_minimum_size = Vector2(160,13)
	energy_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#38443a")
	bar_bg.set_corner_radius_all(7)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("#69c982")
	bar_fill.set_corner_radius_all(7)
	energy_bar.add_theme_stylebox_override("background",bar_bg)
	energy_bar.add_theme_stylebox_override("fill",bar_fill)
	energy_box.add_child(energy_bar)

	var rank := Label.new()
	rank.text = "PERINGKAT\n#%d" % maxi(1, 1000000-state.reputation*120)
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank.add_theme_font_size_override("font_size",13)
	rank.add_theme_color_override("font_color",Color("#f0d49a"))
	rank.custom_minimum_size.x = 130
	top_row.add_child(rank)

	var menu_button := Button.new()
	menu_button.text = "☰"
	menu_button.custom_minimum_size = Vector2(54,52)
	menu_button.add_theme_font_size_override("font_size",25)
	menu_button.pressed.connect(_toggle_action_menu)
	top_row.add_child(menu_button)

	# Mission card at upper-left, matching the reference layout.
	var mission := PanelContainer.new()
	mission.position = Vector2(20,122)
	mission.custom_minimum_size = Vector2(310,164)
	var mission_style := StyleBoxFlat.new()
	mission_style.bg_color = Color(0.08,0.09,0.08,0.82)
	mission_style.set_corner_radius_all(12)
	mission_style.border_width_left = 3
	mission_style.border_color = Color("#e5bb60")
	mission_style.content_margin_left = 13
	mission_style.content_margin_right = 13
	mission_style.content_margin_top = 10
	mission_style.content_margin_bottom = 10
	mission.add_theme_stylebox_override("panel",mission_style)
	root.add_child(mission)
	var mission_box := VBoxContainer.new()
	mission_box.add_theme_constant_override("separation",7)
	mission.add_child(mission_box)
	var mission_header := Label.new()
	mission_header.text = "✦  MISI HARIAN"
	mission_header.add_theme_font_size_override("font_size",14)
	mission_header.add_theme_color_override("font_color",Color("#eac66d"))
	mission_box.add_child(mission_header)
	mission_label = Label.new()
	mission_label.add_theme_font_size_override("font_size",15)
	mission_label.add_theme_color_override("font_color",Color("#fff0d2"))
	mission_box.add_child(mission_label)
	mission_detail = Label.new()
	mission_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_detail.add_theme_font_size_override("font_size",12)
	mission_detail.add_theme_color_override("font_color",Color("#d7d0bf"))
	mission_box.add_child(mission_detail)

	# Compact in-world phone shortcut on the right.
	var phone := Button.new()
	phone.text = "▣\nHP"
	phone.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	phone.offset_left = -82
	phone.offset_top = -10
	phone.offset_right = -18
	phone.offset_bottom = 78
	phone.add_theme_font_size_override("font_size",17)
	phone.pressed.connect(_toggle_action_menu)
	root.add_child(phone)

	# Contextual action card near the lower-right.
	var interact := Button.new()
	interact.text = "MASUK / INTERAKSI"
	interact.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	interact.offset_left = -240
	interact.offset_top = -76
	interact.offset_right = -18
	interact.offset_bottom = -18
	interact.add_theme_font_size_override("font_size",15)
	interact.pressed.connect(_interact)
	root.add_child(interact)

	# The old full action grid is retained inside a collapsible menu.
	action_menu = PanelContainer.new()
	action_menu.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	action_menu.offset_left = -330
	action_menu.offset_top = -210
	action_menu.offset_right = -18
	action_menu.offset_bottom = 210
	action_menu.visible = false
	var menu_style := StyleBoxFlat.new()
	menu_style.bg_color = Color(0.08,0.10,0.09,0.94)
	menu_style.set_corner_radius_all(12)
	menu_style.content_margin_left = 10
	menu_style.content_margin_right = 10
	menu_style.content_margin_top = 10
	menu_style.content_margin_bottom = 10
	action_menu.add_theme_stylebox_override("panel",menu_style)
	root.add_child(action_menu)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300,390)
	action_menu.add_child(scroll)
	var actions := GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation",7)
	actions.add_theme_constant_override("v_separation",7)
	scroll.add_child(actions)
	_add_action(actions,"INTERAKSI",_interact)
	_add_action(actions,"KERJA / SHIFT",_work)
	_add_action(actions,"LAMAR KERJA",_apply_job)
	_add_action(actions,"BELI STOK",_buy_stock)
	_add_action(actions,"BANGUN WARUNG",_build_warung)
	_add_action(actions,"LAPORAN USAHA",_run_business)
	_add_action(actions,"PROPERTI",_buy_asset)
	_add_action(actions,"SIMPAN LOKAL",_save_local)
	_add_action(actions,"SIMPAN CLOUD",_save_cloud)
	_add_action(actions,"MUAT CLOUD",_load_cloud)
	_add_action(actions,"ISTIRAHAT",_rest)
	_add_action(actions,"BUKA TOKO",_open_shop)
	_add_action(actions,"MISI HARIAN",_show_quests)
	_add_action(actions,"SIMPAN PROGRES",_save_local)
	_add_action(actions,"KARIER",func(): career_ui.toggle())
	_add_action(actions,"TRANSPORTASI",func(): transport_ui.toggle())
	_add_action(actions,"RUMAH & PROPERTI",func(): housing_ui.toggle())
	_add_action(actions,"KONSTRUKSI",func(): construction_ui.toggle())
	_add_action(actions,"PERTANIAN",func(): farm_ui.toggle())
	_add_action(actions,"PETERNAKAN",func(): livestock_ui.toggle())
	_add_action(actions,"LAPORAN WARUNG",func(): customer_ui.toggle())
	_add_action(actions,"KELOLA USAHA",func(): expansion_ui._toggle())
	_refresh_hud()

func _toggle_action_menu() -> void:
	if is_instance_valid(action_menu):
		action_menu.visible = not action_menu.visible

func _refresh_hud() -> void:
	if is_instance_valid(hud):
		hud.text = "%s  |  Rp%d  |  Bank Rp%d\nEnergi %d  Lapar %d  Haus %d  Sehat %d\nHari %d • %02d:%02d  |  %s" % [state.player_name,state.cash,state.bank,state.energy,state.hunger,state.thirst,state.health,state.day,state.hour,state.minute,state.job_title]
	if is_instance_valid(controls_layer):
		var clock_value := controls_layer.find_child("ClockValue",true,false) as Label
		if clock_value: clock_value.text = "%02d:%02d" % [state.hour,state.minute]
		var energy_value := controls_layer.find_child("EnergyValue",true,false) as Label
		if energy_value: energy_value.text = "ENERGI %d%%" % state.energy
		var energy_bar := controls_layer.find_child("EnergyBar",true,false) as ProgressBar
		if energy_bar: energy_bar.value = state.energy
		var rep_value := controls_layer.find_child("ReputationValue",true,false) as Label
		if rep_value: rep_value.text = "★ " + str(state.reputation) + " REP"
		var mission_title := "Mulai Bekerja"
		var mission_desc := "Selesaikan satu shift pekerjaan."
		if is_instance_valid(quest_system) and not quest_system.quests.is_empty():
			var q: Dictionary = quest_system.quests[0]
			mission_title = str(q.get("title",mission_title))
			mission_desc = "%s  •  %d/%d" % [str(q.get("description",mission_desc)),int(q.get("progress",0)),int(q.get("target",1))]
		if is_instance_valid(mission_label): mission_label.text = mission_title
		if is_instance_valid(mission_detail): mission_detail.text = mission_desc
func _add_action(parent: GridContainer, label: String, callback: Callable) -> void:
	if state.uid.is_empty() and (label == "SIMPAN CLOUD" or label == "MUAT CLOUD"):
		return
	var b := Button.new(); b.text = label; b.custom_minimum_size = Vector2(155,44); b.pressed.connect(callback); parent.add_child(b)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if is_instance_valid(state):
			state.save_local()

func _process(delta: float) -> void:
	autosave_elapsed += delta
	if autosave_elapsed >= 30.0:
		autosave_elapsed = 0.0
		state.save_local()
	var direction := Vector2.ZERO
	if mobile_controls and mobile_controls.move_vector.length() > 0.12:
		direction = mobile_controls.move_vector
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.y += 1
	if direction.length() > 0:
		var iso := Vector2(direction.x-direction.y,(direction.x+direction.y)*0.5).normalized()
		player.velocity = iso * 180
	else: player.velocity = Vector2.ZERO
	player.move_and_slide()
	if is_instance_valid(world_3d_view):
		world_3d_view.call("set_player_screen_position", player.position)
	clock_tick += delta
	if clock_tick >= 12.0:
		clock_tick = 0
		_advance_time()
	_refresh_nearby()

func _iso(g: Vector2) -> Vector2:
	return Vector2((g.x-g.y)*TILE_W*0.5,(g.x+g.y)*TILE_H*0.5)

func _draw_building(g: Vector2, label: String) -> void:
	var p := _iso(g)
	var col := Color("#d89c55") if label.contains("Warung") else (Color("#d7c36e") if label.contains("Pasar") else Color("#c66f5c"))
	draw_colored_polygon(PackedVector2Array([p+Vector2(-27,0),p+Vector2(0,13),p+Vector2(27,0),p+Vector2(0,-13)]),col.lightened(0.18))
	draw_colored_polygon(PackedVector2Array([p+Vector2(-27,0),p+Vector2(0,13),p+Vector2(0,45),p+Vector2(-27,30)]),col.darkened(0.22))
	draw_colored_polygon(PackedVector2Array([p+Vector2(27,0),p+Vector2(0,13),p+Vector2(0,45),p+Vector2(27,30)]),col.darkened(0.12))
	draw_string(ThemeDB.fallback_font,p+Vector2(-55,61),label,HORIZONTAL_ALIGNMENT_CENTER,110,10,Color("#17251b"))

func _draw_tree(g: Vector2) -> void:
	var p := _iso(g)
	draw_circle(p+Vector2(0,-14),17,Color("#3d8050"))
	draw_circle(p+Vector2(-8,-19),10,Color("#55965a"))
	draw_rect(Rect2(p.x-3,p.y-5,6,22),Color("#79543a"))

func _refresh_nearby() -> void:
	var nearest := "Jalan Desa"; var best := 999999.0
	for name in points:
		var d := player.position.distance_to(_iso(points[name]))
		if d < best: best=d; nearest=name
	nearby = nearest if best < 100 else "Jalan Desa"
	_refresh()

func _refresh() -> void:
	_refresh_hud()

func _toast(message: String) -> void:
	if is_instance_valid(toast_label): toast_label.text = message
	_refresh()

func _advance_time() -> void:
	state.minute += 10
	if state.minute >= 60:
		state.minute -= 60
		state.hour += 1
	if state.hour >= 24:
		state.hour = 0
		state.day += 1
		state.hunger = maxi(0, state.hunger - 8)
		state.thirst = maxi(0, state.thirst - 10)
		state.energy = mini(100, state.energy + 15)

	# Simulasi bisnis dijalankan setelah jam dan hari diperbarui.
	customer_system.update_time()
	if state.hunger == 0 or state.thirst == 0:
		state.health = maxi(1, state.health - 2)
	state.changed.emit()

func _interact() -> void:
	npc_interactions.interact(nearby)
	match nearby:
		"Rumah": _toast(housing_system.rest_at_home())
		"Pasar Desa": _buy_stock()
		"Sawah Timur": _toast("Sawah milik warga. Cari lowongan Petani untuk bekerja.")
		"Warung Makan": _toast(economy.sell_stock(state,"Sayur",1))
		"Bengkel Pak Darto": _toast("Pak Darto: Servis kendaraan tersedia pada pembaruan berikutnya.")
		"Agen Ekspedisi": _toast("Agen ekspedisi: kamu bisa melamar pekerjaan kurir.")
		"Penggilingan": _toast(economy.buy_stock(state,"Beras",5))
		"Balai Desa": _toast("Balai Desa: pusat informasi dan pengumuman Sukamaju.")
		_: _toast("Dekati bangunan atau tekan tombol aksi.")

func _work() -> void:
	_toast(career_system.work_shift()); _refresh()

func _apply_job() -> void:
	_toast("Buka menu KARIER untuk memilih pekerjaan.")

func _buy_stock() -> void:
	_toast(economy.buy_stock(state,"Air Mineral",3) + " " + economy.buy_stock(state,"Sayur",2))

func _build_warung() -> void:
	_toast(business.build_warung(state))

func _run_business() -> void:
	_toast(customer_system.get_report_text())

func _buy_asset() -> void:
	var msg := properties.buy_property(state,"shop_lot")
	if msg.begins_with("Properti tidak") or msg.begins_with("Uang belum"): msg = properties.buy_vehicle(state,"bicycle")
	_toast(msg)

func _rest() -> void:
	state.energy=100; state.hunger=mini(100,state.hunger+10); state.thirst=mini(100,state.thirst+10)
	_toast("Beristirahat. Energi pulih.")
	_refresh()

func _save_local() -> void:
	_toast("Progress lokal tersimpan." if state.save_local() else "Gagal menyimpan progress lokal.")

func _save_cloud() -> void:
	firebase.user_id = state.uid
	firebase.id_token = state.id_token
	firebase.save_player(state.to_dict())

func _load_cloud() -> void:
	firebase.user_id = state.uid
	firebase.id_token = state.id_token
	firebase.load_player()

func _on_cloud_loaded(data: Dictionary) -> void:
	if data.is_empty():
		_toast("Belum ada cloud save untuk akun ini.")
		return
	state.from_dict(data)
	state.save_local()
	_refresh()
	_toast("Progress cloud diterapkan ke permainan.")


func _open_shop() -> void:
	var options := ["nasi_goreng", "air_mineral", "roti", "benih_padi", "pupuk", "kayu"]
	var popup := PopupMenu.new()
	popup.name = "ShopPopup"
	for id in options:
		var item: Dictionary = KLShopSystem.GOODS[id]
		popup.add_item("%s — Rp%s" % [item.name, str(item.price)], options.find(id))
	popup.id_pressed.connect(func(index: int):
		_toast(shop_system.buy(options[index]))
	)
	add_child(popup)
	popup.position = Vector2i(30, 100)
	popup.popup()

func _show_quests() -> void:
	var lines := ["MISI HARIAN"]
	for q in quest_system.quests:
		var status := "SELESAI" if q.done else "%d/%d" % [q.progress, q.target]
		lines.append("%s — %s" % [q.title, status])
	_toast("\n".join(lines))
