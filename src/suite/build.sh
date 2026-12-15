#!/bin/sh
# Baut vpa64suite.exe (Windows 64 Bit) mit Free Pascal 3.2.2
set -e
cd "$(dirname "$0")"
mkdir -p out
fpc -Twin64 -O2 -Xs -FEout -FUout vpa64suite.pas
