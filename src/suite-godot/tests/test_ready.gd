# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
extends SceneTree
## 0.59: a turn that is done on planets.nu stays done after the next upload.
## Makes its own suite folder with a c2nu.pl that only plays the server
## (file "ready" in the game folder = done, an upload takes the mark away):
##   VPA64SUITE_DIR=/tmp/vpa_ready_test/ godot --headless --path <project> --script res://tests/test_ready.gd

const DIR := "/tmp/vpa_ready_test/"
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	print("  ok    " if cond else "  FAIL  ", what)
	if not cond:
		fails += 1


func put(fn: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute((DIR + fn).get_base_dir())
	var f := FileAccess.open(DIR + fn, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _run() -> void:
	put("c2nu.pl", """my $c = $ARGV[0]; open(L, '>>calls.txt'); print L "$c\\n"; close L;
if ($c eq 'info') { if (-e 'down') { print "ERROR: HTTP status 500\\n"; exit 7 }
  print "info.turn=16\\ninfo.timetohost=1 T\\ninfo.ready.3=1\\ninfo.ready.8=", (-e 'ready' ? 1 : 0), "\\ninfo.ready.18=1\\n"; }
if ($c eq 'maketurn') { unlink 'ready'; print "++ Upload succeeded ++\\n"; }
if ($c eq 'ready') { open(F, '>ready'); close F; print "++ Success ++\\n"; }
""")
	var names := ["browser", "refetched", "open", "newturn", "changed", "down"]
	var status := ["gespielt", "geholt", "gespielt", "geholt", "geaendert", "gespielt"]
	var ini := "[Global]\nPerl=/usr/bin/perl\nC2nu=c2nu.pl\nGamesDir=games\nLanguage=DE\nCount=6\n"
	for i in 6:
		ini += "\n[Game%d]\nTitle=%s\nDir=%s\nHost=NU\nHostId=%d\nPlayer=8\nStatus=%s\n" % [i + 1, names[i], names[i], i + 1, status[i]]
		DirAccess.make_dir_recursive_absolute(DIR + "games/" + names[i])
		for old in ["ready", "calls.txt", "down"]:
			DirAccess.remove_absolute(DIR + "games/" + names[i] + "/" + old)
		put("games/" + names[i] + "/c2nu.ini", "")
		put("games/" + names[i] + "/VPA64CHAT.SEEN", "1")
		put("games/" + names[i] + "/VPA64NU.INI", "[GAME]\nTurn = %d\n" % (15 if names[i] == "newturn" else 16))
		if names[i] != "open" and names[i] != "down":
			put("games/" + names[i] + "/ready", "")
	put("games/down/down", "")
	put("VPA64SUITE.INI", ini)
	var suite = root.get_node("Suite")
	suite.reload()
	suite.auto_check_min = 0
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	var g: Array = suite.games
	ok(g.size() == 6, "6 games read (%d)" % g.size())
	# upload without any question before: the suite asks by itself
	await main.do_upload(g[0])
	ok(g[0]["status"] == "fertig" and FileAccess.file_exists(DIR + "games/browser/ready"), "done in the browser: done after the upload (%s)" % g[0]["status"])
	ok(FileAccess.get_file_as_string(DIR + "games/browser/calls.txt") == "info\nmaketurn\nready\n", "asked, uploaded, marked again")
	await main.do_upload(g[0])
	ok(g[0]["status"] == "fertig" and FileAccess.file_exists(DIR + "games/browser/ready"), "and after one more upload")
	await main.do_upload(g[2])
	ok(g[2]["status"] == "gespielt" and not FileAccess.file_exists(DIR + "games/open/ready"), "not done before: not marked (%s)" % g[2]["status"])
	await main.do_upload(g[5])
	ok(g[5]["status"] == "gespielt", "no answer: uploaded, nothing marked (%s)" % g[5]["status"])
	# the regular question
	main._ask_now()
	while main.checking:
		await process_frame
	ok(g[1]["status"] == "fertig", "fetched again, done on the server: shown as done (%s)" % g[1]["status"])
	ok(g[3]["status"] == "geholt", "the mark of another turn does not count (%s)" % g[3]["status"])
	ok(g[4]["status"] == "geaendert-fertig", "changed here: changed, was done (%s)" % g[4]["status"])
	ok(g[2]["status"] == "gespielt", "the open game stays (%s)" % g[2]["status"])
	print("fails: ", fails)
	quit(fails)
