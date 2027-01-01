#!/usr/bin/env bash
# Ekspor web siap unggah ke build/web. Dipakai CI dan bisa dijalankan sendiri.
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:-build/web}
mkdir -p "$out"
ls data/kota/*.kota >/dev/null 2>&1 || bash tools/panggang.sh
godot --headless --path . --export-release "Web" "$(realpath "$out")/index.html" 2>&1 | tee "$out/../export.log"
if grep -E "SCRIPT ERROR|Parse Error|export for preset .* failed" "$out/../export.log"; then exit 1; fi
test -s "$out/index.pck"
cp web/privasi.html web/cover.jpg "$out/"
# Service worker bawaan Godot tidak bisa offline dari alamat "/" dan sering menahan versi lama.
cp web/sw.js "$out/index.service.worker.js"
rm -f "$out/index.offline.html"
