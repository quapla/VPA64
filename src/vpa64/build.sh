#!/bin/sh
# Baut vpa64.exe (Windows 64 Bit) aus dem Ordner src.   Aufruf:  ./build.sh
# Ergebnis: out/vpa64.exe
#
# Drei Schritte, weil VPA sich auf die Speicheranordnung von Turbo Pascal
# verlaesst: globale Variablen und typisierte Konstanten muessen in der
# Reihenfolge ihrer Deklaration lueckenlos hintereinander liegen. Der eingebaute
# Assembler von Free Pascal legt jede einzeln in einen eigenen, ausgerichteten
# Abschnitt. Deshalb: (1) nach Assemblertext uebersetzen, (2) die typisierten
# Konstanten in einen Abschnitt zusammenlegen und mit GNU as assemblieren,
# (3) linken.
set -e
cd "$(dirname "$0")"
AS=x86_64-w64-mingw32-as
OPT="-Twin64 -Mtp -O1 -gl -Aas -XPx86_64-w64-mingw32- -Fusrc/vpa -Fusrc/unit -Fusrc/cc -Fusrc/vhlp -Fisrc/vpa -Fisrc/cc -FEout -FUout -Se200 -vewn-"
rm -rf out && mkdir out
fpc $OPT -al "$@" src/vpa/vpa.pas 2>&1 | grep -v "^Free Pascal\|^Copyright\|^Target OS\|Assembling\|Ignoring changed section" || true
[ -f out/vpa.exe ] || { echo "Uebersetzung fehlgeschlagen"; exit 1; }
rm -f out/vpa.exe
for s in out/*.s; do
  sed -i -E 's/^\.section \.data\.n_TC_[^,]*,"d"/.section .data,"d"/' "$s"
  $AS -o "${s%.s}.o" "$s" 2>&1 | grep -v "Ignoring changed section\|Assembler messages" || true
done
fpc $OPT "$@" src/vpa/vpa.pas 2>&1 | grep -i "^Linking\|error\|fatal" | grep -v "returned an error" || true
[ -f out/vpa.exe ] || { echo "Linken fehlgeschlagen"; exit 1; }
mv out/vpa.exe out/vpa64.exe
ls -l out/vpa64.exe
