#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="${1:-$PWD}"

if [ ! -d "$REPO_DIR/.git" ]; then
  echo "Folder tujuan belum berisi repository Git: $REPO_DIR"
  echo "Cara pakai: bash upload-termux.sh /path/ke/folder-repo-kampung-life"
  exit 1
fi

REMOTE_URL="$(git -C "$REPO_DIR" remote get-url origin 2>/dev/null || true)"
if [ -z "$REMOTE_URL" ]; then
  echo "Remote origin belum ada. Hubungkan folder repo ke GitHub terlebih dahulu."
  exit 1
fi
case "${REMOTE_URL,,}" in
  *kampung-life*) ;;
  *)
    echo "DIBATALKAN: origin bukan repository kampung-life."
    echo "Remote terdeteksi: $REMOTE_URL"
    echo "Pencegahan agar project ini tidak masuk ke repo FTTR City."
    exit 1
    ;;
esac

# Salin project ke working tree yang sudah punya konfigurasi Git/Termux.
cp -a "$SOURCE_DIR"/. "$REPO_DIR"/
cd "$REPO_DIR"
BRANCH="$(git branch --show-current)"
[ -n "$BRANCH" ] || BRANCH="main"
git add .
if git diff --cached --quiet; then
  echo "Tidak ada perubahan baru untuk di-commit."
else
  git commit -m "Build KAMPUNG LIFE playable systems"
fi
git push -u origin "$BRANCH"
echo "Upload selesai: $REMOTE_URL ($BRANCH)"
