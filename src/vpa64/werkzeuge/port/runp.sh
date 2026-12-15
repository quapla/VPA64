#!/bin/bash
# usage: runp.sh <exe> <rundir> <seconds> <keyscript>   PHost test game, player 4
cd /home/claude/w32 && rm -rf $2 && mkdir -p $2/game && cp $1 $2/vpa.exe && U=/home/claude/up/src/VPA && cp $U/VPA.MSG $U/VPA.HLP $U/DISTTABL.DAT $U/EXAMPLES/VPA.INI $U/vpa/litt_vpa.chr $2/ && cp /home/claude/up/game/* testdata/* $2/game/ && head -c 2048 /dev/zero | tr "\0" "x" > $2/RESOURCE.PLN
cd $2 && export WINEDEBUG=-all XDG_RUNTIME_DIR=/run/user/0
S=$3; K=$4
xvfb-run -a -s "-screen 0 1280x800x24" bash -c "wineconsole cmd /c \"vpa.exe 4 game & echo EXIT=%errorlevel% > exit.txt & pause\" > wine.out 2>&1 & sleep $S; [ -n \"$K\" ] && source $K; import -window root shot.png; wineserver -k; wait"
