#!/usr/bin/env bash
# Menghitung data/kota/*.kota dari data/kota/*.json. Jalankan ulang setiap kali tata letak kota berubah.
set -euo pipefail
cd "$(dirname "$0")/.."
{ echo sukaraja; for f in data/kota/*.json; do basename -s .json "$f"; done; } |
	xargs -P4 -I{} sh -c 'godot --headless --path . -s res://tools/panggang_kota.gd -- {} 2>&1 | grep -E "PANGGANG|ERROR"'
test "$(ls data/kota/*.kota | wc -l)" = 11
