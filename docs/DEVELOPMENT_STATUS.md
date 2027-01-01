# Status pengembangan

Acuan: `GAME_DESIGN_DOCUMENT.md`. "Ada" berarti berjalan dan lulus tes otomatis serta pemeriksaan gambar di komputer. Definisi selesai di dokumen desain (bab 24) juga meminta uji di Android, dan itu belum dilakukan untuk satu fitur pun.

| Bab | Ada | Belum |
|---|---|---|
| 3 Dunia | 11 kota di Pulau Jawa (satu dimuat sekaligus), pilihan kota awal, dan merantau; desa dan kota dengan jalan berkelok, kamera orang ketiga, siang-malam, hujan, lalu lintas, 8 ruang dalam (rumah, warung sendiri, warung makan, balai desa, ekspedisi, penggilingan, masjid, sekolah) | Ruang dalam bengkel, pasar, kandang (masih terbuka); bentuk ruang rumah sama untuk semua tipe rumah |
| 4 Karakter | Kulit, wajah, rambut, baju, celana, aksesori; lari; pose duduk, tidur, bersimpuh, bekerja, membawa paket; 5 kebutuhan termasuk suasana hati | Animasi membuka pintu |
| 5 Waktu | Jadwal warga, jam kerja, jam warung sendiri | Jam buka toko lain |
| 6 Warga | 10 warga dengan rumah, pekerjaan, jadwal, rute jalan; hubungan 5 tingkat | Uang dan kebutuhan warga, saling mengobrol, keluarga, pernikahan |
| 7 Pekerjaan | 10 pekerjaan tetap, 11 kerja lepas | Mengerjakan tugas langsung di ruangan (sekarang lewat minigame) |
| 8 Ekonomi | Dompet, tabungan, kas usaha, sewa, tagihan, bensin, servis | - |
| 9 Usaha | Pembukuan, supplier dengan batas harian dan waktu kirim, pelanggan yang terlihat memilih dan membayar | 6 usaha lain belum punya bangunan; pegawai belum terlihat |
| 10 Properti | Beli, sewa, perabot berfungsi, lemari, ganti pakaian, masak | Menggeser perabot sendiri |
| 11 Inventaris | Simpan, ambil, pakai, jual, beli | Kategori alat dan pakaian sebagai barang |
| 12 Kendaraan | Bensin, kondisi, servis | Parkir kendaraan di dunia |
| 14-15 Antarmuka | HUD, HP (bank, pesan, properti, dll.), peta dengan tujuan pilihan | - |
| 16 Multiplayer | - | Tahap lanjut, butuh server |
| 17 Backend | Daftar, masuk, keluar, simpan cloud | `kampungLifeUsers`, papan peringkat (perlu server tepercaya), verifikasi email, uji ke Firebase asli |
| 19 Audio | Langkah, pintu, kendaraan, burung, jangkrik, hujan, musik | Suara pasar dan warga |
| 21 Android | Preset dan skrip APK, 3 tingkat grafis | Uji di HP sungguhan (wajib: dunia baru lebih berat daripada versi 1.1), LOD |

## Keputusan
- Setelah masuk rumah, tidur dan istirahat dilakukan di kasur, bukan lewat menu.
- Pendapatan warung masuk kas usaha. Kulakan dan gaji dibayar dari kas dulu, kekurangannya dari dompet.
- Saat pemain ada di warungnya, pelanggan dilayani yang terlihat saja, bukan ditambah hitungan per jam.
- Akun dipakai bersama FTTR City, jadi game hanya menghapus save cloud Kampung Life.
- Save lama tetap terbaca; data baru diisi nilai bawaan. Bangunan pemain dari peta lama dipindah sekali ke lahan kosong terdekat.
