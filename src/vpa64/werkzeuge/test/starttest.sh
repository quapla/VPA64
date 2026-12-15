#!/bin/bash
# Startet out/vpa64.exe unter Wine in einem unsichtbaren Bildschirm und macht ein Bildschirmfoto.
# Aufruf:  werkzeuge/test/starttest.sh <Spielernummer> <Spielverzeichnis> [Sekunden]
# Das Spielverzeichnis wird nach testlauf/ kopiert; das Original bleibt unberuehrt.
# In testlauf/ muss RESOURCE.PLN liegen (aus dem VGA-Planets-Verzeichnis); fehlt sie,
# wird eine Platzhalterdatei angelegt (Schiffsbilder werden ohnehin noch nicht gezeichnet).
set -e
cd "$(dirname "$0")/../.."
P=$1; G=$2; S=${3:-20}
[ -n "$P" ] && [ -d "$G" ] || { echo "Aufruf: $0 <Spieler> <Spielverzeichnis> [Sekunden]"; exit 1; }
rm -rf testlauf && mkdir testlauf && cp out/vpa64.exe laufzeit/VPA64.MSG laufzeit/VPA64.HLP laufzeit/DISTTABL.DAT laufzeit/VPA64.INI testlauf/
cp -r "$G" testlauf/spiel
[ -f RESOURCE.PLN ] && cp RESOURCE.PLN testlauf/ || head -c 2048 /dev/zero | tr '\0' 'x' > testlauf/RESOURCE.PLN
mkdir -p /run/user/$(id -u) 2>/dev/null || true
cd testlauf && export WINEDEBUG=-all XDG_RUNTIME_DIR=/run/user/$(id -u)
xvfb-run -a -s "-screen 0 1280x800x24" bash -c "wineconsole cmd /c \"vpa64.exe $P spiel & echo EXIT=%errorlevel% > exit.txt & pause\" > wine.out 2>&1 & sleep $S; import -window root bildschirm.png; wineserver -k; wait"
echo "Bildschirmfoto: testlauf/bildschirm.png"; cat exit.txt 2>/dev/null || echo "(Programm lief beim Foto noch)"
