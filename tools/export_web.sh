#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build/web
touch build/.gdignore
godot --headless --import
godot --headless --export-release Web build/web/index.html
ffmpeg -loglevel error -y -i artwork/lunaria-cover.png -frames:v 1 -q:v 3 build/web/cover.jpg
python3 - <<'PY'
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
web = Path("build/web")
with ZipFile("build/Lunaria-Web.zip", "w", ZIP_DEFLATED) as archive:
    for asset in sorted(web.iterdir()):
        if asset.is_file():
            archive.write(asset, asset.name)
PY
