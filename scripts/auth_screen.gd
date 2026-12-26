extends Control
class_name KLAuthScreen

signal start_requested

var state: KLGameState
var firebase: KLFirebaseService
var heading: VBoxContainer
var home_panel: VBoxContainer
var new_panel: VBoxContainer
var auth_panel: VBoxContainer
var cloud_panel: VBoxContainer
var play_button: Button
var name_input: LineEdit
var gender_select: OptionButton
var look_editor: KLLookEditor
var email_input: LineEdit
var password_input: LineEdit
var status_label: Label
var _cloud_data := {}
var _account_buttons: Array[Button] = []

func setup(game_state: KLGameState) -> void:
	state = game_state

func _ready() -> void:
	theme = KLUi.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	firebase = KLFirebaseService.new()
	add_child(firebase)
	firebase.auth_success.connect(_on_auth_success)
	firebase.auth_error.connect(_on_error)
	firebase.cloud_error.connect(_on_cloud_unavailable)
	firebase.reset_sent.connect(func():
		_set_account_buttons(true)
		_say("Jika email terdaftar, tautan ganti password sudah dikirim. Cek juga folder spam.", KLUi.GREEN))
	firebase.cloud_loaded.connect(_on_cloud_loaded)
	_build()
	_show(home_panel)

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
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	heading = _group(box)
	var name := KLUi.heading("KAMPUNG LIFE", 40)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_child(name)
	_centered(heading, "Dari Desa Sukamaju ke Kota Sukaraja.", 17, KLUi.MUTED)

	home_panel = _group(box)
	if state.has_save():
		play_button = _add(home_panel, "▶ Lanjutkan", _continue)
		_add(home_panel, "Permainan baru", func(): _show(new_panel), KLUi.PAPER_DARK)
	else:
		play_button = _add(home_panel, "▶ Mulai bermain", func(): _show(new_panel))
	_add(home_panel, "☁ Akun & simpan cloud", func(): _show(auth_panel), KLUi.PAPER_DARK)

	_add(home_panel, "Kebijakan privasi", func(): OS.shell_open(KLSettings.PRIVACY_URL), KLUi.PAPER_DARK)
	_centered(home_panel, "Versi %s" % ProjectSettings.get_setting("application/config/version"), 13, KLUi.MUTED)

	new_panel = _group(box)
	if state.has_save():
		new_panel.add_child(KLUi.label("Permainan lama di perangkat ini akan ditimpa.", 15, KLUi.RED, true))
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
	_add(new_panel, "Masuk ke desa", _new_game)
	_add(new_panel, "Kembali", func(): _show(home_panel), KLUi.PAPER_DARK)

	auth_panel = _group(box)
	email_input = _line(auth_panel, "Alamat email")
	email_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	password_input = _line(auth_panel, "Password (minimal 6 karakter)")
	password_input.secret = true
	_account_buttons = [
		_add(auth_panel, "Masuk", func(): _submit(false)),
		_add(auth_panel, "Buat akun baru", func(): _submit(true), KLUi.PAPER_DARK)]
	_account_buttons.append(_add(auth_panel, "Lupa password", _forgot, KLUi.PAPER_DARK))
	_add(auth_panel, "Kembali", func(): _show(home_panel), KLUi.PAPER_DARK)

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

func _add(parent: Control, text: String, callback: Callable, fill := KLUi.GOLD) -> Button:
	var b := KLUi.button(text, callback, fill, KLUi.PAPER if fill == KLUi.GOLD else KLUi.INK, Vector2(0, 54))
	b.add_theme_font_size_override("font_size", 20)
	parent.add_child(b)
	return b

func _line(parent: Control, placeholder: String) -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = placeholder
	l.custom_minimum_size.y = 46
	parent.add_child(l)
	return l

func _show(target: Control) -> void:
	for group in [home_panel, new_panel, auth_panel, cloud_panel]:
		group.visible = group == target
	heading.visible = target != new_panel # beri ruang untuk pembuat karakter
	status_label.text = ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and home_panel != null:
		if home_panel.visible:
			get_tree().quit()
		else:
			_show(home_panel)

func _say(text: String, color := KLUi.MUTED) -> void:
	status_label.text = text
	status_label.add_theme_color_override("font_color", color)

func _continue() -> void:
	if state.load_local():
		start_requested.emit()
	else:
		_say("Save rusak atau kosong. Mulai permainan baru.", KLUi.RED)

func _new_game() -> void:
	state.reset()
	var typed := name_input.text.strip_edges()
	state.player_name = typed if not typed.is_empty() else "Warga Baru"
	state.gender = gender_select.get_item_text(gender_select.selected)
	state.world_flags["look"] = look_editor.look.duplicate()
	state.save_local()
	start_requested.emit()

# --- Akun ----------------------------------------------------------------------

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
	_say("Masuk sebagai %s. Memeriksa cloud…" % email)
	firebase.load_player()

func _on_cloud_unavailable(message: String) -> void:
	_after_login({}, "Sudah masuk, tetapi cloud belum bisa dibaca: " + message)

func _on_cloud_loaded(data: Dictionary) -> void:
	_after_login(data, "")

# Pemain memilih sendiri save mana yang dipakai; tidak ada yang ditimpa diam-diam.
func _after_login(data: Dictionary, warning: String) -> void:
	_cloud_data = data
	for child in cloud_panel.get_children():
		child.queue_free()
	if not data.is_empty():
		_add(cloud_panel, "☁ Pakai cloud (hari %d)" % int(data.get("day", 1)), func():
			state.from_dict(_cloud_data)
			state.save_local()
			start_requested.emit())
	if state.has_save():
		_add(cloud_panel, "📱 Pakai perangkat (hari %d)" % int(state.read_local().get("day", 1)), _continue, KLUi.PAPER_DARK)
	_add(cloud_panel, "Permainan baru", func(): _show(new_panel), KLUi.PAPER_DARK)
	_show(cloud_panel)
	_say(warning if not warning.is_empty() else "Masuk sebagai %s" % state.email, KLUi.RED if not warning.is_empty() else KLUi.GREEN)
