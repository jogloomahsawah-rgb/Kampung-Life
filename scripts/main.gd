extends Node
class_name KLGame

# Penghubung: gerak pemain, aksi di lokasi, dan alur antar sistem.
signal exit_requested

const WALK_SPEED := 4.6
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
var firebase: KLFirebaseService
var hud: KLHudUI
var panel: KLMenuPanel
var controls: KLMobileControls
var minigame: Control

var player_pos := Vector2.ZERO
var location := ""
# Rute kurir yang sedang berjalan: {stops, done, elapsed, par}
var route := {}
var _autosave := 0.0
var _ui: CanvasLayer
var _fade: ColorRect

var villager_line := ""
var _slow := -4.0

func setup(game_state: KLGameState, village: KLVillage3DView) -> void:
	state = game_state
	view = village

func _ready() -> void:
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
	state.toast.connect(hud.toast)
	quests.completed.connect(func(message):
		KLSfx.play("win")
		hud.toast(message))
	apply_settings()
	_after_change()
	if state.stat("shift") == 0 and state.day == 1:
		hud.toast("Selamat datang di Sukamaju, %s! Ikuti panah kuning." % state.player_name)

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
	return panel.visible or is_instance_valid(minigame)

func _update_pause() -> void:
	life.running = not busy()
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
	location = KLMap.nearest_location(player_pos)
	if not route.is_empty():
		_update_route(delta)
	hud.set_action("" if busy() else _action_text())
	_update_guide()
	var tracker := _tracker()
	hud.refresh(state, farm.is_raining(), tracker[0], tracker[1])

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
	# Arah layar -> arah dunia; kamera melihat dari sudut 45 derajat.
	var motion := direction.rotated(-PI / 4.0) * WALK_SPEED * transport.speed_multiplier() * delta
	if state.energy <= 0:
		motion *= 0.5
	var next := KLMap.slide(player_pos, motion)
	var moved := next - player_pos
	player_pos = next
	state.position = player_pos
	view.place_player(player_pos, moved)

func _update_guide() -> void:
	var target := quests.target_location()
	if not route.is_empty():
		target = route.stops[route.done]
	view.guide_target = KLMap.entrance(target) if not target.is_empty() and location != target else Vector2.INF

func _tracker() -> Array:
	if not route.is_empty():
		return ["📦 Antar paket %d/%d" % [route.done + 1, route.stops.size()], "Ke %s. Makin cepat makin besar upahnya!" % route.stops[route.done]]
	var quest := quests.current()
	if quest.is_empty():
		return ["", ""]
	return ["⭐ " + quest.title, "%s (%s)" % [quest.text, panel._progress_text(quests.progress(quest), quest.target)] if int(quest.target) > 1 else quest.text]

func _action_text() -> String:
	if not route.is_empty():
		return ""
	if location == "Sawah":
		match farm.next_action(_plot()):
			"plant": return "🌱 Tanam (%d benih)" % state.item_count("Benih Padi")
			"water": return "💧 Siram"
			"fertilize": return "🧪 Beri pupuk"
			"harvest": return "🌾 Panen!"
		if state.job_id == "farmer":
			return "💼 Kerja di sawah"
		return "🌾 " + farm.status(_plot())
	var villager := view.nearest_villager(player_pos)
	if not villager.is_empty() and location.is_empty():
		return "💬 Sapa " + villager.data.name
	return "%s %s" % [KLMap.PLACES[location].icon, location] if not location.is_empty() else ""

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
	hud.toast(message)
	_after_change()
	save()

func _after_change() -> void:
	quests.check()
	view.refresh_world()
	view.mark_villagers(quests)
	view.avatar.ride(transport.active())
	state.changed.emit()

func interact() -> void:
	if busy() or not route.is_empty():
		return
	if location == "Sawah":
		var action := farm.next_action(_plot())
		if action.is_empty() and state.job_id == "farmer":
			open_page("job")
		else:
			report(farm.act(_plot(), action))
		return
	if location.is_empty():
		_talk()
		return
	if KLMenuPanel.KEEPERS[location][0] != "":
		state.record("talk_" + location)
		quests.check()
	open_page(location)

func _talk() -> void:
	var villager := view.nearest_villager(player_pos)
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
		return "Antar paket ke lokasi yang ditunjuk panah!"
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
		return "%s. Ikuti panah!" % data.task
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
		distance += absf(to.x - from.x) + absf(to.y - from.y)
		from = to
	route = {"stops": stops, "done": 0, "finish": done, "elapsed": 0.0, "par": distance / WALK_SPEED * 1.25 + 8.0}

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
	player_pos = KLMap.entrance(place)
	view.place_player(player_pos, Vector2.ZERO, true)
	_blink()

func cycle_vehicle() -> String:
	var options: Array = [""] + state.vehicles
	return transport.ride(options[(options.find(transport.active()) + 1) % options.size()])

func build_here(id: String) -> String:
	# Di belakang pemain (menjauhi kamera) agar tidak menutupi pandangan.
	var half: float = KLConstructionSystem.RECIPES[id].size
	var result := construction.build(id, player_pos + Vector2(-1, -1).normalized() * (half + 0.9))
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
	var raining := randf() < 0.25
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

func exit_to_menu() -> void:
	save()
	exit_requested.emit()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and state != null and life != null:
		save()
