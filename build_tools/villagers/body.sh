#!/bin/zsh
# The three bodies: mesh, skin map, relief. Work files go to $1.
cd ${0:h}; P=$1; for x in mesh bake; do clang++ -O3 -ffast-math -std=c++17 -march=native $x.cpp -o $P/$x || exit 1; done
for q in "0 1 7600 man 2048" "1 1 7600 woman 2048" "2 0 6800 child 2048"; do a=(${=q}); $P/mesh $a[1] $a[2] $a[3] $P/$a[4].bin 2>/dev/null; /Applications/Blender.app/Contents/MacOS/Blender -b -P uv.py -- $P/$a[4].bin $P/$a[4].uv 2>&1 | grep USED; $P/bake $a[1] $a[2] $P/$a[4].bin $P/$a[4].uv $a[5] $P/$a[4]_split.bin $P/$a[4]_a.raw $P/$a[4]_n.raw; done
