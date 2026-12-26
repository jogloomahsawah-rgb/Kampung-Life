extends RefCounted
class_name KLItems

# Katalog tunggal semua barang. buy = harga beli, sell = harga jual di pasar (0 = tidak dijual).
# Harga jual barang toko selalu di bawah harga beli supaya tidak bisa diputar jadi uang gratis.
const DATA := {
	"Nasi Goreng": {"icon": "🍛", "buy": 15000, "sell": 0, "type": "food", "restore": 40},
	"Ikan Bakar": {"icon": "🐟", "buy": 0, "sell": 0, "type": "food", "restore": 60},
	"Sayur Sop": {"icon": "🍲", "buy": 0, "sell": 0, "type": "food", "restore": 35},
	"Roti": {"icon": "🍞", "buy": 8000, "sell": 0, "type": "food", "restore": 20},
	"Air Mineral": {"icon": "💧", "buy": 4000, "sell": 0, "type": "drink", "restore": 40},
	"Beras": {"icon": "🍚", "buy": 14000, "sell": 11000, "type": "goods"},
	"Sayur": {"icon": "🥬", "buy": 7000, "sell": 5000, "type": "food", "restore": 10},
	"Padi": {"icon": "🌾", "buy": 0, "sell": 4500, "type": "goods"},
	"Telur": {"icon": "🥚", "buy": 0, "sell": 3500, "type": "goods"},
	"Susu": {"icon": "🥛", "buy": 0, "sell": 12000, "type": "drink", "restore": 30},
	"Ikan": {"icon": "🐟", "buy": 0, "sell": 14000, "type": "goods"},
	"Benih Padi": {"icon": "🌱", "buy": 3500, "sell": 0, "type": "farm"},
	"Pupuk": {"icon": "🧪", "buy": 8000, "sell": 0, "type": "farm"},
	"Pakan Ayam": {"icon": "🧺", "buy": 3000, "sell": 0, "type": "farm"},
	"Pakan Sapi": {"icon": "🧺", "buy": 12000, "sell": 0, "type": "farm"},
	"Umpan": {"icon": "🪱", "buy": 2000, "sell": 0, "type": "farm"},
	"Kayu": {"icon": "🪵", "buy": 12000, "sell": 0, "type": "material"},
	"Batu": {"icon": "🪨", "buy": 8000, "sell": 0, "type": "material"},
	"Semen": {"icon": "🧱", "buy": 15000, "sell": 0, "type": "material"}
}

static func icon(item: String) -> String:
	return str(DATA.get(item, {}).get("icon", "📦"))
