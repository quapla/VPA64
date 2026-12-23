# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
extends SceneTree
## 0.57: the help list - defaults, migration of older lists, saving.
##   godot --headless --path <project> --script res://tests/test_helps.gd

const TMP := "/tmp/vpa_helps_test/"

var fails := 0
var S


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	print("  ok    " if cond else "  FAIL  ", what)
	if not cond:
		fails += 1


func _ini(text: String) -> void:
	var f := FileAccess.open(TMP + "VPA64SUITE.INI", FileAccess.WRITE)
	f.store_string(text.replace("\n", "\r\n"))
	f.close()


func _text() -> String:
	return FileAccess.get_file_as_string(TMP + "VPA64SUITE.INI").replace("\r\n", "\n")


func _titles(l: Array) -> Array:
	return l.map(func(h): return h["title"])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(TMP + "vpa64")
	DirAccess.remove_absolute(TMP + "vpa64/VPAHELP.INI")
	S = root.get_node("Suite")
	S.base_dir = TMP
	S.vpa64 = "vpa64\\vpa64.exe"
	var defs: Array = S.HELP_DEFAULTS.map(func(d): return d[0])

	var t0 := "[Global]\nLanguage=DE\nCount=0\n"
	_ini(t0)
	var l: Array = S.helps()
	ok(_titles(l) == defs and l.size() == 6, "no [Helps]: the six defaults in order")
	ok(l[0]["path"] == "https://planets.nu/#/howtoplay", "address with # complete")
	ok(_text() == t0, "reading does not write")

	var f := FileAccess.open(TMP + "vpa64/VPAHELP.INI", FileAccess.WRITE)
	f.store_string("[HELP1]\r\nHelp\\Teleport.txt = No\r\n[HELP2]\r\nmeine.txt = No\r\n[HELP3]\r\nEmpty = No\r\n")
	f.close()
	ok(_titles(S.helps()) == defs + ["meine.txt"], "VPAHELP.INI: only the entry of the user is taken over")
	ok(_text() == t0, "still nothing written")
	DirAccess.remove_absolute(TMP + "vpa64/VPAHELP.INI")

	_ini("[Helps]\n; Bemerkung\nCount=5\nHelp1=Teleport.txt|vpa64\\Help\\Teleport.txt\nHelp2=Mein Teleport|vpa64\\Help\\Teleport.txt\nHelp3=index.htm|vpa64\\Help\\Help\\index.htm\nHelp4=Teleport|vpa64\\Help\\Teleport.txt\nHelp5=FC|https://www.donovansvgap.com/help/friendlycodes.htm\n\n" + t0)
	l = S.helps()
	ok(_titles(l) == defs + ["Mein Teleport"], "old defaults gone, changed entry stays, no address twice")

	l.remove_at(1)
	l.append({"title": "A|B", "path": "https://planets.nu/#/activity/7745754?a=b"})
	ok(S.save_helps(l), "saved")
	var l2: Array = S.helps()
	ok(l2.size() == 7 and not _titles(l2).has(defs[1]), "a deleted default stays deleted")
	ok(l2[6]["title"] == "A/B" and l2[6]["path"] == "https://planets.nu/#/activity/7745754?a=b", "address with # ? = survives, | in the name replaced")
	ok(_text().find("; Bemerkung") >= 0 and _text().find("Language=DE") >= 0, "other lines stay")
	S.save_helps([l2[0]])
	ok(S.helps().size() == 1 and _text().find("Help2=") < 0, "shorter list: the lines above Count are gone")
	S.save_helps([])
	ok(S.helps().is_empty(), "empty list stays empty")

	ok(S.help_store_target(TMP + "a/b.txt") == "a\\b.txt", "file in the suite folder is stored relative")
	ok(S.help_store_target(" https://planets.nu/#/x ") == "https://planets.nu/#/x", "web address unchanged")
	print("fails: ", fails)
	quit(1 if fails > 0 else 0)
