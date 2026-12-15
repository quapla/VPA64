#!/bin/sh
# Richtet die Entwicklungsumgebung ein (Ubuntu 24.04, auch unter WSL2 auf Windows).
# Aufruf:  sudo ./setup-ubuntu.sh
set -e
apt-get update
# Free Pascal 3.2.2 mit den Units fuer das Ziel Windows 64 Bit
apt-get install -y --no-install-recommends \
  fp-compiler fp-units-rtl fp-units-base fp-units-fcl fp-units-gfx fp-units-multimedia \
  fp-units-win-rtl fp-units-win-base fp-units-win-fcl fp-units-win-gfx \
  binutils-mingw-w64-x86-64 python3
# nur fuer die automatischen Tests (Programm unter Wine in einem unsichtbaren Bildschirm):
apt-get install -y --no-install-recommends wine wine64 xvfb xdotool imagemagick
# zum Nachlesen der Free-Pascal-Quellen (ptcgraph, ptccrt), optional:
# apt-get install -y fpc-source-3.2.2
fpc -iV
