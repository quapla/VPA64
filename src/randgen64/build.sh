#!/bin/sh
# builds randgen64.exe (Free Pascal 3.2.2 with the win64 units)
set -e
cd "$(dirname "$0")"
mkdir -p out
fpc -Twin64 -O2 -Xs -FEout -FUout -orandgen64.exe randgen64.pas
