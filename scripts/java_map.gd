extends Control
class_name KLJavaMap

# Peta Pulau Jawa yang digambar langsung: ketuk kota untuk memilihnya.
signal picked(id: String)

const WEST := 104.95
const EAST := 115.0
const NORTH := -5.55
const SOUTH := -9.05
const SEA := Color("#17384a")
const LAND := Color("#4c8a52")
const LAND_EDGE := Color("#9fce8c")
# Garis pantai disederhanakan (bujur, lintang), searah jarum jam dari Ujung Kulon.
const JAVA: PackedFloat32Array = [105.2, -6.77, 105.42, -6.68, 105.62, -6.72, 105.68, -6.52, 105.82, -6.38, 105.88, -6.08, 106.0, -5.9, 106.15, -5.96, 106.3, -5.94, 106.5, -6.03, 106.7, -6.03, 106.85, -6.11,
	107.0, -5.94, 107.3, -5.95, 107.55, -6.14, 107.85, -6.22, 108.15, -6.27, 108.34, -6.25, 108.53, -6.45, 108.58, -6.74, 108.85, -6.83, 109.14, -6.86, 109.5, -6.82, 109.75, -6.88, 110.05, -6.92, 110.25, -6.86,
	110.42, -6.95, 110.55, -6.84, 110.65, -6.58, 110.77, -6.43, 110.95, -6.41, 111.08, -6.66, 111.35, -6.7, 111.5, -6.63, 111.8, -6.77, 112.05, -6.88, 112.35, -6.87, 112.58, -6.9, 112.64, -7.14, 112.78, -7.23,
	112.86, -7.4, 112.88, -7.57, 113.0, -7.66, 113.25, -7.74, 113.55, -7.71, 114.0, -7.68, 114.3, -7.74, 114.46, -7.83, 114.43, -8.1, 114.38, -8.28, 114.36, -8.5, 114.56, -8.75, 114.33, -8.77, 114.2, -8.62,
	113.95, -8.55, 113.7, -8.48, 113.42, -8.37, 113.1, -8.3, 112.7, -8.41, 112.35, -8.34, 111.95, -8.28, 111.65, -8.35, 111.3, -8.27, 110.9, -8.21, 110.6, -8.12, 110.3, -8.02, 109.95, -7.89, 109.5, -7.76,
	109.05, -7.72, 108.78, -7.69, 108.4, -7.79, 107.95, -7.73, 107.6, -7.52, 107.15, -7.44, 106.8, -7.41, 106.42, -7.37, 106.53, -7.02, 106.25, -6.96, 105.85, -6.85, 105.5, -6.83, 105.25, -6.87]
const MADURA: PackedFloat32Array = [112.68, -7.06, 112.85, -6.9, 113.3, -6.9, 113.8, -6.88, 114.12, -6.98, 113.9, -7.1, 113.55, -7.22, 113.1, -7.2, 112.75, -7.17]
const BALI: PackedFloat32Array = [114.45, -8.16, 114.75, -8.18, 115.0, -8.1, 115.0, -8.53, 114.85, -8.42, 114.6, -8.37]
const SUMATRA: PackedFloat32Array = [104.95, -5.55, 105.8, -5.55, 105.72, -5.88, 105.5, -5.78, 105.28, -5.63, 105.15, -5.75, 104.95, -5.72]
const PEAKS: PackedFloat32Array = [106.73, -6.72, 107.0, -6.79, 107.73, -7.2, 108.4, -6.89, 109.21, -7.24, 109.99, -7.3, 110.44, -7.5, 111.19, -7.63, 112.58, -7.72, 112.92, -8.1, 113.57, -7.97, 114.24, -8.06]
# Letak nama terhadap titik kota, supaya tidak bertumpuk: 0 atas, 1 bawah, 2 kanan.
const SIDES := {"serang": 1, "jakarta": 0, "bandung": 1, "cirebon": 0, "sukaraja": 1, "semarang": 0, "yogyakarta": 1, "solo": 2, "surabaya": 0, "malang": 1, "banyuwangi": 1}

var selected := KLKota.AWAL
var here := "" # kota yang sedang ditinggali, kosong saat permainan baru
var owned: Array = [] # kota lain tempat pemain punya sesuatu
var _pressed := Vector2.INF

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	resized.connect(_fit)

func _fit() -> void:
	custom_minimum_size.y = roundf(size.x * (NORTH - SOUTH) / (EAST - WEST) * 1.01)
	queue_redraw()

func select(id: String) -> void:
	selected = id
	queue_redraw()

func point(lon: float, lat: float) -> Vector2:
	return Vector2((lon - WEST) / (EAST - WEST), (NORTH - lat) / (NORTH - SOUTH)) * size

func city_point(id: String) -> Vector2:
	return point(KLKota.DATA[id].lon, KLKota.DATA[id].lat)

## Kota terdekat dari ketukan; jari tidak perlu tepat di titiknya.
func city_at(at: Vector2) -> String:
	var best := ""
	var near := 48.0
	for id in KLKota.DATA:
		var d := at.distance_to(city_point(id))
		if d < near:
			near = d
			best = id
	return best

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = event.global_position
			return
		if event.global_position.distance_to(_pressed) > 14.0: # sedang menggulir halaman
			return
		var id := city_at(event.position)
		if not id.is_empty():
			select(id)
			KLSfx.play("tap")
			picked.emit(id)

func _shape(values: PackedFloat32Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0, values.size(), 2):
		result.append(point(values[i], values[i + 1]))
	return result

func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	draw_style_box(KLUi.style(SEA, 7, 0), Rect2(Vector2.ZERO, size))
	for values in [SUMATRA, BALI, MADURA]:
		draw_colored_polygon(_shape(values), LAND.darkened(0.35))
	var java := _shape(JAVA)
	draw_colored_polygon(java, LAND)
	java.append(java[0])
	draw_polyline(java, LAND_EDGE, 1.6, true)
	var u := size.x / 520.0
	for i in range(0, PEAKS.size(), 2):
		var p := point(PEAKS[i], PEAKS[i + 1])
		draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 4) * u, p + Vector2(0, -6) * u, p + Vector2(6, 4) * u]), LAND.darkened(0.28))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-2, -2.7) * u, p + Vector2(0, -6) * u, p + Vector2(2, -2.7) * u]), Color(1, 1, 1, 0.55))
	if not here.is_empty() and here != selected:
		draw_dashed_line(city_point(here), city_point(selected), KLUi.GOLD, 2.5, 7.0)
	for id in KLKota.DATA:
		if id != selected:
			_city(id)
	_city(selected)

func _city(id: String) -> void:
	var p := city_point(id)
	var chosen := id == selected
	var r := 7.5 if chosen else 5.0
	draw_circle(p, r + 2.0, Color("#10161c"))
	draw_circle(p, r, KLUi.GOLD if chosen else (KLUi.GREEN if id == here else Color.WHITE))
	if id in owned:
		draw_circle(p, 2.2, KLUi.RED)
	var font := KLUi.bold()
	var px := clampi(int(size.x / 42.0), 11, 16) + (2 if chosen else 0)
	var text := KLKota.title(id)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := p + Vector2(-wide * 0.5, -r - 5.0)
	match int(SIDES[id]):
		1: at = p + Vector2(-wide * 0.5, r + px + 1.0)
		2: at = p + Vector2(r + 4.0, px * 0.36)
	at.x = clampf(at.x, 3.0, size.x - wide - 3.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Color(0.04, 0.08, 0.1, 0.85))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, KLUi.GOLD if chosen else Color.WHITE)

## Angka kota dalam kata-kata, dipakai saat memilih kota awal dan saat merantau.
static func facts(id: String) -> String:
	var data := KLKota.data(id)
	return "Upah %s • Harga %s • Hujan %s\nMakanan khas: %s" % [_level(float(data.upah)), _level(float(data.harga)),
		"jarang" if float(data.hujan) < 0.2 else ("sering" if float(data.hujan) > 0.35 else "biasa"), data.sajian]

static func _level(value: float) -> String:
	var percent := roundi((value - 1.0) * 100.0)
	return "standar" if percent == 0 else "%s%d%%" % ["+" if percent > 0 else "−", absi(percent)]
