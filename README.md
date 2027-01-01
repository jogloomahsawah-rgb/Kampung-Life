# KAMPUNG LIFE
**Bangun hidupmu, mulai dari desa.**

Simulasi kehidupan 3D dari sudut pandang orang ketiga, di 11 kota Pulau Jawa. Godot 4.7.2 / GDScript, renderer Compatibility, untuk web dan HP.

## Isi permainan
- Peta Pulau Jawa: pilih kota awal (Serang, Jakarta, Bandung, Cirebon, Sukaraja, Semarang, Yogyakarta, Solo, Surabaya, Malang, Banyuwangi), lalu merantau dengan bus, kereta, atau mobil sendiri. Jalan, nama jalan, dan sungai sepuluh kota mengikuti peta nyata pusat kotanya (Sukaraja rekaan). Tiap kota punya desa, upah, harga, cuaca, dan makanan khasnya sendiri. Uang, tas, kendaraan, pekerjaan, dan misi ikut pindah; rumah, sawah, ternak, dan warung menunggu di kotanya.
- Di tiap kota, desa dan kota yang tersambung: jalan berkelok, sungai dan jembatan, gang kampung dan sawah di satu sisi; ruko, mal, alun-alun, dan pasar di sisi lain. 15 lokasi bisa didatangi.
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
- Simpan otomatis di perangkat; akun dan simpan cloud opsional. Permainan sebelumnya disimpan sebagai cadangan saat memulai yang baru.

## Kontrol
| | HP | Komputer |
|---|---|---|
| Jalan | sentuh & geser di sisi kiri layar | WASD / panah |
| Lihat sekeliling | geser di sisi kanan layar | seret tetikus |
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

`upload-termux.sh` mengunggah hasil ekstrak zip lewat Termux. Skrip ini menolak zip yang versinya (`config/version` di `project.godot`) tidak lebih baru daripada yang sudah di GitHub, dan menunjukkan ringkasan sebelum mengirim.

## Struktur
- `scripts/app.gd` – awal aplikasi dan menu; `scripts/main.gd` – gerak, aksi, penghubung sistem.
- `scripts/game_state.gd` – seluruh data pemain dan save.
- `scripts/*_system.gd` – aturan per fitur. Mengembalikan pesan; awalan `!` berarti gagal.
- `shaders/` – tanah, air, rumput, dan permukaan benda. `assets/ground/tanah_*.png` adalah tanah Sukaraja, dibuat oleh `tools/bake_ground.gd`.
- `scripts/kota.gd` – data 11 kota (upah, harga, cuaca, nama tempat); `data/kota/*.json` – tata letaknya, dibuat oleh `tools/rancang_kota.py` dari peta nyata di `tools/peta` (diambil oleh `tools/ambil_peta.py`). `scripts/rantau_system.gd` – aturan pindah kota; `scripts/java_map.gd` – gambar peta Jawa.
- `tools/panggang.sh` – menghitung tanah dan letak bangunan tiap kota di muka (`data/kota/*.kota`, tidak disimpan di repo) supaya kota cepat terbuka. CI menjalankannya sendiri. `tools/foto.gd` memotret layar untuk memeriksa tampilan; jalankan workflow dengan pilihan *foto*.
- `web/` – halaman muat, service worker offline, ikon, dan kebijakan privasi.
- `scripts/interior.gd` – ruangan dan titik interaksi; `scripts/villagers.gd` – jadwal warga dan lalu lintas; `scripts/character.gd` – penampilan dan pose.
- `tools/build_android.sh` – membuat APK uji (lihat isinya untuk kebutuhan dan kunci rilis).
- `scripts/items.gd` – semua barang dan harga.
- `scripts/village_map.gd` – tata letak desa dan tabrakan; `village_builder.gd` – bentuk bangunannya.
- `tools/art/` – pembuat tekstur, papan nama, kendaraan, dan orang di `assets/world` dan `assets/people`. Hasilnya sudah ada di repo; tidak perlu dijalankan untuk membangun game.
- `scripts/menu_panel.gd` – semua halaman menu.

## Firebase
Login memakai project `city-fucktherules`. Agar cloud save berfungsi: aktifkan Authentication Email/Password dan gabungkan `docs/firestore-rules-merge.txt` ke aturan yang ada (jangan ganti seluruh aturan FTTR City).

## Lisensi aset
- Jalan, nama jalan, sungai, dan letak tempat di `tools/peta/*.json` dan `data/kota/*.json` berasal dari © kontributor [OpenStreetMap](https://www.openstreetmap.org/copyright), diambil lewat [Overture Maps Foundation](https://overturemaps.org). Kedua folder itu tersedia di bawah [Open Database License (ODbL) 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Sumbernya juga tertulis di dalam game: halaman Peta dan Setelan.
- Plus Jakarta Sans dan Noto Color Emoji (subset), SIL Open Font License 1.1, teksnya di `assets/fonts/`. Tulisan papan nama memakai Anton, Lobster, dan Plus Jakarta Sans (OFL), sudah menjadi gambar.
- Tubuh, rambut, dan pakaian orang diolah dari aset MakeHuman (CC0).
- Tekstur, kendaraan, dan bangunan dibuat oleh skrip di repo ini. Semua nama toko di papan adalah rekaan.
