# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
extends SceneTree
## 0.56: a missing VPA64CM<n>.INI / VPA64ADDON.INI opens with VPA64's defaults
## and is created on save in the layout VPA64 writes (vpa/ini.pas ini_save).
##   godot --headless --path <project> --script res://tests/test_newfile.gd

const PKG := "/home/claude/suite_a5/"
const TMP := "/tmp/vpa_newfile_test/"

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	print("  ok    " if cond else "  FAIL  ", what)
	if not cond:
		fails += 1


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(TMP)
	var Ed = load("res://scripts/settings_editor.gd")
	for fn in [TMP + "VPA64CM3.INI", TMP + "VPA64ADDON.INI", TMP + "VPA64.INI"]:
		DirAccess.remove_absolute(fn)
		DirAccess.remove_absolute(fn + ".suite-bak")
	var ed = Ed.new()
	root.add_child(ed)
	ed.open(TMP + "VPA64CM3.INI", PKG + "help/VPA64CM.INI.cat")
	ok(ed.is_dirty(), "new CM file counts as changed")
	ok(ed.save(), "CM saved")
	var t := FileAccess.get_file_as_string(TMP + "VPA64CM3.INI")
	ok(t.begins_with("[PLANETS]\r\nP-Bovis = Yes\r\n"), "CM layout like VPA64")
	ok(t.contains("[SETUP]\r\nAccurate Pill/RGA = No\r\n"), "CM setup key off")
	ok(t.contains("S-Interd = Yes"), "CM last ship key")
	ok(not FileAccess.file_exists(TMP + "VPA64CM3.INI.suite-bak"), "no backup of a new file")
	ed.open(TMP + "VPA64ADDON.INI", PKG + "help/VPA64ADDON.INI.cat")
	ok(ed.save(), "ADDON saved")
	t = FileAccess.get_file_as_string(TMP + "VPA64ADDON.INI")
	ok(t == "[ADDON]\r\nUnity = No\r\nStarbase+ = No\r\nTeleport = No\r\nOrbiter = No\r\n[STARBASE+]\r\nMaxMoney = 0000\r\n[HOST]\r\nNU = No\r\nNU-UnlimitedFuel = No\r\nNU-UnlimitedAmmo = No\r\nNU-NoSupplies = No\r\nNU-DirectTransferAmmo = No\r\nNU-DirectTransferMC = No\r\nNU-NuIonStorms = No\r\n", "ADDON exactly like VPA64")
	ed.open(TMP + "VPA64.INI", PKG + "help/VPA64.INI.cat")
	ok(not ed.is_dirty(), "missing VPA64.INI: no template")
	print(FileAccess.get_file_as_string(TMP + "VPA64CM3.INI"))
	print("fails: ", fails)
	quit(1 if fails > 0 else 0)
