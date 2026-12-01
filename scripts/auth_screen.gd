extends Control
class_name KLAuthScreen

signal authenticated
var firebase: KLFirebaseService
var status_label: Label
var email_input: LineEdit
var password_input: LineEdit
var name_input: LineEdit
var gender_select: OptionButton
var home_panel: VBoxContainer
var auth_panel: VBoxContainer
var continue_button: Button
var _creating := false
var _saved_game_exists := false

const INK := Color("#17221d")
const DEEP := Color("#202e27")
const PANEL := Color("#293a31")
const CREAM := Color("#f3efdf")
const MUTED := Color("#b8c4b8")
const GOLD := Color("#d9ad62")
const GOLD_DARK := Color("#b8873e")

func _ready() -> void:
	firebase = KLFirebaseService.new()
	add_child(firebase)
	firebase.auth_success.connect(_on_auth_success)
	firebase.auth_error.connect(_on_auth_error)
	var state := get_node_or_null("/root/GameState") as KLGameState
	if state:
		_saved_game_exists = FileAccess.file_exists(KLGameState.SAVE_PATH)
	_build_ui()

func _build_ui() -> void:
	# Deep, quiet background with restrained village-inspired shapes.
	var bg := ColorRect.new()
	bg.color = INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var glow := ColorRect.new()
	glow.color = Color("#263c30")
	glow.anchor_left = 0.48
	glow.anchor_top = 0.0
	glow.anchor_right = 1.0
	glow.anchor_bottom = 1.0
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	var stripe := ColorRect.new()
	stripe.color = Color("#344b3a")
	stripe.anchor_left = 0.0
	stripe.anchor_top = 0.0
	stripe.anchor_right = 0.018
	stripe.anchor_bottom = 1.0
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stripe)

	var layout := HBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 0)
	add_child(layout)

	var left_space := Control.new()
	left_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(left_space)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(430, 0)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = PANEL
	card_style.corner_radius_top_left = 18
	card_style.corner_radius_top_right = 18
	card_style.corner_radius_bottom_left = 18
	card_style.corner_radius_bottom_right = 18
	card_style.border_width_left = 1
	card_style.border_width_top = 1
	card_style.border_width_right = 1
	card_style.border_width_bottom = 1
	card_style.border_color = Color("#53634f")
	card_style.content_margin_left = 30
	card_style.content_margin_right = 30
	card_style.content_margin_top = 26
	card_style.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", card_style)
	layout.add_child(card)

	var right_space := Control.new()
	right_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(right_space)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	card.add_child(content)

	var eyebrow := Label.new()
	eyebrow.text = "DESA SUKAMAJU  /  LIFE SIMULATOR"
	eyebrow.add_theme_color_override("font_color", GOLD)
	eyebrow.add_theme_font_size_override("font_size", 11)
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(eyebrow)

	var title := Label.new()
	title.text = "KAMPUNG LIFE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", CREAM)
	title.add_theme_font_size_override("font_size", 34)
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Bangun hidupmu. Mulai dari desa."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", MUTED)
	subtitle.add_theme_font_size_override("font_size", 14)
	content.add_child(subtitle)

	var divider := ColorRect.new()
	divider.color = GOLD_DARK
	divider.custom_minimum_size = Vector2(54, 2)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(divider)

	home_panel = VBoxContainer.new()
	home_panel.add_theme_constant_override("separation", 9)
	content.add_child(home_panel)

	var play_button := _button("MULAI BERMAIN", true)
	play_button.pressed.connect(func(): _play_as_guest(false))
	home_panel.add_child(play_button)

	continue_button = _button("LANJUTKAN PERMAINAN", false)
	continue_button.disabled = not _saved_game_exists
	continue_button.pressed.connect(func(): _play_as_guest(true))
	home_panel.add_child(continue_button)

	var account_button := _button("AKUN & CLOUD SAVE", false)
	account_button.pressed.connect(_show_auth_form)
	home_panel.add_child(account_button)

	var settings_button := _button("PENGATURAN", false)
	settings_button.pressed.connect(_show_settings)
	home_panel.add_child(settings_button)

	var guest_note := Label.new()
	guest_note.text = "Bermain sebagai tamu • progres tersimpan di perangkat"
	guest_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guest_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guest_note.add_theme_color_override("font_color", MUTED)
	guest_note.add_theme_font_size_override("font_size", 11)
	home_panel.add_child(guest_note)

	auth_panel = VBoxContainer.new()
	auth_panel.add_theme_constant_override("separation", 8)
	content.add_child(auth_panel)
	auth_panel.hide()

	var auth_heading := Label.new()
	auth_heading.text = "SIMPAN PERJALANANMU"
	auth_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	auth_heading.add_theme_color_override("font_color", CREAM)
	auth_heading.add_theme_font_size_override("font_size", 19)
	auth_panel.add_child(auth_heading)

	var auth_hint := Label.new()
	auth_hint.text = "Masuk atau buat akun untuk menyimpan progres secara online."
	auth_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	auth_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auth_hint.add_theme_color_override("font_color", MUTED)
	auth_panel.add_child(auth_hint)

	email_input = _line("Alamat email")
	auth_panel.add_child(email_input)
	password_input = _line("Password")
	password_input.secret = true
	auth_panel.add_child(password_input)
	name_input = _line("Nama karakter (akun baru)")
	auth_panel.add_child(name_input)
	gender_select = OptionButton.new()
	gender_select.add_item("Laki-laki")
	gender_select.add_item("Perempuan")
	gender_select.custom_minimum_size.y = 42
	auth_panel.add_child(gender_select)

	var login := _button("MASUK", true)
	login.pressed.connect(func(): _creating = false; firebase.login(email_input.text, password_input.text))
	auth_panel.add_child(login)
	var register := _button("BUAT AKUN BARU", false)
	register.pressed.connect(func(): _creating = true; firebase.register(email_input.text, password_input.text))
	auth_panel.add_child(register)
	var back := _button("KEMBALI", false)
	back.pressed.connect(_show_home)
	auth_panel.add_child(back)

	status_label = Label.new()
	status_label.text = ""
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.custom_minimum_size = Vector2(0, 34)
	status_label.add_theme_color_override("font_color", Color("#f0c28a"))
	status_label.add_theme_font_size_override("font_size", 11)
	content.add_child(status_label)

	var footer := Label.new()
	footer.text = "KAMPUNG LIFE  •  BUILD YOUR OWN STORY"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_color_override("font_color", Color("#829184"))
	footer.add_theme_font_size_override("font_size", 9)
	content.add_child(footer)

func _button(caption: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", INK if primary else CREAM)
	b.add_theme_color_override("font_hover_color", INK if primary else GOLD)
	var normal := StyleBoxFlat.new()
	normal.bg_color = GOLD if primary else Color("#34463a")
	normal.border_color = GOLD_DARK if primary else Color("#596b58")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	var hover := normal.duplicate()
	hover.bg_color = Color("#edc77f") if primary else Color("#405746")
	var pressed := normal.duplicate()
	pressed.bg_color = Color("#c99a4f") if primary else Color("#26372d")
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _line(placeholder_text: String) -> LineEdit:
	var line := LineEdit.new()
	line.placeholder_text = placeholder_text
	line.custom_minimum_size.y = 42
	line.add_theme_color_override("font_color", CREAM)
	line.add_theme_color_override("font_placeholder_color", MUTED)
	var style := StyleBoxFlat.new()
	style.bg_color = DEEP
	style.set_corner_radius_all(7)
	style.set_border_width_all(1)
	style.border_color = Color("#53634f")
	style.content_margin_left = 10
	style.content_margin_right = 10
	line.add_theme_stylebox_override("normal", style)
	line.add_theme_stylebox_override("focus", style)
	return line

func _show_auth_form() -> void:
	home_panel.hide()
	auth_panel.show()
	status_label.text = "Akun diperlukan hanya untuk cloud save."
	email_input.grab_focus()

func _show_home() -> void:
	auth_panel.hide()
	home_panel.show()
	status_label.text = ""

func _show_settings() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "PENGATURAN"
	dialog.dialog_text = "Pengaturan grafis dan audio akan tersedia pada pembaruan berikutnya."
	add_child(dialog)
	dialog.popup_centered()

func _play_as_guest(load_saved: bool) -> void:
	var state := get_node_or_null("/root/GameState") as KLGameState
	if state:
		state.uid = ""
		state.email = ""
		state.id_token = ""
		state.refresh_token = ""
		if load_saved:
			state.load_local()
	authenticated.emit()

func _on_auth_success(uid: String, email: String) -> void:
	var state := get_node_or_null("/root/GameState") as KLGameState
	if state:
		state.uid = uid
		state.email = email
		state.id_token = firebase.id_token
		state.refresh_token = firebase.refresh_token
		if _creating and not name_input.text.strip_edges().is_empty():
			state.player_name = name_input.text.strip_edges()
		state.gender = "Perempuan" if gender_select.selected == 1 else "Laki-laki"
		state.save_local()
	authenticated.emit()

func _on_auth_error(message: String) -> void:
	status_label.text = "LOGIN / REGISTRASI GAGAL\n" + message
	status_label.custom_minimum_size.y = 110
	status_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
