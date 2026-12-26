# Build web

Godot 4.7.2, WebAssembly / WebGL 2, renderer Compatibility, tanpa thread.

Workflow `web-build.yml` mengimpor project, menjalankan tes, lalu mengekspor preset Web. Pull request hanya diuji; push ke `main` juga dipasang ke GitHub Pages:
https://jogloomahsawah-rgb.github.io/Kampung-Life/

Aktifkan di Settings > Pages > Build and deployment > GitHub Actions.

`tools/build_web.sh` membuat build yang sama dengan CI di `build/web`. Build bisa dipasang ke layar utama HP dan dimainkan offline setelah kunjungan pertama; saat online versi terbaru selalu dipakai.

Font sistem dan emoji tidak tersedia di web, jadi keduanya dibundel. `assets/fonts/NotoColorEmoji-subset.ttf` hanya berisi emoji yang dipakai; emoji baru perlu ditambahkan dengan `pyftsubset`.
