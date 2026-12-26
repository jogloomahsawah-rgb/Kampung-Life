extends Control
class_name KLChoiceGame

# Minigame memilih: mengingat pesanan tamu, menjawab soal, atau memilih surat.
# Satu ronde = {who, text, options, answer, hide}; hide berarti teks hilang dan harus diingat.
signal finished(score: float)

const PATIENCE := 11.0
const MEMORIZE := 2.4
const GUESTS := ["Pak Karto", "Bu Tini", "Mbak Dewi", "Joko", "Bu Yati", "Andi", "Pak RT", "Dik Sari"]
const MENU := ["🍛 Nasi Goreng", "🍜 Mi Kuah", "🍗 Ayam Goreng", "🐟 Ikan Bakar", "🍵 Teh Hangat", "🥛 Susu"]
const STORE := ["🍚 Beras", "🥬 Sayur", "🥚 Telur", "🍞 Roti", "💧 Air", "🌱 Benih"]
const LETTERS := {
	"Saya mau menikah bulan depan.": "Pengantar nikah",
	"Anak saya baru lahir kemarin.": "Akta kelahiran",
	"Saya mau pindah ke desa sebelah.": "Surat pindah",
	"Saya mau buka warung kecil.": "Izin usaha",
	"Saya mau melamar kerja di kota.": "Kelakuan baik",
	"Saya mau mengajukan beasiswa anak.": "Kurang mampu"
}

var rounds: Array = []
var _round := 0
var _score := 0.0
var _picked: Array[String] = []
var _clock := 0.0
var _pause := 0.0
var _memorizing := false
var _title: Label
var _who: Label
var _text: Label
var _bar: ProgressBar
var _grid: GridContainer

static func build_rounds(kind: String, difficulty: int) -> Array:
	var result := []
	var guests := GUESTS.duplicate()
	guests.shuffle()
	var needs := LETTERS.keys()
	needs.shuffle()
	for i in 4:
		var entry := {"who": guests[i], "hide": false}
		match kind:
			"waiter", "store":
				var options: Array = (MENU if kind == "waiter" else STORE).duplicate()
				options.shuffle()
				var answer: Array = options.slice(0, 2 + int(i >= 2) + int(difficulty >= 3 and i == 3))
				options.shuffle()
				entry.merge({"text": "Tolong %s, ya!" % ", ".join(answer), "options": options, "answer": answer, "hide": true}, true)
			"teacher":
				var a := randi_range(3, 9 + difficulty * 3)
				var b := randi_range(2, 9)
				var sign: String = ["+", "−", "×"].pick_random()
				if sign == "−":
					a += b
				var right := a + b if sign == "+" else (a - b if sign == "−" else a * b)
				var numbers := [right]
				while numbers.size() < 4:
					var wrong := right + randi_range(-6, 6)
					if wrong >= 0 and not wrong in numbers:
						numbers.append(wrong)
				numbers.shuffle()
				entry.merge({"text": "Bu/Pak Guru, berapa %d %s %d?" % [a, sign, b], "options": numbers.map(func(n): return str(n)), "answer": [str(right)]})
			_:
				var options := LETTERS.values()
				options.shuffle()
				entry.merge({"text": needs[i], "options": options, "answer": [LETTERS[needs[i]]]})
		result.append(entry)
	return result

func start(title: String, new_rounds: Array) -> void:
	rounds = new_rounds
	theme = KLUi.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", KLUi.edge(KLUi.GOLD, KLUi.PAPER, 18))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 460
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_title = KLUi.label(title, 18, KLUi.MUTED)
	box.add_child(_title)
	_who = KLUi.heading("", 21, KLUi.GOLD)
	box.add_child(_who)
	_text = KLUi.label("", 23, KLUi.INK, true)
	_text.custom_minimum_size.y = 72
	box.add_child(_text)
	_bar = KLUi.bar(KLUi.GOLD, Vector2(60, 10))
	box.add_child(_bar)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	box.add_child(_grid)
	_next_round()

func _next_round() -> void:
	var entry: Dictionary = rounds[_round]
	_picked.clear()
	_clock = 0.0
	_memorizing = entry.hide
	_who.text = "%s (%d/%d)" % [entry.who, _round + 1, rounds.size()]
	_say(entry.text, KLUi.INK)
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for option in entry.options:
		var b := KLUi.button(option, func(): pick(option), KLUi.PAPER_DARK, KLUi.INK, Vector2(0, 54))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = _memorizing
		_grid.add_child(b)

func _process(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_round += 1
			if _round >= rounds.size():
				finished.emit(_score / rounds.size())
				queue_free()
				set_process(false)
				return
			_next_round()
		return
	_clock += delta
	if _memorizing:
		_bar.value = 100.0 * (1.0 - _clock / MEMORIZE)
		if _clock >= MEMORIZE:
			_memorizing = false
			_clock = 0.0
			_say("Pesanannya apa tadi? Pilih %d." % rounds[_round].answer.size(), KLUi.MUTED)
			for b in _grid.get_children():
				b.disabled = false
		return
	_bar.value = 100.0 * (1.0 - _clock / PATIENCE)
	if _clock >= PATIENCE:
		_end_round(false, "Kelamaan!")

func ready_to_pick() -> bool:
	return not _memorizing and _pause <= 0.0

func pick(option: String) -> void:
	if not ready_to_pick() or option in _picked:
		return
	var entry: Dictionary = rounds[_round]
	if not option in entry.answer:
		_end_round(false, "Kurang tepat.")
		return
	_picked.append(option)
	for b in _grid.get_children():
		if b.text == option:
			b.disabled = true
	if _picked.size() == entry.answer.size():
		_end_round(true, "Tepat! Terima kasih.")
	else:
		KLSfx.play("hit")

func _end_round(good: bool, message: String) -> void:
	if good:
		_score += 1.0
	else:
		message += " Yang benar: %s" % ", ".join(rounds[_round].answer)
	_say(message, KLUi.GREEN if good else KLUi.RED)
	KLSfx.play("coin" if good else "error")
	_pause = 0.9 if good else 1.9

func _say(text: String, color: Color) -> void:
	_text.text = text
	_text.add_theme_color_override("font_color", color)
