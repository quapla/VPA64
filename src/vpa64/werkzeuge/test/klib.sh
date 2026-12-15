# helper functions for the test key scripts (run inside xvfb)
start_gfx() {  # answer the console prompts and move the graphics window aside
  xdotool key y; sleep 6; xdotool key space; sleep 8
  GW=$(xdotool search --onlyvisible --name 'vpa.exe' | head -1)
  xdotool windowmove $GW 600 0; sleep 1; xdotool windowfocus $GW 2>/dev/null; sleep 1
}
shot() { import -window root -crop 640x480+600+0 +repage $1.png; }
key() { for k in "$@"; do xdotool key --window $GW $k 2>/dev/null || xdotool key $k; sleep 0.4; done; sleep 1.2; }
click() { xdotool mousemove $((600+$1)) $2; sleep 0.3; xdotool click ${3:-1}; sleep 1.2; }
alive() { xdotool getwindowname $GW >/dev/null 2>&1; }
# try KEY NAME : press key, screenshot; on crash take a root screenshot and stop
try() { key $1; if alive; then shot $2; key Escape; key Escape; else import -window root crash_$2.png; echo "CRASH after $1" >> crash.txt; return 1; fi; }
start2() {  # second start: no unpack question; press space until the graphics window is there
  for n in 1 2 3 4 5 6; do GW=$(xdotool search --onlyvisible --name 'vpa.exe' | head -1); [ -n "$GW" ] && break; sleep 2; xdotool key space; done
  [ -z "$GW" ] && { import -window root nostart.png; echo NOSTART >> crash.txt; return 1; }
  sleep 3; xdotool windowmove $GW 600 0; sleep 1; xdotool windowfocus $GW 2>/dev/null; sleep 1
}
