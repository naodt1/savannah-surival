#!/bin/zsh
# Makes the two files to upload to itch.io: build_tools/make_itch.sh <folder to put them in>
# Windows needs the Godot export template (windows_release_x86_64.exe); the Mac app is made by make_app.sh.
set -e
cd "$(dirname "$0")/.."; root=$PWD; mkdir -p "$1"; to=$(cd "$1" && pwd); t=$(mktemp -d); N="Savannah Survival"
ver=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot); [[ -n "$ver" ]]      # it stands in the names of the files: that is how the game sees that there is a newer one (ui/itch.gd)
{ echo "SAVANNAH SURVIVAL by GoMobi Studio"; echo "Made with Godot Engine (MIT licence), https://godotengine.org/license"; echo; echo "This game is free. It may not be sold or used commercially, because of the animal models and the night recording."; echo
  sed -n '/^## Credits and licence/,/^## /p' README.md | sed '1d;$d' | sed -E 's/ (Trimmed|Cut and levelled) by `[^`]*`\.//; s/ by `[^`]*`//g'; } > "$t/CREDITS.txt"
keys=$'W A S D and the mouse: move and look      Shift: run      Ctrl: stalk      Space: leap\nTab: choose an animal      E or click: attack, eat, drink      G: carry a kill      R: roar\nQ: your family      V: night eyes      N: skip to the next season      U: Heshima and badges\nM: map      J: journal      P: drone      I: controls on the screen      H: every key\nA gamepad works too.'
( mkdir "$t/win"; cd "$root"; godot --headless --audio-driver Dummy --path . --export-release Windows "$t/win/$N.exe" > "$t/win.log" 2>&1 || { cat "$t/win.log"; exit 1; }
  [[ -s "$t/win/$N.exe" && -s "$t/win/$N.pck" ]]; cp "$t/CREDITS.txt" "$t/win/"; cp people/tourists/LICENSE.txt "$t/win/LICENSE Microsoft Rocketbox.txt"
  print -r -- "SAVANNAH SURVIVAL

Unpack the whole zip first, then open \"$N.exe\". Keep the .pck file beside it.
If Windows says it protected your PC: click \"More info\", then \"Run anyway\". The game is not signed with a paid certificate.
Needs 64-bit Windows 10 or 11 and a graphics card with Vulkan or DirectX 12.

$keys" | sed 's/$/\r/' > "$t/win/READ ME.txt"
  rm -f "$to/savannah-survival-windows-$ver.zip"; cd "$t/win"; zip -q -9 "$to/savannah-survival-windows-$ver.zip" * )      # one after the other: both exports write the same temporary file
( mkdir "$t/mac"; "$root/build_tools/make_app.sh" "$t/mac" >/dev/null; cp "$t/CREDITS.txt" "$t/mac/"; cp "$root/people/tourists/LICENSE.txt" "$t/mac/LICENSE Microsoft Rocketbox.txt"
  print -r -- "SAVANNAH SURVIVAL

Drag \"$N\" to your Applications folder and open it.
If the Mac says it cannot check the app: open System Settings, Privacy & Security, scroll down and click \"Open Anyway\". You only do this once. The game is not signed with a paid Apple certificate.
Needs a Mac with an Apple chip (M1 or newer) and macOS 11 or newer.

$keys" > "$t/mac/READ ME.txt"
  rm -f "$to/savannah-survival-mac-$ver.zip"; ditto -c -k --norsrc "$t/mac" "$to/savannah-survival-mac-$ver.zip" )
grep -i "error\|warn" "$t/win.log" | head -5 || true; rm -rf "$t"; ls -lh "$to"/*.zip | awk '{print $5,$NF}'
