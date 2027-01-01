extends RefCounted
class_name KLSettings

const PATH := "user://settings.cfg"
const MAP_URL := "https://www.openstreetmap.org/copyright"
const PRIVACY_URL := "https://jogloomahsawah-rgb.github.io/Kampung-Life/privasi.html"
const QUALITY := ["Hemat", "Sedang", "Tinggi"]

static var sound := true
static var music := true
static var quality := 1
# Selama pemain belum memilih sendiri, grafis boleh turun otomatis.
static var auto_quality := true

static func load_all() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		sound = bool(file.get_value("audio", "sound", true))
		music = bool(file.get_value("audio", "music", true))
		quality = clampi(int(file.get_value("video", "quality", 1)), 0, 2)
		auto_quality = bool(file.get_value("video", "auto", true))

static func save_all() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "sound", sound)
	file.set_value("audio", "music", music)
	file.set_value("video", "quality", quality)
	file.set_value("video", "auto", auto_quality)
	file.save(PATH)

static func apply(viewport: Viewport) -> void:
	viewport.scaling_3d_scale = [0.6, 0.85, 1.0][quality]
	viewport.msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][quality], true)
	if KLSfx.instance != null:
		KLSfx.instance.sound_on = sound
		KLSfx.instance.music_on = music
