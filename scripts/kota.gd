extends RefCounted
class_name KLKota

# Daftar kota di Pulau Jawa yang bisa ditinggali. Tata letak tiap kota ada di data/kota/<id>.json (lihat KLMap.use).
# lon/lat = letak di peta, upah/harga = pengali gaji dan harga barang, hujan = peluang hujan tiap hari,
# alam = pemandangan di kaki langit, sajian = makanan khas di Warung Makan (lihat KLItems).
const AWAL := "sukaraja"
const DATA := {
	"serang": {"nama": "Serang", "prov": "Banten", "lon": 106.15, "lat": -6.12, "desa": "Sukamanah", "kali": "Cibanten", "utama": "Jalan Ahmad Yani",
		"upah": 0.95, "harga": 0.9, "hujan": 0.25, "alam": "laut", "warna": "#4f9fb8", "sajian": "Sate Bandeng", "ciri": "Kota pesisir yang tenang, dekat ke Jakarta."},
	"jakarta": {"nama": "Jakarta", "prov": "DKI Jakarta", "lon": 106.83, "lat": -6.2, "desa": "Kampung Rawa", "kali": "Ciliwung", "utama": "Jalan Jenderal Sudirman",
		"upah": 1.5, "harga": 1.45, "hujan": 0.25, "alam": "gedung", "warna": "#d9553f", "sajian": "Soto Betawi", "ciri": "Gaji paling besar, biaya hidup juga paling mahal."},
	"bandung": {"nama": "Bandung", "prov": "Jawa Barat", "lon": 107.61, "lat": -6.91, "desa": "Cikembang", "kali": "Cikapundung", "utama": "Jalan Asia Afrika",
		"upah": 1.2, "harga": 1.15, "hujan": 0.45, "alam": "gunung", "warna": "#4f9a5f", "sajian": "Batagor", "ciri": "Sejuk, dikelilingi gunung, dan sering hujan."},
	"cirebon": {"nama": "Cirebon", "prov": "Jawa Barat", "lon": 108.55, "lat": -6.73, "desa": "Kalisapu", "kali": "Kriyan", "utama": "Jalan Siliwangi",
		"upah": 0.95, "harga": 0.9, "hujan": 0.2, "alam": "laut", "warna": "#3f8fa8", "sajian": "Nasi Jamblang", "ciri": "Kota udang di pantai utara, biaya hidup ringan."},
	"sukaraja": {"nama": "Sukaraja", "prov": "Jawa Tengah", "lon": 109.25, "lat": -7.42, "desa": "Sukamaju", "kali": "Sukamaju", "utama": "Jalan Merdeka",
		"upah": 1.0, "harga": 1.0, "hujan": 0.25, "alam": "", "warna": "#e0a030", "sajian": "Tempe Mendoan", "ciri": "Kampung halaman yang seimbang. Cocok untuk mulai."},
	"semarang": {"nama": "Semarang", "prov": "Jawa Tengah", "lon": 110.42, "lat": -6.99, "desa": "Karangsari", "kali": "Garang", "utama": "Jalan Pemuda",
		"upah": 1.15, "harga": 1.1, "hujan": 0.25, "alam": "laut", "warna": "#c8703c", "sajian": "Lumpia Semarang", "ciri": "Kota pelabuhan yang ramai pekerjaan."},
	"yogyakarta": {"nama": "Yogyakarta", "prov": "DI Yogyakarta", "lon": 110.37, "lat": -7.8, "desa": "Wonosari Kidul", "kali": "Code", "utama": "Jalan Malioboro",
		"upah": 0.85, "harga": 0.8, "hujan": 0.25, "alam": "gunung", "warna": "#8a5a34", "sajian": "Gudeg", "ciri": "Upah kecil tetapi semuanya murah. Gunung di utara."},
	"solo": {"nama": "Solo", "prov": "Jawa Tengah", "lon": 110.82, "lat": -7.57, "desa": "Banyuagung", "kali": "Pepe", "utama": "Jalan Slamet Riyadi",
		"upah": 0.9, "harga": 0.85, "hujan": 0.25, "alam": "gunung", "warna": "#7a4a8a", "sajian": "Nasi Liwet", "ciri": "Kota batik yang santai dan murah."},
	"surabaya": {"nama": "Surabaya", "prov": "Jawa Timur", "lon": 112.75, "lat": -7.26, "desa": "Tambakrejo", "kali": "Kalimas", "utama": "Jalan Tunjungan",
		"upah": 1.4, "harga": 1.3, "hujan": 0.15, "alam": "gedung", "warna": "#c8302a", "sajian": "Rawon", "ciri": "Kota besar di timur. Panas, sibuk, gajinya tinggi."},
	"malang": {"nama": "Malang", "prov": "Jawa Timur", "lon": 112.63, "lat": -7.98, "desa": "Sumberejo", "kali": "Brantas", "utama": "Jalan Ijen",
		"upah": 1.05, "harga": 1.0, "hujan": 0.4, "alam": "gunung", "warna": "#3f7f6a", "sajian": "Bakso Malang", "ciri": "Sejuk dan hijau, tanahnya enak untuk bertani."},
	"banyuwangi": {"nama": "Banyuwangi", "prov": "Jawa Timur", "lon": 114.37, "lat": -8.21, "desa": "Kemirejo", "kali": "Kalilo", "utama": "Jalan Diponegoro Raya",
		"upah": 0.9, "harga": 0.85, "hujan": 0.3, "alam": "gunung", "warna": "#2f8f7b", "sajian": "Sego Tempong", "ciri": "Ujung timur Jawa, desanya luas dan asri."}
}
const STREETS := ["", "", "Jalan Masjid", "Gang Melati", "Gang Kenanga", "Jalan Sawah", "Jalan Embung", "Jalan Kali", "Jalan Gilingan", "Gang Mawar", "Jembatan Kali",
	"Jalan Pahlawan", "Jalan Diponegoro", "Jalan Cempaka", "Jalan Kartini", "Jalan Veteran", "Jalan Mal", "Gang Pasar", "Jalan Gatot Subroto", "Jalan Imam Bonjol"]
# Warga: [sapaan, perempuan]. Di kota lain orangnya berbeda, jadi namanya pun berbeda.
const PEOPLE := {"Andi": ["", false], "Bu Tini": ["Bu ", true], "Pak Karto": ["Pak ", false], "Mbak Dewi": ["Mbak ", true], "Joko": ["", false], "Bu Yati": ["Bu ", true],
	"Mas Bayu": ["Mas ", false], "Dik Sari": ["Dik ", true], "Bu Sari": ["Bu ", true], "Pak Joko": ["Pak ", false], "Pak Darto": ["Pak ", false],
	"Mbak Rina": ["Mbak ", true], "Pak Slamet": ["Pak ", false], "Pak Budi": ["Pak ", false], "Ustadz Hasan": ["Ustadz ", false], "Bu Guru Ani": ["Bu Guru ", true], "Kak Vina": ["Kak ", true]}
const TITLES := {"sunda": {"Mas ": "Kang ", "Mbak ": "Teh "}, "betawi": {"Mas ": "Bang ", "Mbak ": "Mpok "}, "jawa": {}}
const NAMES := {
	"sunda_l": ["Asep", "Ujang", "Dadang", "Cecep", "Entis", "Yayat", "Deden", "Jajang", "Tatang", "Engkus", "Iwan"],
	"sunda_p": ["Neng Lia", "Euis", "Imas", "Cucu", "Nining", "Yuyun", "Teti", "Lilis", "Enok"],
	"betawi_l": ["Rojali", "Mamat", "Somad", "Udin", "Mahmud", "Jali", "Rizal", "Sabeni", "Naim", "Ridwan", "Hamdan"],
	"betawi_p": ["Ipah", "Leha", "Rohaya", "Munah", "Iroh", "Nur", "Fitri", "Mumun", "Saodah"],
	"jawa_l": ["Bagus", "Wahyu", "Sugeng", "Agung", "Heri", "Paijo", "Tejo", "Wawan", "Gatot", "Yanto", "Surip"],
	"jawa_p": ["Sri", "Endang", "Wulan", "Siti", "Ratna", "Ningsih", "Lestari", "Tutik", "Retno"]
}
# Cara merantau: ongkos dasar, ongkos per km, kecepatan km/jam, tenaga yang habis.
const RIDES := {
	"bus": {"nama": "Bus malam", "icon": "🚌", "dasar": 15000, "km": 300, "laju": 45.0, "lelah": 25},
	"kereta": {"nama": "Kereta", "icon": "🚆", "dasar": 30000, "km": 550, "laju": 80.0, "lelah": 10},
	"mobil": {"nama": "Mobil sendiri", "icon": "🚗", "dasar": 0, "km": 420, "laju": 60.0, "lelah": 30}
}

static var _local_city := ""
static var _local_names := {}
static var _local_text := {}

static func data(id := "") -> Dictionary:
	return DATA.get(id if not id.is_empty() else KLMap.city_id, DATA[AWAL])

static func title(id: String) -> String:
	return str(data(id).nama)

static func city_title(id: String) -> String:
	return "KOTA " + title(id).to_upper()

static func village_title(id: String) -> String:
	var desa := str(data(id).desa).to_upper()
	return desa if desa.begins_with("KAMPUNG") else "DESA " + desa

static func river_title(id: String) -> String:
	return "KALI " + str(data(id).kali).to_upper()

static func street_name(id: String, index: int) -> String:
	match index:
		0: return "Jalan Raya " + str(data(id).desa)
		1: return str(data(id).utama)
	return STREETS[index]

# Nama tempat yang dilihat pemain. Kuncinya tetap sama di semua kota supaya misi dan simpanan tidak berubah.
static func place(key: String) -> String:
	if key == "Mal Sukaraja":
		return "Mal " + title(KLMap.city_id)
	return key

# Teks yang dilihat pemain disesuaikan dengan kota yang sedang ditinggali: nama tempat dan nama warga.
# Kunci di dalam data tetap sama, hanya tampilannya yang berbeda.
static func localize(text: String) -> String:
	if KLMap.city_id == AWAL or text.is_empty():
		return text
	if _local_city != KLMap.city_id:
		_local_city = KLMap.city_id
		_local_text.clear()
		_local_names = _names(_local_city)
	if not _local_text.has(text):
		if _local_text.size() > 400:
			_local_text.clear()
		var result := text
		for name in _local_names:
			result = result.replace(name, _local_names[name])
		_local_text[text] = result
	return _local_text[text]

static func _names(id: String) -> Dictionary:
	var result := {"Sukamaju": str(data(id).desa), "Sukaraja": title(id)}
	var people: Array = PEOPLE.keys()
	people.sort_custom(func(a, b): return a.length() > b.length())
	var region := "sunda" if id in ["serang", "bandung", "cirebon"] else ("betawi" if id == "jakarta" else "jawa")
	var shift := DATA.keys().find(id) * 3
	var order: Array = PEOPLE.keys()
	for who in people:
		var kind: Array = PEOPLE[who]
		var pool: Array = NAMES[region + ("_p" if kind[1] else "_l")]
		result[who] = TITLES[region].get(kind[0], kind[0]) + pool[(order.find(who) + shift) % pool.size()]
	return result

static func wage(pay: int) -> int:
	return _round(pay * float(data().upah))

# pull = seberapa kuat harga mengikuti kota.
static func cost(price: int, pull := 1.0) -> int:
	return _round(price * lerpf(1.0, float(data().harga), pull))

static func _round(value: float) -> int:
	var step := 100 if value < 20000 else (500 if value < 200000 else 5000)
	return int(round(value / step)) * step if KLMap.city_id != AWAL else int(round(value))

# Jarak jalan darat, kira-kira 1,25 kali garis lurus.
static func distance(a: String, b: String) -> int:
	var d := Vector2((float(DATA[a].lon) - float(DATA[b].lon)) * cos(deg_to_rad(7.2)), float(DATA[a].lat) - float(DATA[b].lat))
	return maxi(30, int(round(d.length() * 111.0 * 1.25 / 5.0)) * 5)

static func fare(ride: String, km: int) -> int:
	return int(round((int(RIDES[ride].dasar) + km * int(RIDES[ride].km)) / 5000.0)) * 5000

static func hours(ride: String, km: int) -> int:
	return maxi(1, int(ceil(km / float(RIDES[ride].laju))))
