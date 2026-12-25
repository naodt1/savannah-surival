#!/bin/zsh
# usage: shoot.sh name...   parse-checks, then runs the scripted tests with a hard frame limit
cd "${0:A:h}/.."
e=$(godot --headless --path . --quit-after 5 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error|ERROR: Failed" -A2 | head -30)
[[ -n $e ]] && { echo "$e"; exit 1 }
godot --path . --disable-vsync --fixed-fps 60 --quit-after 6000 -- --shots "$@" 2>&1 | grep -E "ERROR|at:|v=|fps|WARN" | sort | uniq -c | sort -rn | head -24
