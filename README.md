# KAMPUNG LIFE
**Bangun hidupmu, mulai dari desa.**

Simulasi kehidupan desa 3D isometrik. Godot 4.7.2 / GDScript, renderer Compatibility, untuk web dan HP.

## Isi permainan
- 13 lokasi di Desa Sukamaju dengan jalan, sungai, dan jembatan yang benar-benar membatasi gerak.
- 22 misi utama berurutan dengan panah pemandu, 3 tugas harian, 18 misi sampingan dari warga, 6 misi wirausaha, dan 4 misi khusus untuk tiap pekerjaan.
- 10 pekerjaan tetap yang tinggal dilamar (toko, restoran, tani, ternak, masjid, giling, kurir, bengkel, guru, staf desa), dengan jenjang Magang sampai Manajer.
- 11 kerja lepas per proyek: tawaran berganti tiap hari, dikerjakan beberapa sesi, ada tenggat.
- Wirausaha: warung sendiri dan 6 usaha lain, dari gerobak bakso sampai minimarket.
- Pembuat karakter, ruang dalam bangunan, dan perabot yang benar-benar dipakai: tidur di kasur, masak di kompor, simpan barang di lemari.
- 10 warga dengan rumah, pekerjaan, dan jadwal harian sendiri.
- Beli atau sewa rumah; kendaraan butuh bensin dan servis.
- Pertemanan dengan warga, hadiah, perabot rumah, dan tagihan mingguan.
- Bertani, beternak, memancing, menggiling padi, menabung, membangun, punya rumah, dan kendaraan.
- Siang-malam, hujan, kebutuhan (energi, lapar, haus, sehat, suasana hati), dan biaya puskesmas kalau pingsan.
- Simpan otomatis di perangkat; akun dan simpan cloud opsional.

## Kontrol
| | HP | Komputer |
|---|---|---|
| Jalan | sentuh & geser di sisi kiri layar | WASD / panah |
| Lari | tombol lari | Shift |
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
- `shaders/` – tanah, air, rumput, dan permukaan benda. `assets/ground/ground_map.png` dipanggang dari tata letak desa: jalankan ulang `tools/bake_ground.gd` setiap kali `village_map.gd` berubah.
- `web/` – halaman muat, service worker offline, ikon, dan kebijakan privasi.
- `scripts/interior.gd` – ruangan dan titik interaksi; `scripts/villagers.gd` – jadwal warga dan lalu lintas; `scripts/character.gd` – penampilan dan pose.
- `tools/build_android.sh` – membuat APK uji (lihat isinya untuk kebutuhan dan kunci rilis).
- `scripts/items.gd` – semua barang dan harga.
- `scripts/village_map.gd` – tata letak desa dan tabrakan; `village_builder.gd` – bentuk bangunannya.
- `scripts/menu_panel.gd` – semua halaman menu.

## Firebase
Login memakai project `city-fucktherules`. Agar cloud save berfungsi: aktifkan Authentication Email/Password dan gabungkan `docs/firestore-rules-merge.txt` ke aturan yang ada (jangan ganti seluruh aturan FTTR City).

## Lisensi font
Baloo 2 dan Noto Color Emoji (subset), SIL Open Font License 1.1, teksnya di `assets/fonts/`.
