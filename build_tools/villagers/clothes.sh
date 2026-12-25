#!/bin/zsh
# All garments, draped one over the other, then the things worn. Work files go to $1 (bodies are not needed).
cd ${0:h}; P=$1; for x in cloth gear; do clang++ -O3 -ffast-math -std=c++17 -march=native $x.cpp -o $P/$x || exit 1; done
c() { $P/cloth $1 $2 $P/$3.bin ${@:4} 2>/dev/null }; g() { $P/gear $1 $2 $3 $P/g_$1.part $P/k_$1.part ${@:4} }
c tunic 0 tunic; c over 0 over $P/tunic.bin; c tunic_long 0 tunicl; c shawl 0 shawl $P/tunicl.bin; c wrap 1 wrap; c cape 1 cape $P/wrap.bin; c tunic 2 tunicb; c wrap 2 wrapg; c cape 2 capeg $P/wrapg.bin
g moran 0 1 $P/tunic.bin $P/over.bin; g man 0 1 $P/tunic.bin $P/over.bin; g elder 0 1 $P/tunicl.bin $P/shawl.bin; g woman 1 1 $P/wrap.bin $P/cape.bin; g girl 2 0 $P/wrapg.bin $P/capeg.bin; g boy 2 0 $P/tunicb.bin
