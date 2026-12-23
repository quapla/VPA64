# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
extends SceneTree
## 0.58: the question for new turns (main.gd _check_all) with a c2nu.pl that
## answers, hangs or fails.  Makes its own suite folder; nothing goes to a server:
##   VPA64SUITE_DIR=/tmp/vpa_check_test/ godot --headless --path <project> --script res://tests/test_server_check.gd

const DIR := "/tmp/vpa_check_test/"
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	print("  ok    " if cond else "  FAIL  ", what)
	if not cond:
		fails += 1


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	var suite = root.get_node("Suite")
	suite.auto_check_min = 0
	root.add_child(main)
	for i in 5:
		await process_frame
	ok(suite.games.size() == 5, "5 games read (%d)" % suite.games.size())
	# the limit is a constant (40 s): the hanging script is asked with a short one through the runner
	var r := Runner.new()
	r.limit_s = 2
	var t0 := Time.get_ticks_msec()
	r.start(DIR + "games/hang", suite.exe_path(suite.perl), PackedStringArray([suite.abs_path(suite.c2nu), "info", "2", "--brief"]))
	var res: Array = await r.finished
	ok(res[0] == Runner.TIMED_OUT and Time.get_ticks_msec() - t0 < 6000, "a hanging script is ended (code %d, %d ms)" % [res[0], Time.get_ticks_msec() - t0])
	r.limit_s = 0
	r.start(DIR + "games/fail", suite.exe_path(suite.perl), PackedStringArray([suite.abs_path(suite.c2nu), "info", "3", "--brief"]))
	res = await r.finished
	ok(res[0] == 7, "exit code without a limit (%d)" % res[0])
	main.playing = true
	main.busy = true
	main._ask_now()
	ok(main.checking, "asks while VPA64 runs")
	while main.checking:
		await process_frame
	var g: Array = suite.games
	ok(suite.new_turn_there(g[0]), "new turn seen in game 1")
	ok(str(suite.srv_err.get(g[1]["n"], "")).contains("55"), "game 2: no answer: " + str(suite.srv_err.get(g[1]["n"], "")))
	ok(suite.srv_err.get(g[2]["n"], "") == "ERROR: HTTP status 500", "game 3: reason: " + str(suite.srv_err.get(g[2]["n"], "")))
	ok(main._err_logged.get(g[3]["n"], "") != "", "game 4: not logged in: " + str(main._err_logged.get(g[3]["n"], "")))
	ok(suite.new_turn_there(g[4]), "game 5 after the failed ones is asked too")
	print(main.check_label.text)
	main.playing = false
	main.busy = false
	main._ask_now()
	await create_timer(0.3).timeout
	t0 = Time.get_ticks_msec()
	await main.run(DIR, suite.exe_path(suite.perl), [suite.abs_path(suite.c2nu), "info", "1", "--brief"], "x")
	ok(not main.checking and main.last_check_unix < 0.0, "a step waits for the check and the check is due again (%d ms)" % (Time.get_ticks_msec() - t0))
	print("fails: ", fails)
	quit(fails)
