source /home/claude/w32/port/klib.sh
# wait for the graphics window without pressing keys; on failure keep the console picture
waitgfx() { for n in $(seq 1 ${1:-15}); do GW=$(xdotool search --onlyvisible --name 'vpa.exe' | head -1); [ -n "$GW" ] && break; sleep 2; done
  [ -z "$GW" ] && { import -window root nostart.png; echo NOSTART >> crash.txt; return 1; }
  sleep 3; xdotool windowmove $GW 600 0; sleep 1; xdotool windowfocus $GW 2>/dev/null; sleep 1; }
# step KEY NAME: press, check alive, screenshot (console picture on death)
step() { key $1; if alive; then shot $2; else import -window root dead_$2.png; echo "DEAD after $1 ($2)" >> crash.txt; return 1; fi; }
