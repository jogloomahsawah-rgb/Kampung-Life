#!/usr/bin/env bash
# Membuat mesin Godot yang hanya berisi bagian yang dipakai game ini, supaya unduhan pertama jauh lebih kecil.
# Pemakaian: buat.sh <web|linuxbsd> <folder sumber godot> <profil.json>
# Versi linuxbsd dipakai untuk menjalankan semua tes di atas mesin yang sama kecilnya.
set -euo pipefail
platform=$1; cd "$2"
opsi="target=template_release production=yes debug_symbols=no scu_build=yes progress=no build_profile=$3
	modules_enabled_by_default=no module_gdscript_enabled=yes module_freetype_enabled=yes module_text_server_adv_enabled=yes
	module_svg_enabled=yes module_webp_enabled=yes
	disable_physics_2d=yes disable_physics_3d=yes disable_navigation_2d=yes disable_navigation_3d=yes disable_xr=yes
	deprecated=no vulkan=no minizip=no brotli=no accesskit=no"
if [ "$platform" = web ]; then
	scons -j"$(nproc)" platform=web arch=wasm32 threads=no use_closure_compiler=yes $opsi
else
	scons -j"$(nproc)" platform=linuxbsd arch=x86_64 disable_path_overrides=no lto=none sdl=no $opsi
fi
ls -la bin
