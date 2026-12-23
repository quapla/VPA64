# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
extends SceneTree
## 0.56: the turn check before an upload (main.gd check_turn) and the start
## watch of VPA64 (main.gd _start_watch).  Needs a suite folder with
## tools/c2check (on Linux a wrapper that runs tools/c2check.exe with Wine)
## and the games of the INI (Game1 = a good turn, Game2 = a broken TRN):
##   VPA64SUITE_DIR=/tmp/sx/ godot --headless --path <project> --script res://tests/test_check_turn.gd

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	print("  ok    " if cond else "  FAIL  ", what)
	if not cond:
		fails += 1


func _answer(yes: bool) -> void:
	for i in 600:
		await process_frame
		for c in root.get_child(root.get_child_count() - 1).get_children():
			if c is ConfirmationDialog and c.visible:
				if yes:
					c.confirmed.emit()
				else:
					c.canceled.emit()
				return


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	var suite = root.get_node("Suite")
	var g1: Dictionary = suite.games[0]
	var g2: Dictionary = suite.games[1]
	ok(await main.check_turn(g1), "good turn passes")
	ok(main.log_view.get_parsed_text().contains("Turn check: no errors found") or main.log_view.get_parsed_text().contains("Zugprüfung: keine Fehler"), "good turn reported")
	_answer(false)
	ok(not await main.check_turn(g2), "broken turn + Cancel = no upload")
	_answer(true)
	ok(await main.check_turn(g2), "broken turn + Upload anyway = upload")
	# start watch: no output for 10 s -> note, then output -> time
	var con := "/tmp/a5_watch_con.log"
	var slog := "/tmp/a5_watch_start.log"
	DirAccess.remove_absolute(con)
	DirAccess.remove_absolute(slog)
	var w := {"t0": Time.get_ticks_msec() - 11000, "created": -1.0, "first": -1.0, "warned": false}
	main._start_watch(con, slog, w)
	ok(bool(w["warned"]), "note after 10 s without output")
	var f := FileAccess.open(slog, FileAccess.WRITE)
	f.store_string("0.00 s  start\n")
	f.close()
	w["t0"] = Time.get_ticks_msec() - 12000
	main._start_watch(con, slog, w)
	ok(float(w["first"]) >= 11.0, "first output measured")
	var t: String = main.log_view.get_parsed_text()
	ok(t.contains("12 s"), "time shown")
	print(t)
	print("fails: ", fails)
	quit(1 if fails > 0 else 0)
