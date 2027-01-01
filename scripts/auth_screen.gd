extends Control
class_name KLAuthScreen

signal start_requested
signal city_looked(id: String) # kota yang dilihat pemain, supaya mulai dibangun di belakang menu

var state: KLGameState
var firebase: KLFirebaseService
var heading: VBoxContainer
var home_panel: VBoxContainer
var new_panel: VBoxContainer
var city_panel: VBoxContainer
var city := KLKota.AWAL
var map: KLJavaMap
var _card: PanelContainer
var _city_name: Label
var _city_about: Label
var _look_timer: Timer
var auth_panel: VBoxContainer
var cloud_panel: VBoxContainer
var play_button: Button
var name_input: LineEdit
var gender_select: OptionButton
var look_editor: KLLookEditor
var email_input: LineEdit
var password_input: LineEdit
var status_label: Label
var enter_button: Button
var account_label: Label
var replace_warning: Label
var _sure := false # tekan kedua sebelum permainan lama diganti
var _cloud_data := {}
var _account_buttons: Array[Button] = []

func setup(game_state: KLGameState) -> void:
	state = game_state

func _ready() -> void:
	theme = KLUi.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	firebase = KLFirebaseService.new()
	add_child(firebase)
	firebase.restore(state)
	firebase.auth_success.connect(_on_auth_success)
	firebase.auth_error.connect(_on_error)
	firebase.cloud_error.connect(_on_cloud_unavailable)
	firebase.reset_sent.connect(func():
		_set_account_buttons(true)
		_say("Jika email terdaftar, tautan ganti password sudah dikirim. Cek juga folder spam.", KLUi.GREEN))
	firebase.cloud_loaded.connect(_on_cloud_loaded)
	_build()
	_show(home_panel)
	resized.connect(_fit_card)

func _build() -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 400
	card.add_theme_stylebox_override("panel", KLUi.edge(KLUi.GOLD, Color(KLUi.PAPER, 0.93), 20))
	center.add_child(card)
	_card = card
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	heading = _group(box)
	var name := KLUi.heading("KAMPUNG LIFE", 40)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_child(name)
	_centered(heading, "Dari desa kecil, merantau keliling Pulau Jawa.", 17, KLUi.MUTED)

	home_panel = _group(box)
	if state.has_save():
		play_button = _add(home_panel, "Lanjutkan", _continue, KLUi.GOLD, "t_play")
		_add(home_panel, "Permainan baru", func(): _show(new_panel), KLUi.PAPER_DARK, "t_plus")
	else:
		play_button = _add(home_panel, "Mulai bermain", func(): _show(new_panel), KLUi.GOLD, "t_play")
	var old := state.read_archive()
	if not old.is_empty():
		_add(home_panel, "Kembali ke permainan sebelumnya (hari %d)" % int(old.get("day", 1)), _restore, KLUi.PAPER_DARK, "t_undo").add_theme_font_size_override("font_size", 16)
	_add(home_panel, "Akun & simpan cloud", _open_account, KLUi.PAPER_DARK, "t_cloud")
	account_label = KLUi.label("", 13, KLUi.MUTED)
	account_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_panel.add_child(account_label)
	_add(home_panel, "Kebijakan privasi", func(): OS.shell_open(KLSettings.PRIVACY_URL), KLUi.PAPER_DARK, "t_shield")
	_centered(home_panel, "Versi %s" % ProjectSettings.get_setting("application/config/version"), 13, KLUi.MUTED)

	new_panel = _group(box)
	var identity := HBoxContainer.new()
	new_panel.add_child(identity)
	name_input = _line(identity, "Nama karaktermu")
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.max_length = 16
	gender_select = OptionButton.new()
	gender_select.add_item("Laki-laki")
	gender_select.add_item("Perempuan")
	gender_select.custom_minimum_size.y = 46
	identity.add_child(gender_select)
	look_editor = KLLookEditor.new().setup({}, false, KLCharacter.LOOKS.keys())
	new_panel.add_child(look_editor)
	gender_select.item_selected.connect(func(index):
		look_editor.female = index == 1
		look_editor.refresh())
	_add(new_panel, "Lanjut: pilih kota", func(): _show(city_panel))
	_add(new_panel, "Kembali", func(): _show(home_panel), KLUi.PAPER_DARK, "t_back")

	city_panel = _group(box)
	_centered(city_panel, "Mau mulai hidup di mana?", 21, KLUi.INK)
	map = KLJavaMap.new()
	map.picked.connect(_pick_city)
	city_panel.add_child(map)
	_city_name = KLUi.label("", 19, KLUi.GOLD, true)
	city_panel.add_child(_city_name)
	_city_about = KLUi.label("", 15, KLUi.INK, true)
	_city_about.custom_minimum_size.y = 62
	city_panel.add_child(_city_about)
	replace_warning = KLUi.label("", 15, KLUi.RED, true)
	city_panel.add_child(replace_warning)
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 9)
	city_panel.add_child(choices)
	_add(choices, "Kembali", func(): _show(new_panel), KLUi.PAPER_DARK, "t_back")
	enter_button = _add(choices, "", _enter)
	enter_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_look_timer = Timer.new()
	_look_timer.one_shot = true
	_look_timer.wait_time = 0.7
	_look_timer.timeout.connect(func(): city_looked.emit(city))
	add_child(_look_timer)

	auth_panel = _group(box)
	email_input = _line(auth_panel, "Alamat email")
	email_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	password_input = _line(auth_panel, "Password (minimal 6 karakter)")
	password_input.secret = true
	_account_buttons = [
		_add(auth_panel, "Masuk", func(): _submit(false)),
		_add(auth_panel, "Buat akun baru", func(): _submit(true), KLUi.PAPER_DARK)]
	_account_buttons.append(_add(auth_panel, "Lupa password", _forgot, KLUi.PAPER_DARK))
	_add(auth_panel, "Kembali", func(): _show(home_panel), KLUi.PAPER_DARK, "t_back")

	cloud_panel = _group(box)

	status_label = KLUi.label("", 15, KLUi.RED, true)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(status_label)

func _centered(parent: Control, text: String, font_size: int, color: Color) -> void:
	var l := KLUi.label(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)

func _group(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	parent.add_child(v)
	return v

func _add(parent: Control, text: String, callback: Callable, fill := KLUi.GOLD, icon := "") -> Button:
	var b := KLUi.button(text, callback, fill, KLUi.PAPER if fill == KLUi.GOLD else KLUi.INK, Vector2(0, 54))
	b.add_theme_font_size_override("font_size", 20)
	if not icon.is_empty():
		KLUi.set_icon(b, icon, 26)
	parent.add_child(b)
	return b

func _line(parent: Control, placeholder: String) -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = placeholder
	l.custom_minimum_size.y = 46
	parent.add_child(l)
	return l

# Peta Jawa memakai lebar layar, juga setelah HP diputar.
func _fit_card() -> void:
	_card.custom_minimum_size.x = minf(620.0 if city_panel.visible else 400.0, size.x - 24.0)

func _show(target: Control) -> void:
	for group in [home_panel, new_panel, city_panel, auth_panel, cloud_panel]:
		group.visible = group == target
	heading.visible = not target in [new_panel, city_panel] # beri ruang untuk pembuat karakter dan peta
	_fit_card()
	status_label.text = ""
	_sure = false
	account_label.visible = not state.uid.is_empty()
	account_label.text = "Masuk sebagai %s" % state.email
	_pick_city(city)
	if target != city_panel:
		_look_timer.stop()
	replace_warning.visible = state.has_save()
	replace_warning.text = "Di perangkat ini sudah ada permainan. Kamu akan ditanya sekali lagi sebelum menggantinya."

func _pick_city(id: String) -> void:
	city = id
	map.select(id)
	var data := KLKota.data(id)
	_city_name.text = "%s, %s" % [data.nama, data.prov]
	_city_about.text = "%s\n%s" % [data.ciri, KLJavaMap.facts(id)]
	enter_button.text = "Mulai di %s" % data.nama
	_sure = false
	if city_panel.visible:
		_look_timer.start()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and home_panel != null:
		if home_panel.visible:
			get_tree().quit()
		else:
			_show(new_panel if city_panel.visible else home_panel)

func _say(text: String, color := KLUi.MUTED) -> void:
	status_label.text = text
	status_label.add_theme_color_override("font_color", color)

func _continue() -> void:
	if state.load_local():
		start_requested.emit()
	else:
		_say("Save rusak atau kosong. Mulai permainan baru.", KLUi.RED)

func _enter() -> void:
	if state.has_save() and not _sure:
		_sure = true
		var saved := state.read_local()
		enter_button.text = "Ya, mulai dari awal"
		replace_warning.text = "Yakin? Permainan %s (hari %d) akan diganti." % [saved.get("playerName", "lama"), int(saved.get("day", 1))]
		if state.will_archive():
			replace_warning.text += " Cadangannya tetap bisa dibuka dari menu utama."
		return
	_new_game()

func _restore() -> void:
	if state.restore_archive():
		start_requested.emit()
	else:
		_say("Cadangan tidak bisa dibuka.", KLUi.RED)

func _new_game() -> void:
	if not state.archive_save():
		_say("Cadangan gagal ditulis, jadi permainan lama belum diganti. Periksa ruang penyimpanan.", KLUi.RED)
		return
	state.reset()
	var typed := name_input.text.strip_edges()
	state.player_name = typed if not typed.is_empty() else "Warga Baru"
	state.gender = gender_select.get_item_text(gender_select.selected)
	state.world_flags["look"] = look_editor.look.duplicate()
	state.world_flags["kota"] = city
	state.world_flags["asal"] = city
	state.save_local()
	start_requested.emit()

# --- Akun ----------------------------------------------------------------------

# Login diingat di perangkat, jadi cukup baca cloud tanpa mengisi password lagi.
func _open_account() -> void:
	if state.uid.is_empty():
		_show(auth_panel)
		return
	_clear_cloud_panel()
	_add(cloud_panel, "Kembali", func(): _show(home_panel), KLUi.PAPER_DARK, "t_back")
	_show(cloud_panel)
	_say("Masuk sebagai %s. Memeriksa cloud…" % state.email)
	firebase.load_player()

func _switch_account() -> void:
	state.forget_login()
	firebase.restore(state)
	_show(auth_panel)

func _clear_cloud_panel() -> void:
	for child in cloud_panel.get_children():
		child.queue_free()

func _submit(create: bool) -> void:
	_say("Menghubungi server…")
	_set_account_buttons(false)
	if create:
		firebase.register(email_input.text, password_input.text)
	else:
		firebase.login(email_input.text, password_input.text)

func _forgot() -> void:
	_say("Menghubungi server…")
	_set_account_buttons(false)
	firebase.send_reset(email_input.text)

func _set_account_buttons(enabled: bool) -> void:
	for b in _account_buttons:
		b.disabled = not enabled

func _on_error(message: String) -> void:
	_set_account_buttons(true)
	_say(message, KLUi.RED)

func _on_auth_success(uid: String, email: String) -> void:
	_set_account_buttons(true)
	state.uid = uid
	state.email = email
	state.id_token = firebase.id_token
	state.refresh_token = firebase.refresh_token
	state.save_login()
	_say("Masuk sebagai %s. Memeriksa cloud…" % email)
	firebase.load_player()

func _on_cloud_unavailable(message: String) -> void:
	if state.uid.is_empty(): # sesi berakhir: isi password lagi
		_show(auth_panel)
		_say("Sesi login berakhir. Silakan masuk lagi.", KLUi.RED)
		return
	_after_login({}, "Sudah masuk, tetapi cloud belum bisa dibaca: " + message)

func _on_cloud_loaded(data: Dictionary) -> void:
	_after_login(data, "")

# Pemain memilih sendiri save mana yang dipakai; tidak ada yang ditimpa diam-diam.
func _after_login(data: Dictionary, warning: String) -> void:
	if not auth_panel.visible and not cloud_panel.visible:
		return # pemain sudah pindah halaman; jangan ditarik kembali
	_cloud_data = data
	_clear_cloud_panel()
	var readable := warning.is_empty()
	if not data.is_empty():
		_add(cloud_panel, "Pakai cloud (hari %d)" % int(data.get("day", 1)), func():
			if not state.archive_save():
				_say("Cadangan gagal ditulis. Periksa ruang penyimpanan.", KLUi.RED)
				return
			state.from_dict(_cloud_data)
			state.cloud_stamp = firebase.loaded_stamp
			state.save_local()
			start_requested.emit(), KLUi.GOLD, "t_cloud")
	if state.has_save():
		_add(cloud_panel, "Pakai perangkat (hari %d)" % int(state.read_local().get("day", 1)), func(): _use_device(readable), KLUi.PAPER_DARK, "t_save")
	_add(cloud_panel, "Permainan baru", func(): _show(new_panel), KLUi.PAPER_DARK, "t_plus")
	_add(cloud_panel, "Ganti akun", _switch_account, KLUi.PAPER_DARK, "t_person")
	_add(cloud_panel, "Kembali", func(): _show(home_panel), KLUi.PAPER_DARK, "t_back")
	_show(cloud_panel)
	_say(warning if not warning.is_empty() else "Masuk sebagai %s" % state.email, KLUi.RED if not warning.is_empty() else KLUi.GREEN)

# Memilih save perangkat berarti cloud boleh ditimpa, tetapi hanya isi yang baru saja dilihat pemain.
func _use_device(cloud_seen: bool) -> void:
	if not state.load_local():
		_say("Save rusak atau kosong. Mulai permainan baru.", KLUi.RED)
		return
	if cloud_seen:
		state.cloud_stamp = firebase.loaded_stamp
		state.save_local()
	start_requested.emit()
