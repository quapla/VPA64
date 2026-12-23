#!/bin/sh
# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
# 0.56/0.42: builds tools/c2check.exe for Win64 (Linux, mingw-w64, Perl, Python 3).
#   C2NG=/path/to/c2ng AFL=/path/to/afl BS=/path/to/accidental-build sh build.sh
# Sources: https://github.com/stefanreuther/c2ng, https://github.com/stefanreuther/afl,
#          https://github.com/stefanreuther/accidental-build (or phost.de/~stefan/cc2/)
# Tested with c2ng 1f213fc, afl 09124f8, bs 20220416, g++-mingw-w64-x86-64-posix 13.
set -e
D=$(cd "$(dirname "$0")" && pwd)
: "${C2NG:?set C2NG}" "${AFL:?set AFL}" "${BS:?set BS}"
W=$(pwd)/work
mkdir -p "$W/afl-build"
cd "$W/afl-build"
perl "$BS/Make.pl" IN="$AFL" TARGET=Win64 CXX=x86_64-w64-mingw32-g++ AR=x86_64-w64-mingw32-ar
make libafl.a
cd "$W"
C2NG="$C2NG" AFL="$AFL" AFLBUILD="$W/afl-build" OUT="$W/c2-build" python3 "$D/mkc2check.py"
x86_64-w64-mingw32-strip -o c2check.exe c2-build/c2check.exe
echo "built: $W/c2check.exe"
