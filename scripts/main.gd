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
	village_world = KLVillageWorld.new()
	village_world.name = "VillageWorld"
	add_child(village_world)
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
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(0,-20),Vector2(12,-6),Vector2(9,12),Vector2(-9,12),Vector2(-12,-6)])
	body.color = Color("#315b83")
	player.add_child(body)
	var head := Polygon2D.new()
	head.polygon = PackedVector2Array([Vector2(0,-31),Vector2(8,-23),Vector2(0,-15),Vector2(-8,-23)])
	head.color = Color("#e9b58b")
	player.add_child(head)
	var camera := Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5
	player.add_child(camera)
	camera.make_current()

func _build_hud() -> void:
	controls_layer = CanvasLayer.new(); add_child(controls_layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(12,12)
	panel.custom_minimum_size = Vector2(330,110)
	controls_layer.add_child(panel)
	var v := VBoxContainer.new(); panel.add_child(v)
	var title := Label.new(); title.text = "KAMPUNG LIFE • DESA SUKAMAJU"; v.add_child(title)
	hud = Label.new(); v.add_child(hud)
	toast_label = Label.new(); toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(toast_label)
	var actions := GridContainer.new()
	actions.columns = 2
	actions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.position = Vector2(-340,-260)
	controls_layer.add_child(actions)
	_add_action(actions,"INTERAKSI",_interact)
	_add_action(actions,"KERJA / SHIFT",_work)
	_add_action(actions,"LAMAR KERJA",_apply_job)
	_add_action(actions,"BELI STOK",_buy_stock)
	_add_action(actions,"BANGUN WARUNG",_build_warung)
	_add_action(actions,"OPERASIKAN WARUNG",_run_business)
	_add_action(actions,"PROPERTI & KENDARAAN",_buy_asset)
	_add_action(actions,"SIMPAN LOKAL",_save_local)
	_add_action(actions,"SIMPAN CLOUD",_save_cloud)
	_add_action(actions,"MUAT CLOUD",_load_cloud)
	_add_action(actions,"ISTIRAHAT",_rest)
	_add_action(actions,"BUKA TOKO",_open_shop)
	_add_action(actions,"MISI HARIAN",_show_quests)
	_add_action(actions,"SIMPAN PROGRESS",_save_local)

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
	if not is_instance_valid(hud): return
	hud.text = "%s  |  Rp%d  |  Bank Rp%d\nEnergi %d  Lapar %d  Haus %d  Sehat %d\nHari %d • %02d:%02d  |  %s" % [state.player_name,state.cash,state.bank,state.energy,state.hunger,state.thirst,state.health,state.day,state.hour,state.minute,state.job_title]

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
