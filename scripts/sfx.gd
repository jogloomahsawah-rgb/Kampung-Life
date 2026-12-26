extends Node
class_name KLSfx

# Suara dibuat lewat kode: satu nada petik dipakai ulang dengan pitch berbeda.
const RATE := 22050
const SEQUENCES := {
	"tap": [[0.0, 1.5, -14.0]],
	"coin": [[0.0, 2.0, -7.0], [0.08, 3.0, -7.0]],
	"error": [[0.0, 0.7, -8.0], [0.12, 0.55, -8.0]],
	"win": [[0.0, 1.0, -5.0], [0.12, 1.25, -5.0], [0.24, 1.5, -5.0], [0.38, 2.0, -4.0]],
	"hit": [[0.0, 2.5, -8.0]],
	"door": [[0.0, 0.3, -6.0], [0.16, 0.22, -4.0]]
}
# Tangga nada slendro untuk musik latar bernuansa gamelan.
const SLENDRO := [0.5, 0.574, 0.66, 0.758, 0.871, 1.0, 1.149, 1.32]

static var instance: KLSfx

var sound_on := true
var music_on := true
var _pluck: AudioStreamWAV
var _noise: AudioStreamWAV
var _foot: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _stride := 0.0
var _calls := 2.0
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music_timer := 0.0
var _step := 0
var _note := 4

func _ready() -> void:
	instance = self
	_pluck = _make_pluck()
	for i in 10:
		var player := AudioStreamPlayer.new()
		player.stream = _pluck
		add_child(player)
		_players.append(player)

	_noise = _make_noise()
	_foot = AudioStreamPlayer.new()
	_foot.stream = _noise
	add_child(_foot)
	_rain = AudioStreamPlayer.new()
	_rain.stream = _make_noise(true)
	_rain.volume_db = -27.0
	add_child(_rain)

func _make_noise(loop := false) -> AudioStreamWAV:
	var length := RATE if loop else int(RATE * 0.09)
	var data := PackedByteArray()
	data.resize(length * 2)
	var last := 0.0
	for i in length:
		last = lerpf(last, randf_range(-1.0, 1.0), 0.5 if loop else 0.22)
		data.encode_s16(i * 2, int(last * 20000.0 * (1.0 if loop else exp(-i / (RATE * 0.02)))))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = length
	return wav

# Langkah kaki atau bunyi kendaraan, selama pemain bergerak (delta > 0).
static func steps(delta: float, vehicle: String, running: bool) -> void:
	if instance == null or not instance.sound_on or delta <= 0.0:
		return
	instance._stride -= delta
	if instance._stride > 0.0:
		return
	var motor := vehicle in ["motorcycle", "car"]
	instance._stride = 0.075 if motor else (0.21 if running else 0.32)
	instance._foot.pitch_scale = {"motorcycle": 0.7, "car": 0.4, "bicycle": 2.2}.get(vehicle, randf_range(0.9, 1.15))
	instance._foot.volume_db = -20.0 if motor or vehicle == "bicycle" else -13.0
	instance._foot.play()

# Suara lingkungan menurut waktu dan tempat: burung siang hari, jangkrik malam, hujan.
static func ambience(delta: float, hour: int, raining: bool, indoors: bool) -> void:
	if instance != null:
		instance._ambience(delta, hour, raining, indoors)

func _ambience(delta: float, hour: int, raining: bool, indoors: bool) -> void:
	var wet := raining and sound_on
	if _rain.playing != wet:
		_rain.playing = wet
	_rain.volume_db = -36.0 if indoors else -27.0
	_calls -= delta
	if _calls > 0.0 or not sound_on or indoors or raining:
		return
	if hour >= 5 and hour < 18:
		_calls = randf_range(2.5, 7.0)
		var pitch := randf_range(4.5, 6.5)
		for i in randi_range(2, 4):
			get_tree().create_timer(i * 0.11 + 0.01).timeout.connect(_tone.bind(pitch + randf_range(-0.5, 0.5), -30.0))
	else:
		_calls = randf_range(0.7, 1.4)
		for i in 3:
			get_tree().create_timer(i * 0.05 + 0.01).timeout.connect(_tone.bind(9.0, -36.0))

func _exit_tree() -> void:
	if instance == self:
		instance = null

func _make_pluck() -> AudioStreamWAV:
	var length := int(RATE * 1.1)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in length:
		var t := float(i) / RATE
		var value := sin(TAU * 440.0 * t) * exp(-t * 4.5) + 0.35 * sin(TAU * 1213.0 * t) * exp(-t * 11.0)
		data.encode_s16(i * 2, int(value * 0.6 * minf(1.0, i / 60.0) * 24000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav

func _tone(pitch: float, volume: float) -> void:
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.pitch_scale = pitch
	player.volume_db = volume
	player.play()

static func play(id: String) -> void:
	if instance == null or not instance.sound_on:
		return
	for note in SEQUENCES.get(id, []):
		if note[0] <= 0.0:
			instance._tone(note[1], note[2])
		else:
			instance.get_tree().create_timer(note[0]).timeout.connect(instance._tone.bind(note[1], note[2]))

func _process(delta: float) -> void:
	if not music_on:
		return
	_music_timer -= delta
	if _music_timer > 0.0:
		return
	_music_timer += 0.42
	_step = (_step + 1) % 32
	if _step % 8 == 0:
		_tone(0.25, -17.0)
	if _step < 24 and randf() < 0.62:
		_note = clampi(_note + randi_range(-2, 2), 0, SLENDRO.size() - 1)
		_tone(SLENDRO[_note], -23.0)
