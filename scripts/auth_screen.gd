extends Control
class_name KLAuthScreen

signal authenticated
var firebase: KLFirebaseService
var status_label: Label
var email_input: LineEdit
var password_input: LineEdit
var name_input: LineEdit
var gender_select: OptionButton
var _creating := false

func _ready() -> void:
	firebase = KLFirebaseService.new()
	add_child(firebase)
	firebase.auth_success.connect(_on_auth_success)
	firebase.auth_error.connect(_on_auth_error)
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#dcebd4")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 500)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = "KAMPUNG LIFE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Build Your Life. Create Your Story."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	email_input = _line("Email")
	box.add_child(email_input)
	password_input = _line("Password")
	password_input.secret = true
	box.add_child(password_input)
	name_input = _line("Nama karakter (untuk registrasi)")
	box.add_child(name_input)
	gender_select = OptionButton.new()
	gender_select.add_item("Laki-laki")
	gender_select.add_item("Perempuan")
	box.add_child(gender_select)
	var login := Button.new()
	login.text = "MASUK"
	login.pressed.connect(func(): _creating = false; firebase.login(email_input.text, password_input.text))
	box.add_child(login)
	var register := Button.new()
	register.text = "BUAT AKUN"
	register.pressed.connect(func(): _creating = true; firebase.register(email_input.text, password_input.text))
	box.add_child(register)
	status_label = Label.new()
	status_label.text = "Gunakan akun Firebase Authentication."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.custom_minimum_size = Vector2(0, 110)
	status_label.add_theme_font_size_override("font_size", 12)
	box.add_child(status_label)

func _line(placeholder_text: String) -> LineEdit:
	var line := LineEdit.new()
	line.placeholder_text = placeholder_text
	line.custom_minimum_size.y = 46
	return line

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
	status_label.text = "GAGAL REGISTRASI / LOGIN\n" + message
	status_label.custom_minimum_size.y = 140
	status_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
