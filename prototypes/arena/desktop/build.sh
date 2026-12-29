#!/bin/bash
# Makes the versions to download in build/desktop: Twins_Windows.zip, Twins_Mac.zip, Twins_Linux.zip.
# Needs Godot 4.7 with its export templates (Editor > Manage Export Templates), and zip.
set -e
cd "$(dirname "$0")/.."; here=$PWD; out=$here/build/desktop; touch build/.gdignore; rm -rf "$out"; mkdir -p "$out"/{windows,linux,mac}; log=$(mktemp -d)
pack() {   # name, preset, what it makes
	timeout 300 godot --headless --path "$4" --export-release "$2" "$3" > "$log/$2" 2>&1 || true; [ -s "$3" ] || { echo "$2 failed"; grep -A3 ERROR "$log/$2"; return 1; }
}
# Macs with an Apple chip want their pictures in a second format. Made in a copy, so that the project itself stays as it is
mac() {
	local copy; copy=$(mktemp -d); tar cf - --exclude=./build --exclude=./tests.gd --exclude=./tests.tscn --exclude=./music/make --exclude=./models/make . | tar xf - -C "$copy"
	sed -i 's/^\[rendering\]$/[rendering]\n\ntextures\/vram_compression\/import_etc2_astc=true/' "$copy/project.godot"; timeout 400 godot --headless --path "$copy" --import > "$log/import" 2>&1 || true
	pack mac Mac "$out/mac/Twins.zip" "$copy"; rm -rf "$copy"
	(cd "$out/mac" && cp "$here/desktop/readme_mac.txt" "Read me first.txt" && zip -q Twins.zip "Read me first.txt" && mv Twins.zip ../Twins_Mac.zip)
}
mac & m=$!
pack windows Windows "$out/windows/Twins.exe" "$here" & w=$!; pack linux Linux "$out/linux/Twins.x86_64" "$here" & l=$!; wait $w; wait $l
(cd "$out/windows" && cp "$here/desktop/readme_windows.txt" "Read me first.txt" && zip -q -9 ../Twins_Windows.zip *) & a=$!
(cd "$out/linux" && cp "$here/desktop/readme_linux.txt" "Read me first.txt" && zip -q -9 ../Twins_Linux.zip *) & b=$!
wait $a; wait $b; wait $m; rm -rf "$out"/{windows,linux,mac} "$log"; ls -la "$out"
