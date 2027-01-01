#!/usr/bin/env bash
# APK untuk uji coba di HP. Butuh: template ekspor Godot, JDK, serta adb dan apksigner
# (Android SDK, atau di Ubuntu: apt install adb apksigner).
# Kunci rilis lewat variabel KEYSTORE, KEYSTORE_USER, KEYSTORE_PASS; tanpa itu dipakai kunci uji sementara.
set -euo pipefail
cd "$(dirname "$0")/.."
ls data/kota/*.kota >/dev/null 2>&1 || bash tools/panggang.sh
mkdir -p build/android
sdk=${ANDROID_HOME:-}
if [ -z "$sdk" ]; then
	sdk=$PWD/build/android/sdk
	mkdir -p "$sdk/platform-tools" "$sdk/build-tools/system"
	ln -sf "$(command -v adb)" "$sdk/platform-tools/adb"
	ln -sf "$(command -v apksigner)" "$sdk/build-tools/system/apksigner"
fi
jdk=${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}
key=${KEYSTORE:-$PWD/build/android/uji.keystore}
user=${KEYSTORE_USER:-uji}
pass=${KEYSTORE_PASS:-kampunguji}
if [ ! -f "$key" ]; then
	keytool -genkeypair -keystore "$key" -alias "$user" -storepass "$pass" -keypass "$pass" \
		-keyalg RSA -keysize 2048 -validity 9999 -dname "CN=Kampung Life Uji"
fi
# Pengaturan editor terpisah agar milik pengguna tidak berubah.
config=$PWD/build/android/config
version=$(godot --version | cut -d. -f1,2)
mkdir -p "$config/godot"
cat > "$config/godot/editor_settings-$version.tres" <<CFG
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$jdk"
export/android/android_sdk_path = "$sdk"
CFG
touch build/.gdignore
XDG_CONFIG_HOME=$config GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$key GODOT_ANDROID_KEYSTORE_RELEASE_USER=$user \
	GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$pass \
	godot --headless --path . --export-release "Android" "$PWD/build/android/KampungLife.apk" 2>&1 | tee build/android/export.log
if grep -E "SCRIPT ERROR|Parse Error|export for preset .* failed" build/android/export.log; then exit 1; fi
test -s build/android/KampungLife.apk
