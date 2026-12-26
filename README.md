# KAMPUNG LIFE
**Bangun hidupmu, mulai dari desa.**

Simulasi kehidupan desa 3D isometrik. Godot 4.7.2 / GDScript, renderer Compatibility, untuk web dan HP.

## Isi permainan
- 13 lokasi di Desa Sukamaju dengan jalan, sungai, dan jembatan yang benar-benar membatasi gerak.
- 18 misi utama berurutan dengan panah pemandu, ditambah 3 tugas harian.
- 5 pekerjaan: empat dengan minigame ketepatan, satu mengantar paket keliling desa.
- Bertani, beternak, memancing, menggiling padi, menabung, membangun, punya warung, rumah, dan kendaraan.
- Siang-malam, hujan, kebutuhan (energi, lapar, haus, sehat), dan biaya puskesmas kalau pingsan.
- Simpan otomatis di perangkat; akun dan simpan cloud opsional.

## Kontrol
| | HP | Komputer |
|---|---|---|
| Jalan | sentuh & geser di sisi kiri layar | WASD / panah |
| Aksi | tombol kuning kanan bawah | E / Spasi |
| Tas, Peta, Misi, Menu | tombol kanan atas | I, M, Q, Esc |
| Zoom | – | roda mouse |

## Menjalankan dan menguji
Buka project di Godot 4.7.2 lalu tekan F5.

```bash
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd
```

CI menjalankan tes yang sama dan menolak build bila ada error GDScript. Push ke `main` otomatis memasang versi baru ke GitHub Pages (lihat `docs/WEB_BUILD.md`).

## Struktur
- `scripts/app.gd` – awal aplikasi dan menu; `scripts/main.gd` – gerak, aksi, penghubung sistem.
- `scripts/game_state.gd` – seluruh data pemain dan save.
- `scripts/*_system.gd` – aturan per fitur. Mengembalikan pesan; awalan `!` berarti gagal.
- `scripts/items.gd` – semua barang dan harga.
- `scripts/village_map.gd` – tata letak desa dan tabrakan; `village_builder.gd` – bentuk bangunannya.
- `scripts/menu_panel.gd` – semua halaman menu.

## Firebase
Login memakai project `city-fucktherules`. Agar cloud save berfungsi: aktifkan Authentication Email/Password dan gabungkan `docs/firestore-rules-merge.txt` ke aturan yang ada (jangan ganti seluruh aturan FTTR City).

## Lisensi font
Baloo 2 dan Noto Color Emoji (subset), SIL Open Font License 1.1, teksnya di `assets/fonts/`.
