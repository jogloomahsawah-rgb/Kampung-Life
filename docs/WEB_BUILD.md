# Build web

Godot 4.7.2, WebAssembly / WebGL 2, renderer Compatibility, tanpa thread.

Workflow `web-build.yml` mengimpor project, menjalankan tes, lalu mengekspor preset Web. Pull request hanya diuji; push ke `main` juga dipasang ke GitHub Pages:
https://jogloomahsawah-rgb.github.io/Kampung-Life/

Aktifkan di Settings > Pages > Build and deployment > GitHub Actions.

`tools/build_web.sh` membuat build yang sama dengan CI di `build/web`. Build bisa dipasang ke layar utama HP dan dimainkan offline setelah kunjungan pertama; saat online versi terbaru selalu dipakai.

## Mesin web ramping
`tools/mesin/web.zip` adalah template web Godot 4.7.2 yang hanya berisi bagian yang dipakai game ini (sekitar setengah ukuran template resmi). Buat ulang dengan menjalankan workflow *web-build* dan mencentang *mesin* kalau versi Godot naik atau game mulai memakai jenis node baru. Pekerjaan itu juga menjalankan semua tes di mesin Linux yang sama rampingnya. Kalau mesin ramping bermasalah, kosongkan `custom_template/release` di `export_presets.cfg` untuk kembali ke template resmi.

Font sistem dan emoji tidak tersedia di web, jadi keduanya dibundel. `assets/fonts/NotoColorEmoji-subset.ttf` hanya berisi emoji yang dipakai; emoji baru perlu ditambahkan dengan `pyftsubset`.

Ikon aplikasi HP dan ikon tombol ada di `assets/icons`, digambar oleh `python3 tools/art/ikon.py`. Nama ikon aplikasi sama dengan nama halaman di `menu_panel.gd`; awalan `t_` untuk ikon tombol putih.
