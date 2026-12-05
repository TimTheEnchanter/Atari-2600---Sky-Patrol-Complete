#!/bin/bash
# usage: stella_shots.sh rom outprefix  -- RESET, burn ~3s, then screenshot every 1.5s
ROM=$1; OUT=$2; export DISPLAY=:99 SDL_AUDIODRIVER=dummy
pgrep -x Xvfb >/dev/null || { Xvfb :99 -screen 0 1024x768x24 >/dev/null 2>&1 & sleep 2; }
pkill -x stella; sleep 1
stella -fullscreen 0 -tia.zoom 2 "$ROM" >/dev/null 2>&1 &
sleep 4
W=$(xdotool search --name Stella | head -1); xdotool windowactivate --sync $W 2>/dev/null; xdotool windowfocus $W
xdotool keydown --window $W F2; sleep 0.3; xdotool keyup --window $W F2; sleep 1
xdotool keydown --window $W Up; sleep ${3:-2.5}; xdotool keyup --window $W Up
for i in $(seq -w 1 ${4:-16}); do sleep 1.5; import -window root ${OUT}_$i.png; done
