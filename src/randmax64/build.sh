#!/bin/sh
# Baut randmax64.exe (Windows 64 Bit, Konsolenprogramm) mit Free Pascal 3.2.2.
# Voraussetzung wie bei VPA64: fpc mit den Windows-64-Units (Paket fp-units-win-rtl o. ae.).
set -e
cd "$(dirname "$0")"
mkdir -p out
cd src && fpc -Twin64 -dRANDMAX -dRANDMAX_DOS -O2 -Xs -FE../out -FU../out -orandmax64.exe randmax.pas
