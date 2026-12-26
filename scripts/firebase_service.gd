extends Node
class_name KLFirebaseService

signal auth_success(user_id: String, user_email: String)
signal auth_error(message: String)
signal cloud_success(message: String)
signal cloud_error(message: String)
signal cloud_loaded(data: Dictionary)
signal reset_sent

const AUTH_MESSAGES := {
	"EMAIL_EXISTS": "Email sudah terdaftar. Tekan Masuk.",
	"EMAIL_NOT_FOUND": "Email atau password salah.",
	"INVALID_PASSWORD": "Email atau password salah.",
	"INVALID_LOGIN_CREDENTIALS": "Email atau password salah.",
	"INVALID_EMAIL": "Format email tidak valid.",
	"USER_DISABLED": "Akun ini dinonaktifkan.",
	"OPERATION_NOT_ALLOWED": "Login email belum diaktifkan di Firebase.",
	"TOO_MANY_ATTEMPTS_TRY_LATER": "Terlalu banyak percobaan. Coba lagi nanti."
}

var id_token := ""
var refresh_token := ""
var user_id := ""
var state: KLGameState
var _busy := false

func restore(s: KLGameState) -> void:
	state = s
	id_token = s.id_token
	refresh_token = s.refresh_token
	user_id = s.uid

func register(email: String, password: String) -> void:
	_authenticate("accounts:signUp", email, password)

func login(email: String, password: String) -> void:
	_authenticate("accounts:signInWithPassword", email, password)

func _authenticate(endpoint: String, email: String, password: String) -> void:
	if email.strip_edges().is_empty() or password.length() < 6:
		auth_error.emit("Isi email dan password minimal 6 karakter.")
		return
	var url := "%s/%s?key=%s" % [KLFirebaseConfig.AUTH_BASE, endpoint, KLFirebaseConfig.API_KEY]
	var reply := await _send(url, HTTPClient.METHOD_POST, {"email": email.strip_edges(), "password": password, "returnSecureToken": true})
	if reply.code != 200:
		auth_error.emit(_explain(reply))
		return
	id_token = str(reply.data.get("idToken", ""))
	refresh_token = str(reply.data.get("refreshToken", ""))
	user_id = str(reply.data.get("localId", ""))
	auth_success.emit(user_id, str(reply.data.get("email", email)))

func send_reset(email: String) -> void:
	if email.strip_edges().is_empty():
		auth_error.emit("Isi alamat email dulu, lalu tekan Lupa password.")
		return
	var url := "%s/accounts:sendOobCode?key=%s" % [KLFirebaseConfig.AUTH_BASE, KLFirebaseConfig.API_KEY]
	var reply := await _send(url, HTTPClient.METHOD_POST, {"requestType": "PASSWORD_RESET", "email": email.strip_edges()})
	if reply.code == 200 or _explain(reply) == AUTH_MESSAGES["EMAIL_NOT_FOUND"]:
		# Jangan membocorkan apakah sebuah email terdaftar.
		reset_sent.emit()
	else:
		auth_error.emit(_explain(reply))

# Hanya menghapus save Kampung Life. Akun login dipakai bersama FTTR City,
# jadi akunnya sengaja tidak ikut dihapus.
func delete_cloud_save() -> void:
	if user_id.is_empty() or _busy:
		return
	_busy = true
	var reply := await _document(HTTPClient.METHOD_DELETE)
	_busy = false
	if reply.code == 200 or reply.code == 404:
		cloud_success.emit("Data cloud Kampung Life dihapus.")
	else:
		cloud_error.emit("Gagal menghapus data cloud. " + _explain(reply))

func save_player(data: Dictionary, quiet := false) -> void:
	if user_id.is_empty() or _busy:
		return
	_busy = true
	var stamp := Time.get_datetime_string_from_system(true) + "Z"
	var reply := await _document(HTTPClient.METHOD_PATCH, {"fields": {
		"uid": {"stringValue": user_id},
		"updatedAt": {"timestampValue": stamp},
		"saveData": {"stringValue": JSON.stringify(data)}}})
	_busy = false
	if reply.code != 200:
		cloud_error.emit("Gagal menyimpan ke cloud. " + _explain(reply))
	elif not quiet:
		cloud_success.emit("Tersimpan di cloud.")

func load_player() -> void:
	var reply := await _document(HTTPClient.METHOD_GET)
	if reply.code == 404:
		cloud_loaded.emit({})
		return
	if reply.code != 200:
		cloud_error.emit(_explain(reply))
		return
	var raw := str(reply.data.get("fields", {}).get("saveData", {}).get("stringValue", "{}"))
	var parsed: Variant = JSON.parse_string(raw)
	cloud_loaded.emit(parsed if parsed is Dictionary else {})

# Token Firebase kedaluwarsa tiap jam: perbarui sekali lalu ulangi.
func _document(method: int, body: Dictionary = {}) -> Dictionary:
	var url := "%s/kampungLifeSaves/%s" % [KLFirebaseConfig.FIRESTORE_BASE, user_id]
	var reply := await _send(url, method, body, id_token)
	if reply.code == 401 and await _refresh():
		reply = await _send(url, method, body, id_token)
	return reply

func _refresh() -> bool:
	if refresh_token.is_empty():
		return false
	var url := "%s/token?key=%s" % [KLFirebaseConfig.TOKEN_BASE, KLFirebaseConfig.API_KEY]
	var reply := await _send(url, HTTPClient.METHOD_POST, {"grant_type": "refresh_token", "refresh_token": refresh_token})
	if reply.code != 200:
		return false
	id_token = str(reply.data.get("id_token", ""))
	refresh_token = str(reply.data.get("refresh_token", refresh_token))
	if state != null:
		state.id_token = id_token
		state.refresh_token = refresh_token
	return not id_token.is_empty()

func _send(url: String, method: int, body: Dictionary = {}, token := "") -> Dictionary:
	var request := HTTPRequest.new()
	request.timeout = 20
	add_child(request)
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	var error := request.request(url, headers, method, "" if body.is_empty() else JSON.stringify(body))
	if error != OK:
		request.queue_free()
		return {"code": 0, "data": {}}
	var result: Array = await request.request_completed
	request.queue_free()
	if result[0] != HTTPRequest.RESULT_SUCCESS:
		return {"code": 0, "data": {}}
	var parsed: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())
	return {"code": result[1], "data": parsed if parsed is Dictionary else {}}

func _explain(reply: Dictionary) -> String:
	if reply.code == 0:
		return "Tidak ada koneksi ke server."
	if reply.code == 403:
		return "Akses cloud ditolak (aturan Firestore belum dipasang)."
	var error: Variant = reply.data.get("error", {})
	var message := str(error.get("message", "")) if error is Dictionary else str(error)
	var key := message.get_slice(" ", 0)
	return AUTH_MESSAGES.get(key, "Server menjawab %d. %s" % [reply.code, message])
