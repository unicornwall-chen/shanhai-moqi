#!/usr/bin/env bash
# 匯出網頁版到 build/web：tools/build_web.sh <godot 執行檔> [版本號]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:-godot}"; VER="${2:-$(date +%s)}"; OUT=build/web
rm -rf "$OUT"; mkdir -p "$OUT/music"; touch build/.gdignore
"$GODOT" --headless --path . --export-release "Web" "$OUT/index.html"
for f in index.html index.js index.pck index.wasm; do test -s "$OUT/$f" || { echo "匯出失敗：缺少 $f"; exit 1; }; done
python3 tools/patch_index.py "$OUT/index.js"
cp web/fit.js web/app.webmanifest web/net.js web/music.js web/peerjs.min.js web/cover.jpg web/loading.jpg "$OUT/"
cp audio/music/*.mp3 "$OUT/music/"
gzip -9 -n -k "$OUT/index.wasm"
sed -i -E "s/__VER__/$VER/g; s/src=(['\"])(fit|net|music|peerjs\.min|index)\.js/src=\1\2.js?v=$VER/g" "$OUT/index.html"
touch "$OUT/.nojekyll"
du -sh "$OUT"
