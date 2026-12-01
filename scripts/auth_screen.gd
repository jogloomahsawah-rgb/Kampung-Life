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
	panel.custom_minimum_size = Vector2(360, 420)
	center.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)

	var title := Label.new()
	title.text = "KAMPUNG LIFE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	root.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Build Your Life. Create Your Story."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(subtitle)

	home_panel = VBoxContainer.new()
	home_panel.add_theme_constant_override("separation", 12)
	root.add_child(home_panel)
	var play_button := Button.new()
	play_button.text = "MAIN LANGSUNG"
	play_button.custom_minimum_size.y = 54
	play_button.pressed.connect(_play_as_guest)
	home_panel.add_child(play_button)
	var login_button := Button.new()
	login_button.text = "LOGIN / SIMPAN PROGRES"
	login_button.custom_minimum_size.y = 54
	login_button.pressed.connect(_show_auth_form)
	home_panel.add_child(login_button)
	var note := Label.new()
	note.text = "Main tanpa akun bisa langsung dimulai. Progres tersimpan di perangkat ini. Login untuk menyimpan progres ke cloud."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_panel.add_child(note)

	auth_panel = VBoxContainer.new()
	auth_panel.add_theme_constant_override("separation", 8)
	root.add_child(auth_panel)
	auth_panel.hide()
	email_input = _line("Email")
	auth_panel.add_child(email_input)
	password_input = _line("Password")
	password_input.secret = true
	auth_panel.add_child(password_input)
	name_input = _line("Nama karakter (untuk akun baru)")
	auth_panel.add_child(name_input)
	gender_select = OptionButton.new()
	gender_select.add_item("Laki-laki")
	gender_select.add_item("Perempuan")
	auth_panel.add_child(gender_select)

	var login := Button.new()
	login.text = "MASUK"
	login.custom_minimum_size.y = 44
	login.pressed.connect(func(): _creating = false; firebase.login(email_input.text, password_input.text))
	auth_panel.add_child(login)
	var register := Button.new()
	register.text = "BUAT AKUN"
	register.custom_minimum_size.y = 44
	register.pressed.connect(func(): _creating = true; firebase.register(email_input.text, password_input.text))
	auth_panel.add_child(register)
	var back := Button.new()
	back.text = "KEMBALI"
	back.pressed.connect(_show_home)
	auth_panel.add_child(back)

	status_label = Label.new()
	status_label.text = ""
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.custom_minimum_size = Vector2(0, 55)
	status_label.add_theme_font_size_override("font_size", 12)
	root.add_child(status_label)

func _line(placeholder_text: String) -> LineEdit:
	var line := LineEdit.new()
	line.placeholder_text = placeholder_text
	line.custom_minimum_size.y = 46
	return line

func _show_auth_form() -> void:
	home_panel.hide()
	auth_panel.show()
	status_label.text = "Login untuk menyimpan progres ke akun Firebase."
	email_input.grab_focus()

func _show_home() -> void:
	auth_panel.hide()
	home_panel.show()
	status_label.text = ""

func _play_as_guest() -> void:
	var state := get_node_or_null("/root/GameState") as KLGameState
	if state:
		state.uid = ""
		state.email = ""
		state.id_token = ""
		state.refresh_token = ""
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
	status_label.text = "GAGAL LOGIN / REGISTRASI\n" + message
	status_label.custom_minimum_size.y = 140
	status_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
