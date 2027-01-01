#!/data/data/com.termux/files/usr/bin/bash
# Unggah hasil ekstrak zip KAMPUNG LIFE ke GitHub lewat Termux.
# Push ke main langsung memasang game, jadi zip lama ditolak dan ringkasan ditunjukkan dulu.
set -euo pipefail
SOURCE_DIR="$(cd "$(dirname "$0")" && pwd -P)"
REPO_DIR="${1:-$PWD}"

batal() {
  echo "DIBATALKAN: $1"
  shift
  for line in "$@"; do echo "$line"; done
  exit 1
}

# Baca config/version dari isi project.godot (lewat stdin).
versi() { sed -n 's/^config\/version="\([^"]*\)".*/\1/p' | head -n 1; }

[ -d "$REPO_DIR/.git" ] || batal "folder tujuan belum berisi repository Git: $REPO_DIR" \
  "Cara pakai: bash upload-termux.sh /path/ke/folder-repo-kampung-life"
REPO_DIR="$(cd "$REPO_DIR" && pwd -P)"
[ "$SOURCE_DIR" != "$REPO_DIR" ] || batal "skrip dijalankan dari dalam folder repo." \
  "Jalankan skrip yang ada di folder hasil ekstrak zip."

REMOTE_URL="$(git -C "$REPO_DIR" remote get-url origin 2>/dev/null || true)"
[ -n "$REMOTE_URL" ] || batal "remote origin belum ada." "Hubungkan folder repo ke GitHub terlebih dahulu."
case "${REMOTE_URL,,}" in
  *kampung-life*) ;;
  *) batal "origin bukan repository kampung-life." "Pencegahan agar project ini tidak masuk ke repo FTTR City." ;;
esac

cd "$REPO_DIR"
BRANCH="$(git branch --show-current)"
[ -n "$BRANCH" ] || BRANCH="main"
[ -z "$(git status --porcelain)" ] || batal "folder repo punya perubahan yang belum di-commit." \
  "Lihat dengan: git -C \"$REPO_DIR\" status"

echo "Mengambil versi terbaru dari GitHub…"
git fetch origin || batal "tidak bisa menghubungi GitHub, jadi versi terbaru tidak bisa dibandingkan."
if git rev-parse --verify --quiet "origin/$BRANCH" >/dev/null; then
  git merge --ff-only "origin/$BRANCH" || batal "folder repo bercabang dari GitHub." "Selaraskan dulu sebelum mengunggah."
fi

[ -f "$SOURCE_DIR/project.godot" ] || batal "project.godot tidak ada di folder zip: $SOURCE_DIR"
NEW="$(versi < "$SOURCE_DIR/project.godot")"
[ -n "$NEW" ] || batal "versi di project.godot tidak terbaca."
OLD=""
[ ! -f project.godot ] || OLD="$(versi < project.godot)"
if [ -n "$OLD" ]; then
  NEWEST="$(printf '%s\n%s\n' "$OLD" "$NEW" | sort -V | tail -n 1)"
  if [ "$NEW" = "$OLD" ] || [ "$NEWEST" != "$NEW" ]; then
    batal "versi zip ($NEW) tidak lebih baru daripada versi di GitHub ($OLD)." \
      "Kalau isinya memang baru, naikkan config/version di project.godot dalam folder zip, lalu ulangi."
  fi
fi

# Salin tanpa .git, supaya riwayat repo tujuan tidak pernah tertimpa.
tar -C "$SOURCE_DIR" --exclude=./.git --exclude=./.godot -cf - . | tar -C "$REPO_DIR" -xf -
git add -A
if git diff --cached --quiet; then
  echo "Tidak ada perubahan baru untuk diunggah."
  exit 0
fi

echo
echo "Versi ${OLD:-baru} -> $NEW, tujuan: branch $BRANCH"
git --no-pager diff --cached --stat | tail -n 15
[ "$BRANCH" != "main" ] || echo "Branch main: game online langsung diganti setelah tes lulus."
printf 'Ketik "ya" untuk mengunggah: '
ANSWER=""
read -r ANSWER || true
if [ "${ANSWER,,}" != "ya" ]; then
  # Aman: folder repo sudah dipastikan bersih sebelum zip disalin.
  git reset --hard --quiet HEAD
  batal "tidak ada yang dikirim, folder repo dikembalikan seperti semula."
fi
git commit --quiet -m "Kampung Life $NEW"
git push -u origin "$BRANCH"
echo "Upload selesai: versi $NEW ($BRANCH)"
