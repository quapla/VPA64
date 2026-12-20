German version: LIESMICH.txt

VPA64 Suite - window suite 0.43 (Godot 4.3)
===========================================

The same suite as vpa64suite.exe, as a window program. It reads and writes
the same VPA64SUITE.INI (single lines only) and calls the same programs
(perl + c2nu.pl/c2connect.pl, VPA64, Randgen64, Randmax64).

Building
--------
Godot 4.3 stable (godotengine.org) with the export templates. In the
project folder:

  godot --headless --path . --export-release "Windows Desktop" ../../vpa64suite-gui.exe

The .exe holds everything (embedded .pck), about 85 MB.
To try it without exporting: godot --path .  (set VPA64SUITE_DIR=<suite
folder>, otherwise the folder two levels above the project is used.)

Layout
------
scripts/lang.gd            autoload L: L.t("german","english")
scripts/suite.gd           autoload Suite: INI, games, paths, status, host time,
                           backup (ZIP), randmax.ini template
scripts/ini_doc.gd         INI read/changed line by line (like PutStr)
scripts/runner.gd          starts a program in a folder, in a thread of its own:
                           Perl scripts through run_in.pl (in the user folder),
                           other programs through a small .bat
scripts/main.gd            main window, steps, dialogs, asking planets.nu
scripts/guide_view.gd      guide (Markdown -> BBCode: markdown_bbcode.gd)
scripts/settings_editor.gd settings editor (catalog.gd, settings_file.gd),
                           catalogues help\*.cat as in the console suite
tests/                     tests (headless) and screenshots (Xvfb)

Not included yet: reading messages, statistics, catching up on missing
turns, combat simulator, deleting a game with its folder.
