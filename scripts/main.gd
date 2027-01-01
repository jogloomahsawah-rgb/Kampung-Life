extends Node
class_name KLGame

# Penghubung: gerak pemain, aksi di lokasi, dan alur antar sistem.
signal exit_requested
signal travelled(message: String)

const WALK_SPEED := 3.5
const RUN := 1.8
const AUTOSAVE := 30.0
const SPAWN := "Rumah"

var state: KLGameState
var view: KLVillage3DView
var life: KLLifeSystem
var shop: KLShopSystem
var bank: KLBankSystem
var career: KLCareerSystem
var farm: KLFarmSystem
var livestock: KLLivestockSystem
var construction: KLConstructionSystem
var housing: KLHousingSystem
var transport: KLTransportSystem
var business: KLBusinessSystem
var freelance: KLFreelanceSystem
var ventures: KLVentureSystem
var quests: KLQuestSystem
var rantau: KLRantauSystem
var firebase: KLFirebaseService
var hud: KLHudUI
var panel: KLMenuPanel
var controls: KLMobileControls
var minigame: Control

var player_pos := Vector2.ZERO
var location := ""
# Rute kurir yang sedang berjalan: {stops, done, elapsed, par}
var route := {}
# Ruangan yang sedang dimasuki; player_pos tetap menyimpan posisi di luar (depan pintu).
var room: KLInterior
var room_pos := Vector2.ZERO
# Tujuan yang dipilih sendiri di peta.
var waypoint := Vector2.INF
var acting := false
var messages: Array[String] = []
var _autosave := 0.0
var _run_cost := 0.0
var _guest_timer := 0.0
var _room_signature := []
var _ui: CanvasLayer
var _fade: ColorRect

var villager_line := ""
var _slow := -4.0
var arrival := "" # pesan sambutan setelah merantau

func setup(game_state: KLGameState, village: KLVillage3DView) -> void:
	state = game_state
	view = village

func _ready() -> void:
	rantau = _system(KLRantauSystem.new())
	life = _system(KLLifeSystem.new())
	shop = _system(KLShopSystem.new())
	bank = _system(KLBankSystem.new())
	career = _system(KLCareerSystem.new())
	farm = _system(KLFarmSystem.new())
	construction = _system(KLConstructionSystem.new())
	livestock = _system(KLLivestockSystem.new())
	housing = _system(KLHousingSystem.new())
	transport = _system(KLTransportSystem.new())
	business = _system(KLBusinessSystem.new())
	freelance = _system(KLFreelanceSystem.new())
	ventures = _system(KLVentureSystem.new())
	quests = _system(KLQuestSystem.new())
	firebase = KLFirebaseService.new()
	add_child(firebase)
	firebase.restore(state)
	firebase.cloud_success.connect(report)
	firebase.cloud_error.connect(func(message): report("!" + message))

	player_pos = state.position if state.position.is_finite() and KLMap.is_walkable(state.position) else KLMap.entrance(SPAWN)
	_build_ui()
	view.player_pos = player_pos
	view.setup(state, farm)
	view.avatar.ride(transport.active())

	life.hour_passed.connect(business.on_hour)
	life.day_started.connect(_on_new_day)
	life.fainted.connect(_on_fainted)
	state.toast.connect(func(message):
		_log(message)
		hud.toast(message))
	quests.completed.connect(func(message):
		KLSfx.play("win")
		_log(message)
		hud.toast(message))
	apply_settings()
	_after_change()
	if not arrival.is_empty():
		report(arrival)
	elif state.stat("shift") == 0 and state.day == 1:
		hud.toast("Selamat datang di %s, %s! Ikuti berlian kuning." % [KLKota.data().desa, state.player_name])

func _system(node: Node) -> Node:
	add_child(node)
	node.setup(state)
	return node

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	controls = KLMobileControls.new()
	_ui.add_child(controls)
	hud = KLHudUI.new()
	_ui.add_child(hud)
	hud.map.game = self
	controls.looked.connect(func(delta): view.orbit(delta))
	controls.touched.connect(func(): hud.set_touch(true))
	hud.open_page.connect(open_page)
	hud.action_pressed.connect(interact)
	panel = KLMenuPanel.new()
	_ui.add_child(panel)
	panel.setup(self)
	panel.closed.connect(_update_pause)
	# Pesan harus terlihat di atas panel.
	var top := CanvasLayer.new()
	top.layer = 5
	add_child(top)
	var holder := Control.new()
	holder.theme = KLUi.theme()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.add_child(holder)
	hud.toast_box.reparent(holder, false)
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.05, 0.1, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_fade)

func busy() -> bool:
	return acting or panel.visible or is_instance_valid(minigame)

func _update_pause() -> void:
	life.running = not busy()
	if is_instance_valid(room):
		room.set_process(not busy())
	hud.visible = not is_instance_valid(minigame)
	hud.layout(panel.visible)
	if busy():
		controls.release()
	controls.set_process_unhandled_input(not busy())
	controls.visible = not busy()

func open_page(id: String) -> void:
	panel.open(id)
	_update_pause()

# --- Per frame -------------------------------------------------------------

func _process(delta: float) -> void:
	_autosave += delta
	if _autosave >= AUTOSAVE:
		save()
	_watch_speed(delta)
	_move(delta)
	location = room.place if is_instance_valid(room) else KLMap.nearest_location(player_pos)
	if is_instance_valid(room):
		_guest_timer -= delta
		if _guest_timer <= 0.0:
			_guest_timer = 0.5
			room.show_guests(view.people.occupants(room.place))
	if waypoint.is_finite() and player_pos.distance_to(waypoint) < 1.8:
		waypoint = Vector2.INF
		hud.toast("Sampai di tujuan.")
	KLSfx.ambience(delta, state.hour, farm.is_raining(), is_instance_valid(room))
	if not route.is_empty():
		_update_route(delta)
	hud.set_action("" if busy() else _action_text())
	_update_guide()
	var tracker := _tracker()
	hud.refresh(state, farm.is_raining(), tracker[0], tracker[1], tracker[2])
	hud.set_place(KLMap.district(player_pos), KLKota.localize(room.place) if is_instance_valid(room) else KLMap.street(player_pos))

# Turunkan grafis satu tingkat bila permainan tersendat beberapa detik berturut-turut.
func _watch_speed(delta: float) -> void:
	if not KLSettings.auto_quality or KLSettings.quality == 0:
		return
	_slow = _slow + delta if Engine.get_frames_per_second() < 26 else 0.0
	if _slow > 6.0:
		_slow = -4.0
		KLSettings.quality -= 1
		apply_settings()
		hud.toast("Grafis diturunkan ke %s agar lebih lancar." % KLSettings.QUALITY[KLSettings.quality])

func _move(delta: float) -> void:
	var direction := Vector2.ZERO
	if not busy():
		direction = controls.move_vector if controls.move_vector.length() > 0.15 else Vector2.ZERO
		if direction == Vector2.ZERO:
			direction = Vector2(
				int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
				int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))).limit_length(1.0)
	# Arah layar -> arah dunia mengikuti arah pandang kamera.
	var inside := is_instance_valid(room)
	var on_foot := inside or transport.active().is_empty()
	var running := on_foot and state.energy > 5 and (hud.run_button.button_pressed or Input.is_physical_key_pressed(KEY_SHIFT))
	var motion := (view.forward() * -direction.y - view.forward().orthogonal() * direction.x) * WALK_SPEED * delta * (0.75 if inside else transport.speed_multiplier()) * (RUN if running else 1.0)
	if state.energy <= 0:
		motion *= 0.5
	if running and direction != Vector2.ZERO:
		_run_cost += delta
		if _run_cost > 4.0:
			_run_cost = 0.0
			state.use_energy(1)
	view.running = running
	if inside:
		if acting:
			return
		var target := room.slide(room_pos, motion)
		var step := target - room_pos
		room_pos = target
		view.place_player(room_pos + _room_offset(), step)
		KLSfx.steps(delta if step != Vector2.ZERO else 0.0, "", running)
		return
	var next := KLMap.slide(player_pos, motion)
	var moved := next - player_pos
	player_pos = next
	state.position = player_pos if KLRantauSystem.city(state) == KLMap.city_id else Vector2.INF
	view.place_player(player_pos, moved)
	transport.travel(moved.length())
	KLSfx.steps(delta if moved != Vector2.ZERO else 0.0, transport.active(), running)

func _update_guide() -> void:
	var target := quests.target_location()
	if not route.is_empty():
		target = route.stops[route.done]
	if waypoint.is_finite():
		target = ""
	if is_instance_valid(room):
		var spot := room.spot_for("exit")
		if target == room.place:
			var wanted := "sleep" if quests.current().get("stat", "") == "sleep" else ("manage" if target == "Rumah" else "service")
			spot = room.spot_for(wanted)
		view.guide_target = spot.stand + _room_offset() if waypoint.is_finite() or not target.is_empty() else Vector2.INF
		return
	view.guide_target = outdoor_target() if waypoint.is_finite() or location != target else Vector2.INF

# Titik di desa yang sedang ditunjuk panah; dipakai juga oleh peta.
func outdoor_target() -> Vector2:
	if waypoint.is_finite():
		return waypoint
	var target: String = route.stops[route.done] if not route.is_empty() else quests.target_location()
	return KLMap.entrance(target) if not target.is_empty() else Vector2.INF

func _tracker() -> Array:
	if not route.is_empty():
		return ["ANTAR PAKET %d/%d" % [route.done + 1, route.stops.size()], route.stops[route.done], "Makin cepat makin besar upahnya!" + _gap(KLMap.entrance(route.stops[route.done]))]
	var quest := quests.current()
	if quest.is_empty():
		return ["", "", ""]
	var text: String = "%s (%s)" % [quest.text, panel._progress_text(quests.progress(quest), quest.target)] if int(quest.target) > 1 else quest.text
	return ["MISI UTAMA", quest.title, text + _gap(outdoor_target())]

func _gap(to: Vector2) -> String:
	var far := to.distance_to(player_pos) if to.is_finite() else 0.0
	return " • %d m" % roundi(far) if far > 3.0 else ""

func _action_text() -> String:
	if not route.is_empty():
		return ""
	if is_instance_valid(room):
		var spot := room.nearest(room_pos)
		return "%s %s" % [spot.icon, spot.label] if not spot.is_empty() else ""
	var villager := _near_villager()
	if not villager.is_empty():
		return KLKota.localize("💬 Sapa " + villager.data.name)
	if location == "Sawah":
		match farm.next_action(_plot()):
			"plant": return "🌱 Tanam (%d benih)" % state.item_count("Benih Padi")
			"water": return "💧 Siram"
			"fertilize": return "🧪 Beri pupuk"
			"harvest": return "🌾 Panen!"
		if state.job_id == "farmer":
			return "💼 Kerja di sawah"
		return "🌾 " + farm.status(_plot())
	if _can_enter(location):
		return KLKota.localize("🚪 Masuk %s" % location)
	return "%s %s" % [KLMap.PLACES[location].icon, KLKota.localize(location)] if not location.is_empty() else ""

# Warga yang bisa disapa: di jalan cukup dekat, di depan sebuah tempat harus benar-benar di sampingnya.
func _near_villager() -> Dictionary:
	var villager := view.nearest_villager(player_pos)
	if villager.is_empty() or location.is_empty():
		return villager
	var p: Vector3 = villager.actor.position
	return villager if player_pos.distance_to(Vector2(p.x, p.z)) < 1.0 else {}

func _can_enter(place: String) -> bool:
	return KLInterior.enterable(place) and (place != "Warungku" or business.owned())

func _plot() -> String:
	return KLFarmSystem.PLOTS[KLMap.nearest_plot(player_pos)]

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or busy():
		return
	match event.keycode:
		KEY_E, KEY_SPACE, KEY_ENTER: interact()
		KEY_I, KEY_B: open_page("bag")
		KEY_M: open_page("travel")
		KEY_Q: open_page("quests")
		KEY_ESCAPE, KEY_TAB: open_page("phone")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not busy():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			view.zoom = maxf(0.7, view.zoom - 0.08)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			view.zoom = minf(1.7, view.zoom + 0.08)

# --- Aksi --------------------------------------------------------------------

func report(message: String) -> void:
	if message.is_empty():
		return
	KLSfx.play("error" if message.begins_with("!") else "coin")
	_log(message)
	hud.toast(message)
	_after_change()
	save()

func _after_change() -> void:
	quests.check()
	view.refresh_world()
	view.mark_villagers(quests)
	if is_instance_valid(room):
		if room.place == "Rumah" and _room_signature != _furniture_signature():
			_build_room("Rumah")
	else:
		view.avatar.ride(transport.active())
	view.avatar.set_carry(not route.is_empty())
	state.changed.emit()

func _log(message: String) -> void:
	messages.push_front("%02d.%02d  %s" % [state.hour, state.minute, KLKota.localize(message.trim_prefix("!"))])
	messages.resize(mini(messages.size(), 20))

func interact() -> void:
	if busy():
		return
	if is_instance_valid(room):
		_use(room.nearest(room_pos))
		return
	if not route.is_empty():
		return
	var villager := _near_villager()
	if not villager.is_empty():
		_talk(villager)
		return
	if location == "Sawah":
		var action := farm.next_action(_plot())
		if action.is_empty() and state.job_id == "farmer":
			open_page("job")
		else:
			report(farm.act(_plot(), action))
		return
	if location.is_empty():
		return
	if _can_enter(location):
		enter_room(location)
		return
	_visit()

# Bicara dengan penjaga atau membuka layanan di lokasi sekarang.
func _visit() -> void:
	if KLMenuPanel.KEEPERS[location][0] != "":
		state.record("talk_" + location)
		quests.check()
	open_page(location)

# --- Ruang dalam --------------------------------------------------------------

func _room_offset() -> Vector2:
	return Vector2(KLInterior.ORIGIN.x, KLInterior.ORIGIN.z)

func _furniture_signature() -> Array:
	return [state.world_flags["furniture"].duplicate(), state.home_id]

func enter_room(place: String) -> void:
	KLSfx.play("door")
	_build_room(place)
	room_pos = room.door() + Vector2(0, -0.5)
	view.indoors = true
	business.attended = place == "Warungku"
	view.avatar.ride("")
	view.place_player(room_pos + _room_offset(), Vector2(0, -1), true)
	view.avatar.rotation.y = PI
	_blink()

func _build_room(place: String) -> void:
	if is_instance_valid(room):
		room.queue_free()
	room = KLInterior.new()
	room.build(place, state, business)
	view.add_child(room)
	room.set_process(not busy())
	_room_signature = _furniture_signature()
	_guest_timer = 0.0
	if not room.walkable(room_pos):
		room_pos = room.door() + Vector2(0, -0.5)

func leave_room() -> void:
	if not is_instance_valid(room):
		return
	room.queue_free()
	room = null
	view.indoors = false
	business.attended = false
	view.avatar.set_pose("")
	view.avatar.ride(transport.active())
	view.place_player(player_pos, Vector2.ZERO, true)
	view.look_open()
	_blink()

# Titik interaksi: tempatkan karakter pada bendanya, mainkan pose, baru hasilnya keluar.
func _use(spot: Dictionary) -> void:
	if spot.is_empty():
		return
	if spot.action == "exit":
		KLSfx.play("door")
		leave_room()
		return
	if float(spot.time) > 0.0:
		acting = true
		_update_pause()
		var actor := view.avatar
		var anchor: Vector3 = spot.anchor
		actor.moving = false
		actor.position = KLInterior.ORIGIN + anchor + Vector3(0, 0.03, 0)
		actor.rotation.y = spot.yaw
		actor.set_pose(spot.pose)
		await get_tree().create_timer(float(spot.time)).timeout
		acting = false
		if is_instance_valid(view.avatar):
			view.avatar.set_pose("")
		room_pos = spot.stand
		view.place_player(room_pos + _room_offset(), Vector2.ZERO)
		_update_pause()
	_result(spot)

func _result(spot: Dictionary) -> void:
	match spot.action:
		"sleep": report(sleep_at_home() if life.can_sleep() or state.energy < 35 else nap_at_home())
		"sit": report(_rest(10, 2, 2, "Duduk sebentar, kaki terasa ringan."))
		"relax": report(_rest(30, 4, 10, "Santai di sofa. Suasana hati membaik."))
		"tv": report(_rest(60, 0, 14, "Acaranya seru! Suasana hati membaik."))
		"pray": report(_rest(20, 0, 8, "Hati terasa tenang."))
		"read": report(_read())
		"cook": open_page("cook")
		"wardrobe": open_page("wardrobe")
		"storage": open_page("storage")
		"manage": open_page("Rumah")
		"computer": open_page("jobs")
		"talk": _talk(view.people.find(spot.who))
		"eat", "service": _visit()

func _rest(minutes: int, energy: int, cheer: int, message: String) -> String:
	life.advance(minutes)
	state.energy = mini(100, state.energy + energy)
	state.cheer(cheer)
	return message

func _read() -> String:
	life.advance(60)
	state.cheer(3)
	if int(state.world_flags.get("read_day", 0)) == state.day:
		return "Membaca ulang buku tadi. Menyenangkan."
	state.world_flags["read_day"] = state.day
	state.add_xp(15)
	return "Ilmu baru! +15 XP."

func cook(dish: String) -> String:
	if not shop.can_cook(dish):
		return "!Bahan masakan kurang."
	panel.close()
	var stove := room.spot_for("cook").duplicate() if is_instance_valid(room) else {}
	if not stove.is_empty():
		stove.time = 2.2
		stove.pose = "work"
		stove.action = "none"
		await _use(stove)
	life.advance(30)
	report(shop.cook(dish))
	return ""

func set_look(look: Dictionary) -> void:
	state.world_flags["look"] = look.duplicate()
	view.dress()

func logout() -> String:
	state.forget_login()
	firebase.restore(state)
	return "Keluar dari akun. Permainan di perangkat ini tetap aman."

func set_waypoint(at: Vector2, label: String) -> String:
	waypoint = at
	panel.close()
	return "Tujuan: %s. Ikuti berlian kuning." % label

func _talk(villager: Dictionary) -> void:
	if villager.is_empty():
		return
	var who: String = villager.data.name
	villager_line = villager.data.lines.pick_random()
	KLSfx.play("tap")
	var key := "talked_" + who
	if int(state.world_flags.get(key, 0)) != state.day:
		state.world_flags[key] = state.day
		state.record("talk")
		quests.befriend(who, 3)
		state.add_xp(5)
		if state.stat("talk") % 3 == 0:
			state.reputation += 1
	_after_change()
	open_page("warga:" + who)

func start_shift() -> String:
	var problem := career.shift_problem()
	if not problem.is_empty():
		return problem
	var job: Dictionary = KLCareerSystem.JOBS[state.job_id]
	panel.close()
	if job.kind == "route":
		_start_route(func(score: float): report(career.finish_shift(score)))
		return "Antar paket ke lokasi yang ditunjuk berlian kuning!"
	_play_work(job.kind, job.task, career.raise_level(state.job_id), func(score: float):
		life.advance(180)
		report(career.finish_shift(score)))
	return ""

func work_project(id: String) -> String:
	var problem := freelance.problem()
	if not problem.is_empty():
		return problem
	var data: Dictionary = KLFreelanceSystem.PROJECTS[id]
	panel.close()
	if data.kind == "route":
		_start_route(func(score: float): report(freelance.finish_session(id, score)))
		return "%s. Ikuti berlian kuning!" % data.task
	_play_work(data.kind, data.task, int(data.level), func(score: float):
		life.advance(KLFreelanceSystem.MINUTES)
		report(freelance.finish_session(id, score)))
	return ""

func _play_work(kind: String, task: String, difficulty: int, done: Callable) -> void:
	if kind == "timing":
		_play_timing(task, 4, done)
		return
	var game := KLChoiceGame.new()
	_ui.add_child(game)
	game.start(task, KLChoiceGame.build_rounds(kind, difficulty))
	_begin_minigame(game, done)

func _play_timing(title: String, rounds: int, done: Callable) -> void:
	var game := KLTimingGame.new()
	_ui.add_child(game)
	game.start(title, rounds)
	_begin_minigame(game, done)

func _begin_minigame(game: Control, done: Callable) -> void:
	minigame = game
	minigame.finished.connect(func(score: float):
		minigame = null
		_update_pause()
		done.call(score))
	_update_pause()

func _start_route(done: Callable) -> void:
	var options := []
	for place in KLMap.PLACES:
		if not place in ["Agen Ekspedisi", "Embung", "Warungku", "Rumah"]:
			options.append(place)
	options.shuffle()
	var stops := options.slice(0, 3)
	var distance := 0.0
	var from := player_pos
	for stop in stops:
		var to := KLMap.entrance(stop)
		var last := from
		for step in KLMap.walk(from, to):
			distance += last.distance_to(step)
			last = step
		from = to
	leave_room()
	route = {"stops": stops, "done": 0, "finish": done, "elapsed": 0.0, "par": distance / WALK_SPEED * 1.25 + 8.0}
	view.avatar.set_carry(true)

func _update_route(delta: float) -> void:
	if not busy():
		route.elapsed += delta
	if location != route.stops[route.done]:
		return
	route.done += 1
	if route.done < route.stops.size():
		KLSfx.play("coin")
		hud.toast("Paket %d diterima!" % route.done)
		return
	var score := clampf(route.par / maxf(1.0, route.elapsed), 0.2, 1.0)
	var finish: Callable = route.finish
	route = {}
	finish.call(score)

func start_fishing() -> String:
	if state.item_count("Umpan") < 1:
		return "!Umpan habis."
	if state.energy < 6:
		return "!Terlalu lelah untuk memancing."
	panel.close()
	state.add_item("Umpan", -1)
	state.use_energy(6)
	_play_timing("Tarik saat ikan menyambar!", 2, func(score: float):
		life.advance(40)
		var caught := 2 if score >= 0.99 else (1 if score >= 0.35 else 0)
		if caught == 0:
			report("!Ikannya lepas. Coba lagi!")
			return
		state.add_item("Ikan", caught)
		state.record("fish", caught)
		state.add_xp(8 * caught)
		report("Dapat %d Ikan!" % caught))
	return ""

# Hiburan di mal dan alun-alun: bayar, habiskan waktu, suasana hati naik.
const LEISURE := {
	"stroll": ["🚶", "Jalan-jalan", 0, 30, 6, "Kaki pegal, hati senang."],
	"arcade": ["🎮", "Main gim arkade", 20000, 45, 14, "Skormu masuk papan peringkat!"],
	"cinema": ["🎬", "Nonton film", 40000, 120, 26, "Filmnya seru sampai akhir!"],
	"bench": ["🌳", "Duduk di taman", 0, 20, 5, "Angin sore menyegarkan."],
	"photo": ["📷", "Foto di tugu", 10000, 10, 6, "Fotonya bagus, langsung dikirim ke keluarga."]
}

func leisure(id: String) -> String:
	var data: Array = LEISURE[id]
	if state.cash < int(data[2]):
		return "!Uang tidak cukup."
	state.cash -= int(data[2])
	return _rest(data[3], 0, data[4], data[5])

func give_infaq() -> String:
	if state.cash < 10000:
		return "!Uang tidak cukup."
	state.cash -= 10000
	state.reputation += 1
	state.world_flags["infaq_day"] = state.day
	return "Terima kasih, semoga berkah. Reputasi +1."

func take_class() -> String:
	if state.hour < 7 or state.hour >= 20:
		return "!Kelas buka pukul 07.00–20.00."
	if state.cash < 40000:
		return "!Uang tidak cukup."
	if state.energy < 10:
		return "!Terlalu lelah untuk belajar."
	state.cash -= 40000
	state.use_energy(10)
	state.world_flags["class_day"] = state.day
	life.advance(120)
	state.add_xp(45)
	return "Kelas selesai. +45 XP!"

func sleep_at_home() -> String:
	panel.close()
	_blink()
	var message := life.sleep(housing.sleep_energy(), 10 + housing.comfort() * 3)
	save()
	if not state.uid.is_empty():
		firebase.save_player(state.to_dict(), true)
	return message

func nap_at_home() -> String:
	life.advance(60)
	state.energy = mini(100, state.energy + housing.nap_energy())
	return "Istirahat sebentar. Energi %d%%." % state.energy

func take_ojek(place: String) -> String:
	var problem := transport.pay_fare()
	if not problem.is_empty():
		return problem
	_teleport(place)
	life.advance(5)
	panel.close()
	return "Tiba di %s." % place

func _teleport(place: String) -> void:
	leave_room()
	player_pos = KLMap.entrance(place)
	view.place_player(player_pos, Vector2.ZERO, true)
	view.look_open()
	_blink()

func cycle_vehicle() -> String:
	var options: Array = [""] + state.vehicles
	return transport.ride(options[(options.find(transport.active()) + 1) % options.size()])

func build_here(id: String) -> String:
	if is_instance_valid(room):
		return "!Keluar dulu ke lahan terbuka."
	# Di depan pemain, searah pandangan kamera.
	var half: float = KLConstructionSystem.RECIPES[id].size
	var result := construction.build(id, player_pos + view.forward() * (half + 0.9), rad_to_deg(view.yaw) + 180.0)
	if not result.begins_with("!"):
		panel.close()
	return result

func _on_new_day() -> void:
	bank.on_new_day()
	housing.on_new_day()
	freelance.on_new_day()
	ventures.on_new_day()
	construction.on_new_day()
	quests.on_new_day()
	var raining := randf() < float(KLKota.data().hujan)
	state.world_flags["raining"] = raining
	if raining:
		farm.on_rain()
		hud.toast("Hujan turun. Sawah tersiram sendiri!")
	_after_change()

func _on_fainted() -> void:
	route = {}
	panel.close()
	_teleport("Rumah")
	KLSfx.play("error")

func _blink() -> void:
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 0.7)

# --- Simpan & keluar -----------------------------------------------------------

func apply_settings() -> void:
	KLSettings.apply(get_viewport())
	view.apply_quality(KLSettings.quality)
	KLSettings.save_all()

func save() -> bool:
	_autosave = 0.0
	return state.save_local()

func save_now() -> String:
	return "Permainan tersimpan." if save() else "!Gagal menyimpan. Periksa ruang penyimpanan."

func save_cloud() -> String:
	save()
	firebase.save_player(state.to_dict())
	return ""

# Merantau ke kota lain. Kosong berarti berangkat; selain itu alasan kenapa belum bisa.
func depart(id: String, ride: String) -> String:
	if not route.is_empty():
		return "!Selesaikan dulu antaranmu."
	var trouble := rantau.problem(id, ride)
	if not trouble.is_empty():
		return trouble
	leave_room()
	panel.close()
	process_mode = Node.PROCESS_MODE_DISABLED
	var message := rantau.depart(id, ride)
	travelled.emit(message)
	return ""

func exit_to_menu() -> void:
	leave_room()
	save()
	exit_requested.emit()

func _notification(what: int) -> void:
	# Tombol kembali Android: tutup panel dulu, kalau tidak ada panel buka menu HP.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and panel != null:
		if panel.visible:
			panel.back()
		elif not busy():
			open_page("phone")
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and state != null and life != null:
		save()
