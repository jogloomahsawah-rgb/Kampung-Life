extends Node
class_name KLFirebaseAuth

signal auth_success(uid: String, id_token: String)
signal auth_error(message: String)

var uid := ""
var id_token := ""
var refresh_token := ""
var _request: HTTPRequest

func _ready() -> void:
    _request = HTTPRequest.new()
    add_child(_request)
    _request.request_completed.connect(_on_request_completed)

func register_email(email: String, password: String) -> void:
    _authenticate("accounts:signUp", email, password)

func login_email(email: String, password: String) -> void:
    _authenticate("accounts:signInWithPassword", email, password)

func _authenticate(method: String, email: String, password: String) -> void:
    if FirebaseConfig.API_KEY.begins_with("PASTE_"):
        auth_error.emit("Isi FirebaseConfig terlebih dahulu.")
        return
    var url := "https://identitytoolkit.googleapis.com/v1/%s?key=%s" % [method, FirebaseConfig.API_KEY]
    var body := JSON.stringify({"email": email, "password": password, "returnSecureToken": true})
    var headers := PackedStringArray(["Content-Type: application/json"])
    var err := _request.request(url, headers, HTTPClient.METHOD_POST, body)
    if err != OK:
        auth_error.emit("Tidak dapat memulai koneksi Firebase.")

func _on_request_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    var parsed = JSON.parse_string(body.get_string_from_utf8())
    if response_code >= 200 and response_code < 300 and typeof(parsed) == TYPE_DICTIONARY:
        uid = str(parsed.get("localId", ""))
        id_token = str(parsed.get("idToken", ""))
        refresh_token = str(parsed.get("refreshToken", ""))
        auth_success.emit(uid, id_token)
    else:
        var message := "Autentikasi gagal."
        if typeof(parsed) == TYPE_DICTIONARY:
            message = str(parsed.get("error", {}).get("message", message))
        auth_error.emit(message)
