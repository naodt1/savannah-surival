#!/bin/zsh
# All people from nothing: zsh build_tools/villagers/people.sh <workdir>; then godot --headless --audio-driver Dummy --path . --script res://people/build_people.gd -- <workdir>
cd ${0:h}; P=${1:A}; mkdir -p $P; [[ $2 == quick ]] || { zsh body.sh $P; zsh clothes.sh $P }
clang++ -O3 -ffast-math -std=c++17 -march=native assemble.cpp -o $P/assemble || exit 1
a() { $P/assemble $2 $3 $P/$4.bin $P/$4_split.bin $P/$1.asm $P/$5.bin.part $P/$6.bin.part $P/g_$7.part $P/k_$7.part }
a moran 0 1 man tunic over moran; a man 0 1 man tunic over man; a elder 0 1 man tunicl shawl elder; a woman 1 1 woman wrap cape woman; a girl 2 0 child wrapg capeg girl; a boy 2 0 child tunicb none boy
python3 maps.py $P ../../people
