extends Node
class_name KLSfx

# Suara dibuat lewat kode: satu nada petik dipakai ulang dengan pitch berbeda.
const RATE := 22050
const SEQUENCES := {
	"tap": [[0.0, 1.5, -14.0]],
	"coin": [[0.0, 2.0, -7.0], [0.08, 3.0, -7.0]],
	"error": [[0.0, 0.7, -8.0], [0.12, 0.55, -8.0]],
	"win": [[0.0, 1.0, -5.0], [0.12, 1.25, -5.0], [0.24, 1.5, -5.0], [0.38, 2.0, -4.0]],
	"hit": [[0.0, 2.5, -8.0]]
}
# Tangga nada slendro untuk musik latar bernuansa gamelan.
const SLENDRO := [0.5, 0.574, 0.66, 0.758, 0.871, 1.0, 1.149, 1.32]

static var instance: KLSfx

var sound_on := true
var music_on := true
var _pluck: AudioStreamWAV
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
