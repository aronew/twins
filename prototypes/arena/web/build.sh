#!/bin/bash
# Makes the browser version in build/web. Needs Godot 4.7 with its Web export template (Editor > Manage Export Templates).
set -e
cd "$(dirname "$0")/.."; mkdir -p build/web; touch build/.gdignore; rm -f build/web/*
godot --headless --path . --export-release Web build/web/index.html
cd build/web; half=$((20*1024*1024))
head -c $half index.wasm > part1.wasm; tail -c +$((half+1)) index.wasm > part2.wasm; cat part1.wasm part2.wasm | cmp - index.wasm
# the game itself, as text inside a script: some hosts refuse to serve .pck files
printf 'window.GAME="%s";' "$(base64 -w0 index.pck)" > game.js
rm -f index.pck index.wasm index.png index.icon.png index.apple-touch-icon.png; ls -la
