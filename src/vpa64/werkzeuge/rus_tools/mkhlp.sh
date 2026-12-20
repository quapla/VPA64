#!/bin/bash
# build help/VPA64_RUS.HLP from help/vpa_rus.hhh with vhlpmake (wine)
export WINEPREFIX=/root/.wine WINEDEBUG=-all
W=/home/claude/w32; T=$(mktemp -d); cp /tmp/hb/vhlpmake.exe $W/help/vpa_rus.hhh $T/ && cd $T && timeout 120 xvfb-run -a wine vhlpmake.exe vpa_rus.hhh >/dev/null 2>&1; cp $T/vpa_rus.hlp $W/help/VPA64_RUS.HLP && ls -la $W/help/VPA64_RUS.HLP; rm -rf $T
