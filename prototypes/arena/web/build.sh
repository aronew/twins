#!/bin/bash
# Makes the browser version in build/web. Needs Godot 4.7 with its Web export template (Editor > Manage Export Templates).
set -e
cd "$(dirname "$0")/.."; mkdir -p build/web; touch build/.gdignore; rm -rf build/web/*
godot --headless --path . --export-release Web build/web/index.html
cd build/web; half=$((20*1024*1024))
head -c $half index.wasm > part1.wasm; tail -c +$((half+1)) index.wasm > part2.wasm; cat part1.wasm part2.wasm | cmp - index.wasm
# the game itself, as text inside two scripts: some hosts refuse to serve .pck files, or any file over 32 MB. The first part ends on a multiple of three bytes, so that the two texts can be joined
cut=$((($(stat -c%s index.pck)/6+1)*3))
printf 'window.GAME="%s";' "$(head -c $cut index.pck | base64 -w0)" > game1.js; printf 'window.GAME+="%s";' "$(tail -c +$((cut+1)) index.pck | base64 -w0)" > game2.js
node -e 'const fs=require("fs"),w={};for(const f of["game1.js","game2.js"])new Function("window",fs.readFileSync(f,"utf8"))(w);if(!Buffer.from(w.GAME,"base64").equals(fs.readFileSync("index.pck")))throw "the two parts do not make the game"'
# the music, as mp3. Each loop gets a little of its end in front and a little of its start behind, so the page can loop it without a seam
mkdir -p music; for f in ../../music/*.ogg; do n=$(basename "$f" .ogg)
	case $n in won_*|lost_*) echo "ffmpeg -v error -y -i $f -b:a 112k music/$n.mp3";; *) r=112k; case $n in *_e) r=56k;; esac; echo "ffmpeg -v error -y -i $f -filter_complex '[0]asplit=3[a][b][c];[a]areverse,atrim=0:0.2,areverse[x];[c]atrim=0:0.2[y];[x][b][y]concat=n=3:v=0:a=1' -b:a $r music/$n.mp3";; esac
done | xargs -d '\n' -P4 -I{} sh -c '{}'
rm -f index.pck index.wasm index.png index.icon.png index.apple-touch-icon.png; ls -la
