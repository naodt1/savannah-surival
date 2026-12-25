#!/bin/zsh
# Builds "Savannah Survival.app" for Macs with Apple chips from the installed Godot, no export template needed.
# build_tools/make_app.sh <folder to put it in>
set -e
cd "$(dirname "$0")/.."; out="$1/Savannah Survival.app"; godot=$(readlink -f "$(which godot)")
[[ -e "$out" ]] && { echo "$out is already there"; exit 1; }
mkdir -p "$out/Contents/MacOS" "$out/Contents/Resources"
lipo "$godot" -thin arm64 -output "$out/Contents/MacOS/Savannah Survival"
godot --headless --audio-driver Dummy --path . --export-pack macOS "$out/Contents/Resources/Savannah Survival.pck" >/dev/null 2>&1
[[ -s "$out/Contents/Resources/Savannah Survival.pck" ]]
set_=$(mktemp -d)/icon.iconset; mkdir "$set_"
for n in 16 32 128 256 512; do sips -z $n $n logo/icon.png --out "$set_/icon_${n}x$n.png" >/dev/null; sips -z $((n*2)) $((n*2)) logo/icon.png --out "$set_/icon_${n}x$n@2x.png" >/dev/null; done
iconutil -c icns "$set_" -o "$out/Contents/Resources/icon.icns"
cat > "$out/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Savannah Survival</string>
<key>CFBundleDisplayName</key><string>Savannah Survival</string>
<key>CFBundleExecutable</key><string>Savannah Survival</string>
<key>CFBundleIdentifier</key><string>com.gomobi.savannahsurvival</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2.0.0</string>
<key>CFBundleVersion</key><string>2.0.0</string>
<key>NSHumanReadableCopyright</key><string>Gomobi Productions. Made with Godot Engine (MIT licence).</string>
<key>LSApplicationCategoryType</key><string>public.app-category.simulation-games</string>
<key>LSMinimumSystemVersion</key><string>11.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>GCSupportsGameMode</key><true/>
</dict></plist>
P
codesign --force --sign - "$out" 2>/dev/null; codesign --verify --strict "$out" && echo "built: $out"
