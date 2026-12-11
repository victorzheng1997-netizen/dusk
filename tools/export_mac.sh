#!/bin/sh
# Builds the Mac friend zip: exports Dusk.app, ad-hoc signs it, and zips it
# with START HERE.txt.   tools/export_mac.sh  ->  build/Dusk-slice.zip
set -e
cd "$(dirname "$0")/.."
rm -rf build && mkdir -p build
godot --headless --path game --import >/dev/null 2>&1 || true
godot --headless --path game --export-release "macOS" ../build/Dusk.app
codesign --force --deep -s - build/Dusk.app
codesign --verify --deep build/Dusk.app
cat > "build/START HERE.txt" <<'TXT'
DUSK  (vertical slice)

1. Drag Dusk.app somewhere, for example your Desktop.
2. The first time, right-click Dusk.app and choose Open, then Open again.
   (It's a friend build, not from the App Store, so macOS asks once.)
   If macOS still refuses: System Settings, Privacy & Security, Open Anyway.

Controls
  Arrows or WASD   move        Shift  run
  Z / Space / Enter  talk, confirm
  X / Backspace    back        C      case file
  Esc              menu (save, options, window size)

About 15 minutes. Your progress saves on its own.
TXT
mkdir -p build/Dusk && mv build/Dusk.app "build/START HERE.txt" build/Dusk/
(cd build && ditto -c -k --keepParent Dusk Dusk-slice.zip)
ls -la build
