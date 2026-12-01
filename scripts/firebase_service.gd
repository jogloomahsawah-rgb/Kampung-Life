extends Node
class_name KLFirebaseService

signal auth_success(user_id: String, user_email: String)
signal auth_error(message: String)
signal cloud_success(message: String)
signal cloud_error(message: String)
signal cloud_loaded(data: Dictionary)

var id_token := ""
var refresh_token := ""
var user_id := ""
var user_email := ""
var _request: HTTPRequest
var _mode := ""
var _auth_endpoint := ""

func _ready() -> void:
	_request = HTTPRequest.new()
	_request.timeout = 25
	add_child(_request)
	_request.request_completed.connect(_on_request_completed)

func register(email: String, password: String) -> void:
	_auth_request("accounts:signUp", email, password)

func login(email: String, password: String) -> void:
	_auth_request("accounts:signInWithPassword", email, password)

func _auth_request(endpoint: String, email: String, password: String) -> void:
	_auth_endpoint = endpoint
	if email.strip_edges().is_empty() or password.length() < 6:
		auth_error.emit("Masukkan email dan password minimal 6 karakter.")
		return
	_mode = "auth"
	var body := {"email": email.strip_edges(), "password": password, "returnSecureToken": true}
	var url := "%s/%s?key=%s" % [KLFirebaseConfig.AUTH_BASE, endpoint, KLFirebaseConfig.API_KEY]
	var err := _request.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		auth_error.emit("Tidak dapat memulai koneksi Firebase (%s)." % err)

func _on_request_completed(result: int, response_code: int, response_headers: PackedStringArray, body: PackedByteArray) -> void:
	var response_text := body.get_string_from_utf8()
	var parsed = JSON.parse_string(response_text)

	if result != HTTPRequest.RESULT_SUCCESS:
		var network_message := "Koneksi Firebase gagal. Kode jaringan: %d." % result
		if _mode == "auth": auth_error.emit(network_message)
		else: cloud_error.emit(network_message)
		return

	if response_code < 200 or response_code >= 300:
		var message := ""
		if parsed is Dictionary:
			var error_data = parsed.get("error", {})
			if error_data is Dictionary:
				message = str(error_data.get("message", ""))
			elif error_data is String:
				message = error_data

		if message.is_empty():
			message = "Firebase tidak memberikan pesan error."
		if not response_text.strip_edges().is_empty():
			message += " | Respons: " + response_text.left(320)
		else:
			message += " | Body kosong (%d byte)." % body.size()

		if _mode == "auth":
			message = "Auth %s — HTTP %d: %s" % [_auth_endpoint, response_code, message]
			auth_error.emit(message)
		else:
			cloud_error.emit("HTTP %d: %s" % [response_code, message])
		return

	if _mode == "auth":
		if parsed is Dictionary:
			id_token = str(parsed.get("idToken", ""))
			refresh_token = str(parsed.get("refreshToken", ""))
			user_id = str(parsed.get("localId", ""))
			user_email = str(parsed.get("email", ""))
			if id_token.is_empty() or user_id.is_empty():
				auth_error.emit("Firebase merespons sukses tetapi token akun tidak ditemukan.")
				return
			auth_success.emit(user_id, user_email)
		else:
			auth_error.emit("Respons login Firebase bukan JSON yang valid.")
	elif _mode == "cloud_load":
		var fields: Dictionary = parsed.get("fields", {}) if parsed is Dictionary else {}
		var raw := str(fields.get("saveData", {}).get("stringValue", "{}"))
		var save_data = JSON.parse_string(raw)
		cloud_loaded.emit(save_data if save_data is Dictionary else {})
		cloud_success.emit("Cloud save berhasil dimuat.")
	elif _mode == "cloud_save":
		cloud_success.emit("Progress tersimpan ke cloud.")

func save_player(data: Dictionary) -> void:
	if id_token.is_empty() or user_id.is_empty():
		cloud_error.emit("Login terlebih dahulu untuk menyimpan ke cloud.")
		return
	_mode = "cloud_save"
	var url := "%s/kampungLifeSaves/%s?key=%s" % [KLFirebaseConfig.FIRESTORE_BASE, user_id, KLFirebaseConfig.API_KEY]
	var fields := {"uid": {"stringValue": user_id}, "updatedAt": {"timestampValue": Time.get_datetime_string_from_system(true)}, "saveData": {"stringValue": JSON.stringify(data)}}
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + id_token])
	var err := _request.request(url, headers, HTTPClient.METHOD_PATCH, JSON.stringify({"fields": fields}))
	if err != OK: cloud_error.emit("Cloud save tidak dapat dimulai.")

func load_player() -> void:
	if id_token.is_empty() or user_id.is_empty():
		cloud_error.emit("Login terlebih dahulu untuk memuat cloud save.")
		return
	_mode = "cloud_load"
	var url := "%s/kampungLifeSaves/%s?key=%s" % [KLFirebaseConfig.FIRESTORE_BASE, user_id, KLFirebaseConfig.API_KEY]
	var headers := PackedStringArray(["Authorization: Bearer " + id_token])
	var err := _request.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK: cloud_error.emit("Permintaan cloud load gagal dimulai.")

func get_loaded_save(body: PackedByteArray) -> Dictionary:
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary: return {}
	var fields: Dictionary = parsed.get("fields", {})
	var raw := str(fields.get("saveData", {}).get("stringValue", "{}"))
	var data = JSON.parse_string(raw)
	return data if data is Dictionary else {}
