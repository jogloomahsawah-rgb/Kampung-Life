# KAMPUNG LIFE — Master Game Design Document

Tagline: Build Your Life. Create Your Story.

Genre: Open-World Life Simulation, Business Simulation, Sandbox, Social Simulation.

Platform utama: Android
Game Engine: Godot 4
Programming: GDScript
Backend: Firebase Authentication dan Cloud Firestore.

---

## 1. VISI DAN KONSEP UTAMA

KAMPUNG LIFE adalah game simulasi kehidupan yang memungkinkan pemain membangun kehidupannya sendiri di sebuah lingkungan desa Indonesia.

Pemain memulai kehidupan dari kondisi sederhana. Tidak memiliki banyak uang, belum mempunyai usaha, dan harus mencari pekerjaan untuk memenuhi kebutuhan sehari-hari.

Seiring waktu, pemain bisa mengembangkan kehidupannya menjadi lebih baik.

Pemain bebas menentukan jalan hidupnya sendiri:

- Menjadi pekerja.
- Menjadi pengusaha.
- Membuka warung.
- Membangun bisnis.
- Membeli rumah.
- Memiliki kendaraan.
- Mengembangkan aset.
- Berinteraksi dengan penduduk.
- Membangun hubungan sosial.
- Menjelajahi seluruh dunia permainan.

Game tidak memaksakan satu jalan cerita. Pemain memiliki kebebasan membangun cerita kehidupannya sendiri.

Prinsip utama:
Dunia harus terasa hidup, aktivitas harus memiliki konsekuensi, dan setiap perkembangan kehidupan harus terasa diperoleh melalui usaha pemain.

## 2. FILOSOFI GAME

KAMPUNG LIFE bukan sekadar game berjalan-jalan di desa.

Game harus memiliki tiga elemen utama:

A. Living World

Dunia tetap memiliki aktivitas meskipun pemain tidak melakukan apa-apa.

NPC bekerja, berbelanja, berjalan, beristirahat, mengunjungi tempat tertentu, dan menjalankan rutinitas.

B. Life Progression

Pemain memulai dari kehidupan sederhana dan berkembang melalui pekerjaan, penghasilan, usaha, dan kepemilikan aset.

C. Player Freedom

Pemain bebas memilih aktivitas dan menentukan tujuan hidupnya.

Tidak semua pemain harus menjadi pengusaha. Ada yang mungkin lebih suka bekerja, mengumpulkan uang, membeli rumah, atau sekadar menikmati kehidupan desa.

## 3. DUNIA PERMAINAN

### 3.1 Lokasi utama

Nama dunia: Desa Sukamaju

Desa Sukamaju merupakan lingkungan pedesaan Indonesia modern dengan berbagai fasilitas dan aktivitas.

Area dunia terdiri dari:

1. Area permukiman.
2. Jalan utama desa.
3. Pasar tradisional.
4. Area pertokoan.
5. Sawah dan perkebunan.
6. Lapangan football.
7. Balai desa.
8. Sekolah.
9. Bengkel.
10. Warung.
11. Area pekerjaan.
12. Area pengembangan properti.

### 3.2 Desain lingkungan

Visual menggunakan pendekatan stylized 3D.

Karakteristik:

- Bangunan memiliki interior yang bisa dimasuki.
- Jalan memiliki trotoar dan lingkungan pendukung.
- Pepohonan dan vegetasi.
- Lampu jalan.
- Aktivitas penduduk.
- Kendaraan yang bergerak.
- Siklus siang dan malam.
- Cuaca.
- Lingkungan yang memiliki aktivitas berbeda.

Kamera menggunakan perspektif isometric atau third-person yang disesuaikan dengan kenyamanan gameplay Android.

### 3.3 Interaksi dunia

Hampir seluruh objek penting harus memiliki fungsi.

Contoh:

- Pintu untuk masuk bangunan.
- Kursi untuk duduk.
- Kasur untuk tidur.
- Meja untuk bekerja.
- Lemari untuk menyimpan barang.
- Komputer untuk aktivitas administrasi.
- Kendaraan untuk bepergian.
- Mesin kasir untuk transaksi.
- Peralatan untuk menjalankan pekerjaan.

Interaksi harus menghasilkan animasi yang sesuai, bukan hanya membuka menu.

## 4. KARAKTER PEMAIN

### 4.1 Character Creation

Pemain dapat membuat karakter sendiri.

Pilihan:

- Nama karakter.
- Jenis kelamin.
- Model wajah.
- Rambut.
- Warna kulit.
- Pakaian.
- Aksesori.

### 4.2 Character Controller

Karakter memiliki:

- Walking.
- Running.
- Idle.
- Sitting.
- Sleeping.
- Working.
- Interacting.
- Shopping.
- Carrying objects.

Setiap aktivitas memiliki animasi yang sesuai.

### 4.3 Status karakter

Karakter mempunyai beberapa kebutuhan:

Status| Fungsi
Hunger| Kebutuhan makan
Thirst| Kebutuhan minum
Health| Kondisi kesehatan
Stamina| Energi untuk aktivitas
Mood| Kondisi suasana hati

Status memengaruhi kemampuan karakter.

Contohnya:

- Lapar dapat menurunkan stamina.
- Kurang tidur mengurangi produktivitas.
- Kesehatan buruk menghambat pekerjaan.
- Makan dan istirahat membantu memulihkan kondisi.

## 5. SISTEM WAKTU DAN KEHIDUPAN

Game memiliki waktu internal.

Siklus:

- Pagi.
- Siang.
- Sore.
- Malam.

Waktu memengaruhi:

- Aktivitas NPC.
- Jadwal pekerjaan.
- Jam operasional toko.
- Kebutuhan tidur.
- Ketersediaan layanan.
- Aktivitas lingkungan.

Contoh:

- Pagi: NPC berangkat bekerja.
- Siang: pasar dan toko ramai.
- Sore: penduduk pulang dan beraktivitas.
- Malam: sebagian penduduk beristirahat.

Sistem kalender dapat dikembangkan untuk hari, minggu, bulan, dan tanggal khusus.

## 6. NPC DAN SIMULASI PENDUDUK

NPC merupakan bagian penting dari KAMPUNG LIFE.

NPC bukan sekadar karakter dekorasi.

Setiap NPC harus mempunyai identitas dan aktivitas.

### 6.1 Data NPC

- Nama.
- Identitas.
- Pekerjaan.
- Tempat tinggal.
- Uang.
- Kebutuhan.
- Jadwal.
- Lokasi tujuan.
- Hubungan sosial.

### 6.2 Rutinitas NPC

NPC memiliki aktivitas berdasarkan waktu.

Contoh rutinitas:

1. Bangun tidur.
2. Mandi.
3. Sarapan.
4. Berangkat kerja.
5. Beraktivitas.
6. Berbelanja.
7. Pulang.
8. Beristirahat.
9. Tidur.

Tidak semua NPC memiliki jadwal sama.

### 6.3 AI NPC

NPC harus mampu:

- Berjalan menuju tujuan.
- Menghindari tabrakan.
- Menggunakan fasilitas.
- Duduk di kursi.
- Berinteraksi dengan objek.
- Membeli barang.
- Bekerja.
- Mengobrol.
- Merespons kondisi tertentu.

### 6.4 Social System

Pemain bisa membangun hubungan dengan NPC.

Tahapan hubungan:

- Stranger.
- Acquaintance.
- Friend.
- Close Friend.

Pengembangan berikutnya:

- Sistem keluarga.
- Pernikahan.
- Pertemanan.
- Hubungan bisnis.
- Reputasi sosial.

## 7. SISTEM PEKERJAAN

Pekerjaan menjadi sumber penghasilan awal pemain.

Pemain bisa memilih pekerjaan yang tersedia.

Contoh pekerjaan:

- Karyawan toko.
- Buruh.
- Petani.
- Kurir.
- Pegawai bengkel.
- Penjaga toko.
- Pekerja konstruksi.

Setiap pekerjaan memiliki:

- Lokasi kerja.
- Jam kerja.
- Tugas.
- Sistem pembayaran.
- Tingkat kesulitan.
- Persyaratan.

Pekerjaan harus berbentuk aktivitas interaktif, bukan hanya menekan tombol untuk mendapatkan uang.

Contoh:
Pemain bekerja sebagai kurir dengan mengambil barang, menentukan tujuan, mengantarkan paket, dan menerima pembayaran.

## 8. SISTEM EKONOMI

Ekonomi merupakan fondasi utama game.

Setiap transaksi harus memiliki sumber dan tujuan uang yang jelas.

### 8.1 Currency

Mata uang utama menggunakan Rupiah (Rp).

Pemain memiliki:

- Cash.
- Bank Balance.
- Business Balance.

### 8.2 Pengeluaran

Contoh pengeluaran:

- Makanan.
- Minuman.
- Transportasi.
- Pembelian barang.
- Biaya rumah.
- Biaya usaha.
- Perawatan kendaraan.

### 8.3 Pendapatan

Sumber pendapatan:

- Gaji pekerjaan.
- Penjualan barang.
- Keuntungan bisnis.
- Aktivitas pertanian.
- Jasa.
- Aktivitas ekonomi lainnya.

### 8.4 Prinsip keseimbangan

Uang tidak boleh muncul tanpa alasan.

Setiap pendapatan harus berasal dari aktivitas yang memiliki nilai ekonomi.

Harga barang, gaji, biaya operasional, dan keuntungan harus saling seimbang.

## 9. SISTEM BISNIS DAN USAHA

Pemain dapat membangun usaha sendiri.

Ini merupakan salah satu fitur utama KAMPUNG LIFE.

### 9.1 Membuka usaha

Pemain dapat:

1. Memilih jenis usaha.
2. Membeli atau menyewa lokasi.
3. Menyiapkan bangunan.
4. Membeli perlengkapan.
5. Mengambil stok barang.
6. Menentukan harga.
7. Membuka usaha.

### 9.2 Jenis usaha

- Warung.
- Toko kelontong.
- Toko pakaian.
- Bengkel.
- Kedai makanan.
- Minimarket.
- Usaha pertanian.

### 9.3 Sistem warung

Warung menjadi bisnis awal yang direkomendasikan.

Fitur:

- Rak barang.
- Meja kasir.
- Penyimpanan stok.
- Supplier.
- Pelanggan NPC.
- Penjualan.
- Pembelian barang.
- Penghitungan keuntungan.

### 9.4 Supplier

Pemain harus membeli stok dari supplier.

Supplier memiliki:

- Daftar barang.
- Harga grosir.
- Ketersediaan stok.
- Waktu pengiriman.

### 9.5 Pelanggan

NPC dapat mengunjungi usaha pemain.

Alur:

1. NPC datang.
2. Memilih barang.
3. Mengambil barang.
4. Membayar.
5. Meninggalkan toko.

Pemain dapat mengembangkan sistem pelayanan otomatis dengan mempekerjakan karyawan.

### 9.6 Keuangan usaha

Setiap usaha memiliki pembukuan sendiri.

- Total pemasukan.
- Total pengeluaran.
- Modal.
- Stok.
- Keuntungan bersih.
- Kerugian.
- Gaji karyawan.

## 10. SISTEM PROPERTI DAN RUMAH

Pemain dapat memiliki tempat tinggal dan properti.

### 10.1 Rumah

Fitur:

- Membeli rumah.
- Menyewa rumah.
- Memasuki interior.
- Menata furnitur.
- Menyimpan barang.
- Tidur.
- Mengganti pakaian.

### 10.2 Furnitur

Setiap furnitur harus memiliki fungsi.

Contoh:

- Kasur: tidur.
- Kursi: duduk.
- Lemari: penyimpanan.
- Meja: aktivitas.
- TV: hiburan.
- Kulkas: menyimpan makanan.
- Kompor: memasak.

### 10.3 Sistem pembangunan

Pengembangan lanjutan memungkinkan pemain membangun atau meningkatkan bangunan.

## 11. INVENTORY DAN ITEM

Pemain memiliki inventory untuk menyimpan barang.

Kategori:

- Makanan.
- Minuman.
- Material.
- Peralatan.
- Pakaian.
- Barang dagangan.
- Item khusus.

Fitur:

- Menyimpan.
- Mengambil.
- Menggunakan.
- Memindahkan.
- Menjual.
- Membeli.

Barang fisik harus dapat digunakan dalam interaksi dunia jika memungkinkan.

## 12. KENDARAAN DAN TRANSPORTASI

Pemain bisa memiliki dan menggunakan kendaraan.

Jenis:

- Sepeda.
- Sepeda motor.
- Mobil.

Fitur:

- Membeli kendaraan.
- Menyimpan kendaraan.
- Mengendarai kendaraan.
- Parkir.
- Mengisi bahan bakar.
- Perawatan kendaraan.

Kendaraan harus menjadi bagian dari simulasi dunia, bukan hanya dekorasi.

## 13. SISTEM INTERAKSI DAN ANIMASI

Semua interaksi harus memperhatikan posisi dan animasi karakter.

Contoh:

- Duduk harus tepat di permukaan kursi.
- Tidur harus membuat karakter benar-benar berbaring di kasur.
- Memasak harus menggunakan posisi kompor.
- Bekerja harus memiliki animasi sesuai aktivitas.
- Belanja harus memiliki interaksi dengan rak atau barang.
- Menggunakan komputer harus berada di depan meja.

Setiap objek interaktif harus memiliki:

- Interaction Point.
- Interaction Animation.
- Interaction Duration.
- Interaction Result.
- Exit Interaction.

Hindari interaksi yang membuat karakter menembus objek atau berada pada posisi yang tidak masuk akal.

## 14. SISTEM UI/UX

UI harus modern, sederhana, dan nyaman digunakan pada layar Android.

### 14.1 HUD

Informasi utama:

- Uang.
- Waktu.
- Hunger.
- Thirst.
- Health.
- Stamina.

### 14.2 Smartphone dalam game

Pemain memiliki ponsel virtual.

Aplikasi di dalamnya:

- Profile.
- Map.
- Job.
- Bank.
- Business.
- Inventory.
- Messages.
- Property.
- Settings.

### 14.3 Interaction UI

Ketika pemain berada dekat objek:

- Munculkan indikator interaksi.
- Tampilkan nama objek.
- Tampilkan pilihan tindakan.
- Gunakan kontrol sentuh yang nyaman.

### 14.4 Mobile Controls

Kontrol Android:

- Virtual joystick.
- Tombol lari.
- Tombol interaksi.
- Tombol lompat jika dibutuhkan.
- Tombol inventory.
- Tombol smartphone.

Semua tombol harus responsif dan tidak menutupi informasi penting.

## 15. MAP DAN NAVIGASI

Dunia memiliki peta interaktif.

Fitur:

- Lokasi pemain.
- Rumah.
- Tempat kerja.
- Toko.
- Pasar.
- Fasilitas umum.
- Lokasi misi.

Pemain bisa menentukan tujuan dan memperoleh petunjuk navigasi.

## 16. MULTIPLAYER DAN SOCIAL FEATURES

Multiplayer merupakan pengembangan lanjutan, bukan syarat untuk menyelesaikan fondasi single-player.

Potensi fitur:

- Mengunjungi dunia pemain lain.
- Mengunjungi usaha pemain lain.
- Interaksi antarpemain.
- Transaksi.
- Chat.
- Aktivitas bersama.

Seluruh sistem multiplayer harus menggunakan validasi server untuk mencegah manipulasi uang dan data.

## 17. FIREBASE DAN BACKEND

Firebase digunakan untuk sistem akun dan penyimpanan data.

Authentication

- Register.
- Login.
- Logout.
- Account management.

Firestore

Koleksi yang telah direncanakan:

- kampungLifeUsers
- kampungLifeSaves
- kampungLifeLeaderboard

Data pemain

Menyimpan:

- User ID.
- Character data.
- Uang.
- Inventory.
- Status karakter.
- Rumah.
- Kendaraan.
- Progress.
- Data bisnis.

Cloud Save

Game harus dapat menyimpan dan memuat perkembangan pemain.

Prinsip:

- Setiap pemain memiliki data sendiri.
- Data tidak boleh tertukar.
- Gunakan validasi.
- Tangani koneksi internet terputus.
- Sediakan penyimpanan lokal sementara.
- Sinkronisasi harus aman.

## 18. PROGRESSION DAN GOAL

Tidak ada satu jalan cerita wajib.

Namun pemain membutuhkan tujuan yang membuat gameplay terus berkembang.

Contoh progression:

Tahap 1 — Memulai Kehidupan

- Membuat karakter.
- Mengenal desa.
- Mencari pekerjaan.
- Mendapatkan penghasilan pertama.

Tahap 2 — Membangun Kemandirian

- Mengumpulkan uang.
- Membeli kebutuhan.
- Menyewa rumah.
- Mengembangkan keterampilan.

Tahap 3 — Memulai Bisnis

- Mengumpulkan modal.
- Membuka warung.
- Mengelola stok.
- Melayani pelanggan.

Tahap 4 — Mengembangkan Kehidupan

- Membeli rumah.
- Membeli kendaraan.
- Mempekerjakan NPC.
- Mengembangkan usaha.

Tahap 5 — Membangun Kekayaan

- Memiliki banyak properti.
- Mengelola berbagai bisnis.
- Mengembangkan aset.
- Membangun kehidupan sesuai keinginan.

Progression bukan batasan. Pemain boleh melakukan aktivitas apa pun kapan saja jika memiliki persyaratan yang diperlukan.

## 19. AUDIO DAN ATMOSFER

Audio harus mendukung kehidupan dunia.

Contoh:

- Suara kendaraan.
- Suara burung.
- Suara aktivitas pasar.
- Suara NPC.
- Suara pintu.
- Suara langkah kaki.
- Suara aktivitas pekerjaan.
- Musik latar yang sesuai suasana.

Waktu dan lingkungan dapat memengaruhi ambience.

## 20. TEKNOLOGI DAN ARSITEKTUR

Engine: Godot 4.

Bahasa: GDScript.

Backend: Firebase.

Prinsip arsitektur:

- Modular.
- Reusable.
- Mudah dikembangkan.
- Tidak menggabungkan seluruh sistem dalam satu file.
- Memisahkan gameplay, UI, NPC, ekonomi, dan backend.

Struktur modul yang disarankan:

- core/
- player/
- world/
- npc/
- economy/
- jobs/
- business/
- inventory/
- property/
- vehicles/
- interaction/
- ui/
- systems/
- backend/
- resources/
- audio/
- docs/

Setiap modul memiliki tanggung jawab yang jelas.

## 21. OPTIMASI ANDROID

Android merupakan platform utama.

Pengembangan harus memperhatikan:

- Penggunaan RAM.
- Jumlah NPC aktif.
- Rendering 3D.
- Jumlah objek.
- Physics processing.
- Batas draw calls.
- Ukuran aset.
- Penggunaan baterai.
- Waktu loading.

Gunakan:

- Object pooling.
- LOD.
- Occlusion culling.
- Optimasi collision.
- NPC simulation berdasarkan jarak.
- Pengurangan detail objek yang jauh.

Target perangkat awal pengujian adalah Android dengan RAM 8 GB. Namun game harus tetap dirancang agar dapat dioptimalkan untuk perangkat yang lebih rendah.

## 22. ATURAN PENGEMBANGAN

Semua developer dan AI yang mengerjakan proyek harus mengikuti aturan berikut.

1. Jangan menghilangkan fitur yang sudah berjalan tanpa alasan teknis.
2. Jangan membuat fitur baru yang bertentangan dengan konsep utama.
3. Jangan menggunakan sistem sementara sebagai pengganti fitur final tanpa dokumentasi.
4. Jangan mengubah struktur backend sembarangan.
5. Jangan membuat data ekonomi tanpa validasi.
6. Semua interaksi wajib diuji secara visual dan fungsional.
7. Semua fitur harus nyaman digunakan pada Android.
8. Hindari duplikasi sistem.
9. Dokumentasikan perubahan.
10. Setiap fitur harus memiliki acceptance criteria.
11. Jangan mengklaim fitur selesai sebelum benar-benar diuji.
12. Pertahankan kompatibilitas dengan data pemain yang sudah tersimpan.

## 23. TAHAPAN PENGEMBANGAN

### PHASE 1 — CORE FOUNDATION

- Character controller.
- Camera.
- Mobile controls.
- World environment.
- Time system.
- Interaction framework.

### PHASE 2 — LIFE SIMULATION

- Hunger.
- Thirst.
- Health.
- Stamina.
- Sleeping.
- Eating.
- Daily routine.

### PHASE 3 — NPC SYSTEM

- NPC spawning.
- Navigation.
- Daily schedule.
- AI behavior.
- Object interaction.
- Social interaction.

### PHASE 4 — ECONOMY

- Currency.
- Bank.
- Shop.
- Buying.
- Selling.
- Jobs.
- Income and expenses.

### PHASE 5 — BUSINESS

- Warung.
- Supplier.
- Stock management.
- NPC customers.
- Cashier.
- Business accounting.

### PHASE 6 — PROPERTY

- House ownership.
- Interior.
- Furniture.
- Storage.
- Decoration.

### PHASE 7 — VEHICLES

- Vehicle ownership.
- Driving.
- Parking.
- Fuel.
- Maintenance.

### PHASE 8 — BACKEND

- Authentication.
- Cloud save.
- Player profiles.
- Leaderboard.
- Data synchronization.

### PHASE 9 — EXPANSION

- Multiplayer.
- Social system.
- More businesses.
- More jobs.
- More locations.
- Advanced simulation.

## 24. DEFINITION OF DONE

Sebuah fitur hanya boleh dinyatakan selesai apabila:

- Berfungsi sesuai spesifikasi.
- Tidak menyebabkan error.
- Tidak merusak fitur lain.
- Berfungsi di Android.
- UI dapat digunakan.
- Interaksi dan animasi benar.
- Data tersimpan jika diperlukan.
- Sudah diuji dalam gameplay.
- Dokumentasinya diperbarui.

## 25. IDENTITAS AKHIR GAME

KAMPUNG LIFE harus menjadi game simulasi kehidupan desa Indonesia yang terasa hidup, memiliki kebebasan bermain, sistem ekonomi yang masuk akal, NPC yang aktif, dan progression yang memberikan kepuasan.

Pemain tidak sekadar menyelesaikan misi.

Pemain sedang membangun kehidupan virtualnya sendiri.

BUILD YOUR LIFE. CREATE YOUR STORY.
