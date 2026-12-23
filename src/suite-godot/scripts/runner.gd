# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
class_name Runner
extends RefCounted
## Runs a program in a folder and waits for it in a thread of its own, so the
## window stays alive and a progress bar can move.  Godot's OS.execute has no
## working folder, so:
##   - Perl scripts (c2nu.pl, c2connect.pl) go through Perl itself:
##       perl -e "chdir shift ..." <folder> <script> <args...>
##     (no file on disk, the password of a login never touches the disk);
##   - other programs (VPA64, Randgen64, Randmax64) through a small batch
##     file in the user folder (Windows) or sh -c (Linux, for tests).
## The result comes back with the signal finished(code, output).

signal finished(code: int, output: String)

const TIMED_OUT := 253   ## 0.58: ended because of limit_s
const QUICK_END := 254   ## interactive program ended within 6 s (Windows)

var _thread: Thread
var running: bool = false
var started_ms: int = 0
var shown_line: String = ""        ## the command line as shown in the log
var limit_s: int = 0               ## 0.58: Perl scripts only: end the program after so many seconds (0 = never)
var _flag: String = ""             ## interactive: written after 6 s (see _work)


static func _q(s: String) -> String:
	return "\"" + s + "\""


## interactive: the program gets a console window of its own (VPA64); Godot
## would otherwise start it hidden and without a console.
func start(workdir: String, exe: String, args: PackedStringArray, hide_args_from: int = -1, interactive: bool = false) -> bool:
	if running:
		return false
	var shown := PackedStringArray([exe])
	for i in args.size():
		shown.append("***" if hide_args_from >= 0 and i >= hide_args_from else args[i])
	shown_line = "> [" + workdir + "] " + " ".join(shown)
	running = true
	started_ms = Time.get_ticks_msec()
	_flag = ""
	if interactive and OS.get_name() == "Windows":
		_flag = OS.get_user_data_dir().path_join("run-%d.ok" % Time.get_ticks_usec())
		DirAccess.remove_absolute(_flag)
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			var fl := _flag
			tree.create_timer(6.0).timeout.connect(func():
				if running:
					var ff := FileAccess.open(fl, FileAccess.WRITE)
					if ff != null:
						ff.close())
	_thread = Thread.new()
	_thread.start(_work.bind(workdir, exe, args, interactive))
	return true


func _work(workdir: String, exe: String, args: PackedStringArray, interactive: bool) -> void:
	var output: Array = []
	var code := -1
	var is_perl := exe.get_file().to_lower().begins_with("perl") and args.size() > 0 and args[0].to_lower().ends_with(".pl")
	if is_perl:
		var helper := _helper("run_in.pl", "# VPA64 Suite: run a Perl script in a folder\nchdir(shift) or die(\"no folder\\n\");\nmy $lim = shift;\nif (!$lim) { my $r = system($^X, @ARGV); exit($r == -1 ? 255 : $? >> 8); }\n# 0.58: with a time limit (1 = WNOHANG)\nmy $pid;\nif ($^O eq 'MSWin32') { $pid = system(1, $^X, @ARGV); }\nelse { $pid = fork(); if (defined $pid && !$pid) { exec($^X, @ARGV); exit 255; } }\nexit 255 unless $pid && $pid > 0;\nmy $end = time + $lim;\nwhile (1) {\n  my $w = waitpid($pid, 1);\n  exit($? >> 8) if $w == $pid;\n  exit 255 if $w == -1;\n  if (time > $end) { kill 9, $pid; waitpid($pid, 0); print \"ERROR: no answer within $lim s\\n\"; exit 253; }\n  select(undef, undef, undef, 0.05);\n}\n")
		var pargs := PackedStringArray([helper, workdir, str(limit_s)])
		pargs.append_array(args)
		code = OS.execute(exe, pargs, output, true, false)
	elif OS.get_name() == "Windows":
		var bat := OS.get_user_data_dir().path_join("run-%d.bat" % Time.get_ticks_usec())
		var line := ""
		for a in args:
			line += " " + _q(a.replace("%", "%%"))
		var text := "@echo off\r\ncd /d " + _q(workdir) + "\r\n"
		if interactive:
			# start gives a console program its own visible window; /wait
			# waits for it and hands back its exit code.  The program runs
			# from a second batch file in that window: if it ends within
			# a few seconds (e.g. a file of the game is missing), the
			# window waits for a key so its message can be read.  "A few
			# seconds" = the flag file is not there yet: start() writes it
			# after 6 s.  Such a quick end returns QUICK_END.
			var inner := bat.get_basename() + "-in.bat"
			var flag := _q(_flag.replace("/", "\\"))
			var t := "@echo off\r\ntitle " + exe.get_file().get_basename() + "\r\ncd /d " + _q(workdir) + "\r\n"
			t += _q(exe) + line + "\r\n"
			t += "set RC=%errorlevel%\r\nif not exist " + flag + " (echo.& echo " + exe.get_file() + ": %RC%& pause& exit 254)\r\n"
			t += "del " + flag + " >nul 2>&1\r\nexit %RC%\r\n"
			var fi := FileAccess.open(inner, FileAccess.WRITE)
			if fi != null:
				fi.store_string(t)
				fi.close()
			text += "start \"" + exe.get_file().get_basename() + "\" /wait cmd /c " + _q(inner.replace("/", "\\")) + "\r\n"
			text += "set RC=%errorlevel%\r\ndel " + _q(inner.replace("/", "\\")) + " >nul 2>&1\r\nexit /b %RC%\r\n"
		else:
			text += _q(exe) + line + "\r\n"
			text += "exit /b %errorlevel%\r\n"
		var f := FileAccess.open(bat, FileAccess.WRITE)
		if f != null:
			f.store_string(text)
			f.close()
			code = OS.execute("cmd.exe", PackedStringArray(["/c", bat.replace("/", "\\")]), output, true, false)
			DirAccess.remove_absolute(bat)
			if _flag != "":
				DirAccess.remove_absolute(_flag)
		else:
			output.append("cannot write " + bat)
	else:
		var helper := _helper("run_in.sh", "cd \"$1\" || exit 255\nshift\nexec \"$@\"\n")
		var sargs := PackedStringArray([helper, workdir, exe])
		sargs.append_array(args)
		code = OS.execute("/bin/sh", sargs, output, true, false)
	var text := ""
	for o in output:
		text += str(o)
	call_deferred("_done", code, text)


## a small helper script in the user folder (written once)
func _helper(name: String, text: String) -> String:
	var p := OS.get_user_data_dir().path_join(name)
	if not FileAccess.file_exists(p) or FileAccess.get_file_as_string(p) != text:
		var f := FileAccess.open(p, FileAccess.WRITE)
		if f != null:
			f.store_string(text)
			f.close()
	return p


func _done(code: int, text: String) -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	running = false
	finished.emit(code, text)


func elapsed_s() -> int:
	return int((Time.get_ticks_msec() - started_ms) / 1000)
