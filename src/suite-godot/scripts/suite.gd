# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
extends Node
## The suite's data: VPA64SUITE.INI, the games and the paths - the same file
## and the same meaning as in the console suite, so both can be used side by
## side.  The status values stay German in the file (neu, geholt, gespielt,
## fertig, geaendert ...); status_text() translates them for the screen.

const INI_NAME := "VPA64SUITE.INI"

var base_dir: String = ""          ## the folder of the suite (with a / at the end)
var ini := IniDoc.new()

# [Global]
var perl := "perl.exe"
var c2nu := "c2nu\\c2nu.pl"
var c2connect := "c2nu\\c2connect.pl"
var vpa64 := "vpa64\\vpa64.exe"
var editor := "notepad.exe"
var games_dir := "games"
var vpa_options := "/FI"
var backup_before_fetch := true
var backup_key_files := true
var old_games_dir := ""                ## 0.52: OldGamesDir= - where "archive" puts the final ZIP
var auto_check_min := 10
var gui_font := 17
var help_viewer := ""               ## 0.53: HelpViewer= - program for the help files ("" = Windows default)
var first_start := false

var games: Array = []              ## Array of Dictionary, index 0 = [Game1]

# what planets.nu said, by game number (1-based)
var srv_turn: Dictionary = {}
var srv_msg: Dictionary = {}
var srv_text: Dictionary = {}
var srv_err: Dictionary = {}      ## 0.58: game number -> why the last server check failed


func _ready() -> void:
	if OS.has_feature("editor") or OS.get_environment("VPA64SUITE_DIR") != "":
		base_dir = OS.get_environment("VPA64SUITE_DIR")
		if base_dir == "":
			base_dir = ProjectSettings.globalize_path("res://").path_join("../../")
	else:
		base_dir = OS.get_executable_path().get_base_dir()
	base_dir = base_dir.replace("\\", "/")
	if not base_dir.ends_with("/"):
		base_dir += "/"
	load_all()


func ini_path() -> String:
	return base_dir + INI_NAME


func load_all() -> void:
	first_start = false
	if not FileAccess.file_exists(ini_path()):
		first_start = true
	else:
		ini.load_file(ini_path())
		if ini.get_value("Global", "Language", "") == "":
			first_start = true
	_read_global()
	_read_games()


## the first start: the language chosen, the INI made from the template
func create_ini(lang: String) -> void:
	L.set_lang(lang)
	if not FileAccess.file_exists(ini_path()):
		var tpl := base_dir + INI_NAME + (".example" if lang == "EN" else ".beispiel")
		if not FileAccess.file_exists(tpl):
			tpl = base_dir + INI_NAME + ".beispiel"
		if FileAccess.file_exists(tpl):
			DirAccess.copy_absolute(tpl, ini_path())
		else:
			var f := FileAccess.open(ini_path(), FileAccess.WRITE)
			if f != null:
				f.store_string("[Global]\r\nCount=0\r\n")
				f.close()
	ini.load_file(ini_path())
	ini.put("Global", "Language", lang)
	first_start = false
	_read_global()
	_read_games()


func _read_global() -> void:
	perl = ini.get_value("Global", "Perl", "perl.exe")
	c2nu = ini.get_value("Global", "C2nu", "c2nu\\c2nu.pl")
	c2connect = ini.get_value("Global", "C2connect", "c2nu\\c2connect.pl")
	vpa64 = ini.get_value("Global", "Vpa64", "vpa64\\vpa64.exe")
	editor = ini.get_value("Global", "Editor", "notepad.exe")
	games_dir = ini.get_value("Global", "GamesDir", "games")
	vpa_options = ini.get_value("Global", "VpaOptions", "/FI")
	backup_before_fetch = ini.get_bool("Global", "BackupBeforeFetch", true)
	backup_key_files = ini.get_bool("Global", "BackupKeyFiles", true)
	old_games_dir = ini.get_value("Global", "OldGamesDir", "")
	auto_check_min = ini.get_int("Global", "AutoCheckMinutes", 10)
	if auto_check_min > 0 and auto_check_min < 2:
		auto_check_min = 2
	gui_font = clampi(ini.get_int("Global", "GuiFontSize", 17), 11, 40)
	help_viewer = ini.get_value("Global", "HelpViewer", "")
	var lang := ini.get_value("Global", "Language", "DE").to_upper()
	L.set_lang("EN" if lang == "EN" else "DE")


func _read_games() -> void:
	games.clear()
	var count := ini.get_int("Global", "Count", 0)
	for n in range(1, count + 1):
		var s := "Game%d" % n
		var g := {
			"n": n,
			"dir": ini.get_value(s, "Dir", ""),
			"host": ini.get_value(s, "Host", "NU").to_upper(),
			"hostid": ini.get_value(s, "HostId", ""),
			"player": ini.get_int(s, "Player", 1),
			"host_days": ini.get_value(s, "HostDays", ""),
			"host_time": ini.get_value(s, "HostTime", ""),
			"status": ini.get_value(s, "Status", "neu"),
			"inbox": ini.get_value(s, "Inbox", ""),
			"rst_file": ini.get_value(s, "RstFile", ""),
			"outbox": ini.get_value(s, "Outbox", ""),
			"next_host_at": ini.get_value(s, "NextHost", ""),
		}
		g["title"] = ini.get_value(s, "Title", g["dir"])
		games.append(g)


func reload() -> void:
	ini.load_file(ini_path())
	_read_global()
	_read_games()


# ------------------------------------------------------------------ paths

func abs_path(p: String) -> String:
	if p == "":
		return ""
	p = p.replace("\\", "/")
	if (p.length() > 1 and p[1] == ":") or p.begins_with("/"):
		return p
	return base_dir + p


## a program: with a path as abs_path; a bare name next to the suite, then
## the Perl that comes with the suite, then the search path
func exe_path(p: String) -> String:
	if p.find("\\") >= 0 or p.find("/") >= 0 or p.find(":") >= 0:
		return abs_path(p)
	if FileAccess.file_exists(base_dir + p):
		return base_dir + p
	if p.to_lower() == "perl.exe" or p.to_lower() == "perl":
		for c in ["perl/perl/bin/perl.exe", "perl/bin/perl.exe"]:
			if FileAccess.file_exists(base_dir + c):
				return base_dir + c
	return p


func game_path(g: Dictionary) -> String:
	var d: String = g["dir"].replace("\\", "/")
	if (d.length() > 1 and d[1] == ":") or d.begins_with("/"):
		return d
	return abs_path(games_dir).path_join(d)


func section(g: Dictionary) -> String:
	return "Game%d" % g["n"]


func set_status(g: Dictionary, st: String) -> void:
	g["status"] = st
	ini.put(section(g), "Status", st)


func status_text(st: String) -> String:
	var de := {"neu": "neu", "uebernommen": "übernommen", "geholt": "geholt", "gespielt": "gespielt",
		"gesendet": "gesendet", "ueberarbeitet": "überarbeitet", "hostlauf": "Hostlauf", "fertig": "fertig",
		"geaendert": "geändert", "geaendert-fertig": "geändert, war fertig"}
	var en := {"neu": "new", "uebernommen": "imported", "geholt": "fetched", "gespielt": "played",
		"gesendet": "sent", "ueberarbeitet": "revised", "hostlauf": "host run", "fertig": "done",
		"geaendert": "changed", "geaendert-fertig": "changed, was done"}
	var m: Dictionary = en if L.is_en() else de
	return m.get(st, st)


func was_ready(g: Dictionary) -> bool:
	return g["status"] in ["fertig", "hostlauf", "geaendert-fertig"]


## 0.59: "info --brief" also says which players are marked done.  When the own
## turn lies on planets.nu as done, it counts as done here too - also when it
## was marked in the browser or fetched again since.  Never the other way
## round.  True = the server has the turn of this folder as done.
func sync_ready(g: Dictionary, info: String) -> bool:
	var turn := 0
	var ready := false
	var mine := "info.ready.%d=" % int(g["player"])
	for line in info.split("\n"):
		line = line.strip_edges()
		if line.begins_with("info.turn="):
			turn = int(line.substr(10))
		elif line.begins_with(mine):
			ready = line.substr(mine.length()) == "1"
	if not ready or turn <= 0 or turn != local_turn(g):
		return false
	if not was_ready(g):
		set_status(g, "geaendert-fertig" if g["status"] == "geaendert" else "fertig")
	return true


## a value of VPA64NU.INI ([GAME] section), written by c2nu.pl
func nu_value(g: Dictionary, key: String, def: String = "") -> String:
	var fn := game_path(g).path_join("VPA64NU.INI")
	if not FileAccess.file_exists(fn):
		return def
	var f := FileAccess.open(fn, FileAccess.READ)
	if f == null:
		return def
	var in_game := false
	while not f.eof_reached():
		var t := f.get_line().strip_edges()
		if t.begins_with("["):
			in_game = t.to_upper() == "[GAME]"
			continue
		if in_game:
			var p := t.find("=")
			if p > 0 and t.substr(0, p).strip_edges().to_lower() == key.to_lower():
				return t.substr(p + 1).strip_edges()
	return def


func game_turn(g: Dictionary) -> String:
	return nu_value(g, "Turn", "-")


func local_turn(g: Dictionary) -> int:
	var t := game_turn(g)
	return int(t) if t.is_valid_int() else 0


func new_turn_there(g: Dictionary) -> bool:
	return srv_turn.get(g["n"], 0) > 0 and srv_turn.get(g["n"], 0) > local_turn(g)


func seen_file(g: Dictionary) -> String:
	return game_path(g).path_join("VPA64CHAT.SEEN")


func seen_msg(g: Dictionary) -> int:
	if not FileAccess.file_exists(seen_file(g)):
		return 0
	var s := FileAccess.get_file_as_string(seen_file(g)).strip_edges()
	return int(s) if s.is_valid_int() else 0


func mark_seen(g: Dictionary) -> void:
	var m: int = srv_msg.get(g["n"], 0)
	if m <= 0:
		return
	var f := FileAccess.open(seen_file(g), FileAccess.WRITE)
	if f != null:
		f.store_string(str(m) + "\r\n")
		f.close()


func new_msg_there(g: Dictionary) -> bool:
	var m: int = srv_msg.get(g["n"], 0)
	return m > 0 and m > seen_msg(g)


## time until the next host run: NextHost from planets.nu first, else
## HostDays (Sun..Sat, a letter = host) and HostTime
func next_host(g: Dictionary) -> String:
	var nh: String = g["next_host_at"]
	var now: float = Time.get_unix_time_from_system() + Time.get_time_zone_from_system()["bias"] * 60
	if nh != "":
		var d := Time.get_unix_time_from_datetime_string(nh.replace(" ", "T") + ":00")
		if d > 0:
			if d > now:
				return _fmt_mins(int((d - now) / 60))
			if g["host_days"].length() != 7:
				return L.t("Host fällig/gelaufen", "host due/done")
		else:
			return nh
	var hd: String = g["host_days"]
	var ht: String = g["host_time"]
	if hd.length() != 7 or ht.find(":") < 0:
		return ""
	var hh := int(ht.get_slice(":", 0))
	var mm := int(ht.get_slice(":", 1))
	var today := int(now / 86400) * 86400
	for d in range(0, 8):
		var cand := today + d * 86400 + hh * 3600 + mm * 60
		if cand > now:
			var wd := int((cand / 86400) + 4) % 7       # 1970-01-01 was a Thursday; 0 = Sunday
			var c := hd[wd]
			if c != "_" and c != "-":
				return _fmt_mins(int((cand - now) / 60))
	return ""


func _fmt_mins(m: int) -> String:
	if m >= 1440:
		return L.t("%d T %d h %02d min", "%d d %d h %02d min") % [m / 1440, (m % 1440) / 60, m % 60]
	return "%d h %02d min" % [m / 60, m % 60]


## after a fetch from planets.nu: the next host run from VPA64NU.INI
func note_next_host(g: Dictionary) -> String:
	var u := nu_value(g, "NextHostUnix", "")
	var v := ""
	if u.is_valid_int() and int(u) > 0:
		var local: int = int(u) + Time.get_time_zone_from_system()["bias"] * 60
		v = Time.get_datetime_string_from_unix_time(local, true).substr(0, 16)
	else:
		v = nu_value(g, "TimeToHostShort", "")
	if v == "":
		return ""
	g["next_host_at"] = v
	ini.put(section(g), "NextHost", v)
	return v


# ------------------------------------------------------------------ files

## a ZIP of the game folder to <game>/ARCH before every fetch
func backup(g: Dictionary, tag: String = "") -> String:
	var dir := game_path(g)
	if not DirAccess.dir_exists_absolute(dir):
		return L.t("Sicherung: Spielordner fehlt noch.", "Backup: game folder does not exist yet.")
	var arch := dir.path_join("ARCH")
	DirAccess.make_dir_recursive_absolute(arch)
	var stamp := Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-")
	var zn := arch.path_join("zug" + game_turn(g) + "-" + stamp + tag + ".zip")
	var z := ZIPPacker.new()
	if z.open(zn) != OK:
		return L.t("FEHLER: Sicherung nicht möglich: ", "ERROR: backup failed: ") + zn
	var n := 0
	var da := DirAccess.open(dir)
	for name in da.get_files():
		var low := name.to_lower()
		if not backup_key_files and low in ["c2nu.ini", "c2nu.bak", "c2connect.ini"]:
			continue
		z.start_file(name)
		z.write_file(FileAccess.get_file_as_bytes(dir.path_join(name)))
		z.close_file()
		n += 1
	z.close()
	if backup_key_files:
		return L.t("Sicherung: %d Dateien nach %s (mit Zugangsdateien – nicht weitergeben)", "Backup: %d files to %s (with login files – do not pass on)") % [n, zn]
	return L.t("Sicherung: %d Dateien nach %s", "Backup: %d files to %s") % [n, zn]


## VPA64NU.INI written by an older c2nu.pl lacks what VPA64 needs now
func nu_ini_old(g: Dictionary) -> bool:
	if g["host"] != "NU" or not FileAccess.file_exists(game_path(g).path_join("c2rst.txt")):
		return false
	var fn := game_path(g).path_join("VPA64NU.INI")
	if not FileAccess.file_exists(fn):
		return true
	var t := FileAccess.get_file_as_string(fn).to_upper()
	return t.find("[VCRS]") < 0 or t.find("[HULLSPECIAL]") < 0 or t.find("[RACEHULLS]") < 0 or t.find("NUINIFORMAT = 32") < 0


func add_game(g: Dictionary) -> void:
	var n := ini.get_int("Global", "Count", 0) + 1
	ini.put("Global", "Count", str(n))
	var s := "Game%d" % n
	ini.put(s, "Dir", g["dir"])
	ini.put(s, "Title", g.get("title", g["dir"]))
	ini.put(s, "Host", g["host"])
	ini.put(s, "HostId", g["hostid"])
	ini.put(s, "Player", str(g["player"]))
	ini.put(s, "HostDays", "SMTWTFS")
	ini.put(s, "HostTime", "00:00")
	ini.put(s, "Status", "neu")
	if g["host"] == "FILE":
		ini.put(s, "Inbox", g.get("inbox", ""))
		ini.put(s, "RstFile", g.get("rst_file", ""))
		ini.put(s, "Outbox", g.get("outbox", ""))
	_read_games()
	DirAccess.make_dir_recursive_absolute(game_path(games[games.size() - 1]))


# ------------------------------------------------------------------ 0.53: access

## the access file of a server game holds an access key (apikey=...) - a
## c2connect.ini without one was left by a failed login of older versions
func has_access(g: Dictionary) -> bool:
	if g["host"] == "FILE":
		return true
	var fn := game_path(g).path_join("c2nu.ini" if g["host"] == "NU" else "c2connect.ini")
	if not FileAccess.file_exists(fn):
		return false
	for line in FileAccess.get_file_as_string(fn).split("\n"):
		var t := line.strip_edges()
		if t.to_lower().begins_with("apikey=") and t.length() > 7:
			return true
	return false


## the user name of the access file ("" = none); only the name, never the key
func access_user(g: Dictionary) -> String:
	if g["host"] == "FILE":
		return ""
	var fn := game_path(g).path_join("c2nu.ini" if g["host"] == "NU" else "c2connect.ini")
	if not FileAccess.file_exists(fn):
		return ""
	for line in FileAccess.get_file_as_string(fn).split("\n"):
		var t := line.strip_edges()
		if t.to_lower().begins_with("user="):
			return t.substr(5).strip_edges()
	return ""


# ------------------------------------------------------------------ 0.53: help files
# The collection of help files was Alt-F1 in VPA (VPAHELP.INI).  Now the
# suite keeps it in VPA64SUITE.INI:
#   [Helps]  Count=n  Help1=Title|Target  ...   (path relative to the suite)
#            Defaults=1   the list was saved by 0.57 or later: it is taken as it is
#   [Global] HelpViewer=   ("" = the program Windows opens the file with)
# 0.57: without Defaults= the list is put together when it is read: the
# defaults of 0.57, then the entries of the user, without the defaults of
# older versions.  Nothing is written before the user changes the list.

## 0.57: the default entries: [title, target]
const HELP_DEFAULTS := [
	["Introduction to Planets.nu", "https://planets.nu/#/howtoplay"],
	["Donovan's VGA Planets Super Site", "https://www.donovansvgap.com"],
	["Friendly-Codes", "https://www.donovansvgap.com/help/friendlycodes.htm"],
	["PHost V4.1h englisch", "https://planetscentral.com/doc.cgi/phost-current"],
	["PHost V4.1h deutsch", "https://planetscentral.com/doc.cgi/phost-4.1h-de"],
	["planets.nu Host Order", "https://planets.nu/#/howtoplay/host-order"],
]
## 0.57: the entries of VPAHELP.INI as VPA writes it (vpa4.pas Ini_Init_Help)
const HELP_OLD_VPA := ["help\\help\\index.htm", "help\\teleport.txt", "help\\starbase.txt",
	"help\\unity.txt", "help\\hostor~1.txt"]
## 0.57: the examples of VPA64SUITE.INI.beispiel/.example up to 0.56
const HELP_OLD_EXAMPLES := ["teleport|vpa64\\help\\teleport.txt", "regeln|d:\\vgap\\hilfe\\regeln.htm",
	"rules|d:\\vgap\\help\\rules.htm"]

func _has_section(name: String) -> bool:
	for s in ini.sections():
		if s.to_lower() == name.to_lower():
			return true
	return false


## 0.57: an entry an older version put there by itself (title = file name, as
## the import wrote it, or an example line taken over) - not one the user changed
func is_old_default_help(title: String, p: String) -> bool:
	var pl := p.replace("/", "\\").to_lower()
	if HELP_OLD_EXAMPLES.has(title.to_lower() + "|" + pl):
		return true
	if title != "" and title.to_lower() != pl.get_slice("\\", pl.get_slice_count("\\") - 1):
		return false
	var vdir := _vpa_rel_dir().to_lower()
	for o in HELP_OLD_VPA:
		if pl == (vdir + "\\" + o if vdir != "" else o):
			return true
	return false


## the help files: Array of {"title", "path"} - read fresh from the file (it
## may have been changed in a text editor).  Reading never writes (0.57).
func helps() -> Array:
	ini.load_file(ini_path())
	help_viewer = ini.get_value("Global", "HelpViewer", "")
	var out := []
	var own := []
	if _has_section("Helps"):
		for i in range(1, ini.get_int("Helps", "Count", 0) + 1):
			var v := ini.get_value("Helps", "Help%d" % i, "")
			var title := ""
			var p := v
			var bar := v.find("|")
			if bar >= 0:
				title = v.substr(0, bar).strip_edges()
				p = v.substr(bar + 1).strip_edges()
			if p != "":
				own.append([title, p])
	else:
		own = _vpa_helps()
	if ini.get_int("Helps", "Defaults", 0) < 1:
		var have := {}
		for d in HELP_DEFAULTS:
			out.append({"title": d[0], "path": d[1]})
			have[d[1]] = true
		own = own.filter(func(e): return not have.has(e[1]) and not is_old_default_help(e[0], e[1]))
	for e in own:
		out.append({"title": e[0] if e[0] != "" else e[1].replace("\\", "/").get_file(), "path": e[1]})
	return out


## 0.57: writes the whole list (Array of {"title", "path"}).  Only the lines of
## [Helps] that differ change; Defaults=1 = take the list as it is from now on.
func save_helps(list: Array) -> bool:
	ini.load_file(ini_path())
	if not _has_section("Helps") and help_viewer != "":
		ini.put("Global", "HelpViewer", help_viewer)		# taken over from VPAHELP.INI
	var done := ini.put("Helps", "Defaults", "1") and ini.put("Helps", "Count", str(list.size()))
	for i in list.size():
		# "|" separates title and target in the file
		var t := str(list[i]["title"]).replace("|", "/").strip_edges()
		done = ini.put("Helps", "Help%d" % (i + 1), t + "|" + str(list[i]["path"]).strip_edges()) and done
	var i := list.size() + 1
	while ini.has_value("Helps", "Help%d" % i):
		done = ini.remove_key("Helps", "Help%d" % i) and done
		i += 1
	return done


## 0.57: the target as it goes into the file: a file of the suite folder is
## stored relative, so the folder can move; a web address stays as it is
func help_store_target(p: String) -> String:
	p = p.strip_edges()
	if p.length() > 1 and p.begins_with("\"") and p.ends_with("\""):
		p = p.substr(1, p.length() - 2).strip_edges()
	if p.find("://") > 0:
		return p
	p = p.replace("\\", "/")
	if p.to_lower().begins_with(base_dir.to_lower()):
		p = p.substr(base_dir.length())
	return p.replace("/", "\\")


## the file to open for an entry: a web address as it is, else abs_path
func help_target(p: String) -> String:
	if p.find("://") > 0:
		return p
	return abs_path(p)


## the folder of VPA64 as it stands in Vpa64= ("vpa64"; "" = the suite folder)
func _vpa_rel_dir() -> String:
	var vrel := vpa64.replace("/", "\\")
	return vrel.substr(0, vrel.rfind("\\")) if vrel.rfind("\\") >= 0 else ""


## no [Helps] yet, but VPA64HELP.INI / VPAHELP.INI next to VPA64: its entries as
## [title, path] (0.57: only read; written with the list when the user changes it)
func _vpa_helps() -> Array:
	var vrel := _vpa_rel_dir()
	var vdir := abs_path(vrel) if vrel != "" else base_dir
	var src := ""
	for nm in ["VPA64HELP.INI", "VPAHELP.INI", "vpa64help.ini", "vpahelp.ini"]:
		if FileAccess.file_exists(vdir.path_join(nm)):
			src = vdir.path_join(nm)
			break
	if src == "":
		return []
	var doc := IniDoc.new()
	doc.load_file(src)
	var entries := []
	var viewer := ""
	var sec := ""
	var taken := false
	for raw in doc.lines:
		var t := raw.strip_edges()
		if t.begins_with("[") and t.find("]") > 0:
			sec = t.substr(1, t.find("]") - 1).to_upper()
			taken = false
			continue
		var k := doc._key_of(t)
		if k == "" or taken:
			continue
		taken = true            # one entry per section: the first key
		if k.to_lower() == "empty":
			continue
		var absk := (k.length() > 1 and k[1] == ":") or k.begins_with("\\") or k.begins_with("/")
		if sec == "LIST-PROGRAM":
			# vh.exe is the DOS list viewer of VPA - it does not run on 64-bit Windows
			if k.replace("\\", "/").get_file().to_lower() == "vh.exe":
				continue
			if absk and FileAccess.file_exists(k.replace("\\", "/")):
				viewer = k
			elif not absk and FileAccess.file_exists(vdir.path_join(k.replace("\\", "/"))):
				viewer = (vrel + "\\" + k) if vrel != "" else k
		elif sec.begins_with("HELP"):
			var p := k if absk or vrel == "" else vrel + "\\" + k
			entries.append([k.replace("\\", "/").get_file(), p])
	if viewer != "" and help_viewer == "":
		help_viewer = viewer
	return entries
