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
notices = [
    "assets/kaykit/LICENSE.txt", "assets/kaykit/SOURCE.txt",
    "assets/ual1_locomotion.source.txt", "assets/ual2_license.txt",
    "assets/sword_mocap.source.md", "fx/audio/CC0-SOURCES.md",
    "fx/audio/medieval/CREDITS.md", "fx/audio/boss/CREDITS.md",
    "sword-shield-open-CREDITS.txt",
]
(web / "asset-credits.txt").write_text("\n\n".join(Path(path).read_text() for path in notices))
with ZipFile("build/Lunaria-Web.zip", "w", ZIP_DEFLATED) as archive:
    for asset in sorted(web.iterdir()):
        if asset.is_file():
            archive.write(asset, asset.name)
PY
