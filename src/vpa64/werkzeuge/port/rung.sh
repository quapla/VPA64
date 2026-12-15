#!/bin/bash
# usage: rung.sh <gamedir> <player> <seconds> [keyscript]   (run dir: w32/rung, game copy: rung/G)
cd /home/claude/w32 && rm -rf rung && mkdir rung && cp build/out/vpa.exe rung/ && U=/home/claude/up/src/VPA && cp $U/VPA.MSG $U/VPA.HLP $U/DISTTABL.DAT $U/EXAMPLES/VPA.INI rung/ && cp -r "$1" rung/G && rm -f rung/G/c2rst.txt rung/G/c2nu.ini rung/G/c2nu.bak rung/G/c2trn.txt && cp /home/claude/up/res/RESOURCE.PLN rung/
cd rung && export WINEDEBUG=-all XDG_RUNTIME_DIR=/run/user/0; mkdir -p /run/user/0
P=$2; S=$3; K=$4
xvfb-run -a -s "-screen 0 1280x800x24" bash -c "wineconsole cmd /c \"vpa.exe $P G & echo EXIT=%errorlevel% > exit.txt & pause\" > wine.out 2>&1 & sleep $S; [ -n \"$K\" ] && source $K; import -window root shot.png; wineserver -k; wait"
