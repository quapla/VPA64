extends SceneTree
## Tests of the settings editor (catalog.gd, settings_file.gd,
## settings_editor.gd).  Works on copies in /tmp, never on the originals.
##   godot --headless --path <project> --script res://tests/test_settings.gd

const PKG := "/home/claude/suite/pkg/VPA64-Suite-0.3/"
const TMP := "/tmp/vpa_settings_test/"

var fails := 0
var checks := 0
var Ed
var Cat
var SF


func _initialize() -> void:
	Ed = load("res://scripts/settings_editor.gd")
	Cat = load("res://scripts/catalog.gd")
	SF = load("res://scripts/settings_file.gd")
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("  ok    ", what)
	else:
		fails += 1
		print("  FAIL  ", what)


func copy(src: String, dst: String, extra: String = "") -> void:
	var b := FileAccess.get_file_as_bytes(src)
	if extra != "":
		b.append_array(extra.to_utf8_buffer())
	var f := FileAccess.open(dst, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
	if FileAccess.file_exists(dst + ".suite-bak"):
		DirAccess.remove_absolute(dst + ".suite-bak")


func write_bytes(dst: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(dst, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
	if FileAccess.file_exists(dst + ".suite-bak"):
		DirAccess.remove_absolute(dst + ".suite-bak")


## diff of the two files; returns [removed lines, added lines]
func diff(a: String, b: String) -> Array:
	var out := []
	OS.execute("diff", [a, b], out, true)
	var rem := PackedStringArray()
	var add := PackedStringArray()
	print("  --- diff ", a.get_file(), " -> saved")
	for l in String(out[0]).split("\n"):
		if l == "":
			continue
		print("      ", l.replace("\r", "\\r"))
		if l.begins_with("< "):
			rem.append(l.substr(2).trim_suffix("\r"))
		elif l.begins_with("> "):
			add.append(l.substr(2).trim_suffix("\r"))
	return [rem, add]


func idx_of(ed, sect: String, key: String) -> int:
	for i in ed.items.size():
		var it: Dictionary = ed.items[i]
		if it.kind == 1 and it.sect.nocasecmp_to(sect) == 0 and it.key.nocasecmp_to(key) == 0:
			return i
	return -1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func new_editor():
	var ed = Ed.new()
	ed.size = Vector2(1280, 800)
	root.add_child(ed)
	return ed


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(TMP)
	await test_catalogues()
	await test_suite_ini()
	await test_vpa64_ini()
	await test_randmax()
	test_encodings()
	await test_all_catalogues_ui()
	print("")
	print("RESULT: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ catalogue

func test_catalogues() -> void:
	print("\n== catalogues")
	for n in ["VPA64SUITE.INI", "VPA64.INI", "VPA64ADDON.INI", "VPA64CM.INI", "randmax.ini"]:
		var c = Cat.new()
		ok(c.load_file(PKG + "help/" + n + ".cat"), "%s.cat loads: %d entries, format %s, title '%s'" % [n, c.entries.size(), c.format, c.title_de])
	var c = Cat.new()
	c.load_file(PKG + "help/VPA64.INI.cat")
	var e: int = c.find_entry("Colors", "HighLight*")
	ok(e >= 0 and c.entries[e].key == "HighLight*", "exact key HighLight* found as its own entry")
	ok(c.entries[c.find_entry("colors", "RaceColor3")].key == "RaceColor*", "RaceColor3 matches RaceColor*")
	ok(Cat.match_pattern("Game*", "game12") and not Cat.match_pattern("Game*", "Global"), "match_pattern Game*")
	var cs = Cat.new()
	cs.load_file(PKG + "help/VPA64SUITE.INI.cat")
	var lang: Dictionary = cs.entries[cs.find_entry("Global", "Language")]
	ok(lang.typ == "choice" and Array(lang.choices) == ["DE", "EN"], "choice DE|EN parsed")
	var fs: Dictionary = cs.entries[cs.find_entry("Global", "FontSize")]
	ok(fs.imin == 0 and fs.imax == 72 and fs.example == "20", "int 0 72, example")
	ok(cs.intro_de.split("\n").size() == 3, "3 intro paragraphs")


# ------------------------------------------------------------------ VPA64SUITE.INI

func test_suite_ini() -> void:
	print("\n== VPA64SUITE.INI.beispiel (+ [Game1])")
	var orig := TMP + "suite_orig.ini"
	var fn := TMP + "VPA64SUITE.INI"
	var game := "\r\n[Game1]\r\nDir=HS541612\r\nTitle=Heimatsektor\r\nHost=NU\r\nHostId=541612\r\nPlayer=1\r\nRandmax=1\r\nHostDays=SMTWTFS\r\n"
	copy(PKG + "VPA64SUITE.INI.beispiel", orig, game)
	copy(orig, fn)
	var ed = new_editor()
	ed.open(fn, PKG + "help/VPA64SUITE.INI.cat")
	await frames(3)
	ok(ed.sf.crlf and not ed.sf.utf8, "CRLF, ANSI (ASCII only)")
	var heads := []
	for it in ed.items:
		if it.kind == 0:
			heads.append(it.head)
	print("  headings: ", heads)
	ok("[Game1]  Heimatsektor" in heads, "heading [Game1]  Heimatsektor")
	# yesno toggle
	var i: int = idx_of(ed, "Global", "BackupBeforeFetch")
	ed.toggle(i)
	ok(ed.raw_value(ed.items[i]) == "0", "BackupBeforeFetch 1 -> 0")
	ok(ed.is_changed(i), "marked as changed")
	# int
	i = idx_of(ed, "Global", "AutoCheckMinutes")
	ok(ed.validate(ed.items[i].e, "5000") != "", "AutoCheckMinutes 5000 rejected: " + ed.validate(ed.items[i].e, "5000"))
	ed.set_ini_value(i, "15")
	# new key in [Global]
	i = idx_of(ed, "Global", "FontSize")
	ok(ed.items[i].li < 0, "FontSize not in the file")
	ed.set_ini_value(i, "20")
	# [Game1]: change and new key
	i = idx_of(ed, "Game1", "Title")
	ed.set_ini_value(i, "Heimat Sektor")
	i = idx_of(ed, "Game1", "HostTime")
	ok(ed.validate(ed.items[i].e, "25:00") != "", "HostTime 25:00 rejected")
	ed.set_ini_value(i, "03:45")
	i = idx_of(ed, "Game1", "HostDays")
	ok(ed.validate(ed.items[i].e, "SMTWTF") != "", "HostDays with 6 characters rejected")
	ok(ed.is_dirty(), "dirty")
	ok(ed.save(), "saved")
	ok(FileAccess.file_exists(fn + ".suite-bak"), ".suite-bak made")
	ok(FileAccess.get_file_as_bytes(fn + ".suite-bak") == FileAccess.get_file_as_bytes(orig), ".suite-bak = old file")
	var d := diff(orig, fn)
	ok(Array(d[0]) == ["BackupBeforeFetch=1", "AutoCheckMinutes=10", "Title=Heimatsektor"], "removed lines exactly: " + str(d[0]))
	ok(Array(d[1]) == ["BackupBeforeFetch=0", "AutoCheckMinutes=15", "FontSize=20", "Title=Heimat Sektor", "HostTime=03:45"], "added lines exactly: " + str(d[1]))
	var txt := FileAccess.get_file_as_string(fn)
	ok(txt.find("Count=0\r\nFontSize=20\r\n\r\n; ----") >= 0, "FontSize right after the last key of [Global], CRLF kept")
	ok(txt.ends_with("HostDays=SMTWTFS\r\nHostTime=03:45\r\n"), "HostTime at the end of [Game1]")
	# second save: the backup stays the first one
	i = idx_of(ed, "Global", "AutoCheckMinutes")
	ed.set_ini_value(i, "20")
	ed.save()
	ok(FileAccess.get_file_as_bytes(fn + ".suite-bak") == FileAccess.get_file_as_bytes(orig), ".suite-bak not overwritten by the 2nd save")
	# default
	ed.set_default(i)
	ok(ed.raw_value(ed.items[i]) == "10", "Vorgabe -> AutoCheckMinutes=10")
	# section filter
	ed.open(fn, PKG + "help/VPA64SUITE.INI.cat", "Game1")
	var others := 0
	for it in ed.items:
		if it.kind == 1 and it.sect != "Game1":
			others += 1
	ok(others == 0 and ed.items.size() > 5, "section filter Game1: %d items, none from other sections" % ed.items.size())
	ed.queue_free()
	await frames(1)


# ------------------------------------------------------------------ VPA64.INI

func test_vpa64_ini() -> void:
	print("\n== vpa64/VPA64.INI")
	var orig := TMP + "vpa64_orig.ini"
	var fn := TMP + "VPA64.INI"
	copy(PKG + "vpa64/VPA64.INI", orig)
	copy(orig, fn)
	var ed = new_editor()
	ed.open(fn, PKG + "help/VPA64.INI.cat")
	await frames(3)
	var i: int = idx_of(ed, "Interface", "AutoScroll")
	ed.toggle(i)
	ok(ed.raw_value(ed.items[i]) == "Off", "AutoScroll On -> Off")
	i = idx_of(ed, "Interface", "ScreenSaverTime")
	ed.set_ini_value(i, "10")
	i = idx_of(ed, "Colors", "PlanetInfo")
	ed.set_ini_value(i, "12")
	ok(ed.show_value(i)[0] == "12  Hellrot", "colour shown as 12  Hellrot")
	i = idx_of(ed, "Interface", "OptimizeFuel")
	ok(i >= 0 and ed.items[i].li < 0, "OptimizeFuel not in the file")
	ed.toggle(i)
	var n := 0
	for it in ed.items:
		if it.kind == 1 and it.key == "Profile":
			n += 1
	ok(n == 3, "3 Profile lines shown as 3 items")
	var hl: int = idx_of(ed, "Colors", "HighLight*")
	ok(hl >= 0 and ed.cat.entries[ed.items[hl].e].key == "HighLight*", "HighLight* uses its own entry")
	ok(ed.save(), "saved")
	var d := diff(orig, fn)
	ok(Array(d[0]) == ["PlanetInfo      = 10", "AutoScroll             = On", "ScreenSaverTime        = 5"], "removed lines exactly: " + str(d[0]))
	ok(Array(d[1]) == ["PlanetInfo      = 12", "AutoScroll             = Off", "ScreenSaverTime        = 10", "OptimizeFuel = On"], "added lines exactly: " + str(d[1]))
	ok(FileAccess.get_file_as_string(fn).find("ScreenSaverTime        = 10\r\n") >= 0, "ScreenSaverTime spacing kept")
	ed.queue_free()
	await frames(1)


# ------------------------------------------------------------------ randmax.ini

func test_randmax() -> void:
	print("\n== randmax64/randmax.ini.beispiel")
	var orig := TMP + "randmax_orig.ini"
	var fn := TMP + "randmax.ini"
	copy(PKG + "randmax64/randmax.ini.beispiel", orig)
	copy(orig, fn)
	var ed = new_editor()
	ed.open(fn, PKG + "help/randmax.ini.cat")
	await frames(3)
	var i: int = idx_of(ed, "", "ctx")
	ok(ed.raw_value(ed.items[i]) == "1000", "ctx = 1000")
	ed.randmax_set(i, 3, "500")
	i = idx_of(ed, "", "not")
	ed.randmax_set(i, 0)              # default: commented out
	i = idx_of(ed, "", "nth")
	ed.randmax_set(i, 2)              # off: "no"
	i = idx_of(ed, "", "ctr")
	ok(ed.items[i].li < 0, "ctr only commented")
	ed.randmax_set(i, 3, "150")       # takes the commented line back
	i = idx_of(ed, "", "ssp")
	ok(ed.items[i].li < 0, "ssp not in the file")
	ok(ed.validate(ed.items[i].e, "abc") != "", "ssp abc rejected")
	ed.randmax_set(i, 3, "50")        # new line at the end
	i = idx_of(ed, "", "cda")
	ed.randmax_set(i, 1)              # on: stays as it is
	# part 2: a new line below "000 ..."
	var p2 := -1
	for k in ed.items.size():
		if ed.items[k].kind == 2 and ed.items[k].part == 2:
			p2 = k
	ok(p2 >= 0, "part 2 line found: " + ed.raw_value(ed.items[p2]))
	ed.randmax_insert(p2, "123 f m d")
	# part 1: a new line at the end, one deleted
	var p1 := idx_of(ed, "", "part1")
	ed.randmax_insert(p1, "xyz")
	for k in ed.items.size():
		if ed.items[k].kind == 2 and ed.raw_value(ed.items[k]) == "HYP":
			ed.randmax_delete_line(k)
			break
	ok(ed.save(), "saved")
	var d := diff(orig, fn)
	ok(Array(d[0]) == ["HYP", "not        # Eingeborene bei der Wachstumsmethode unter 70 druecken duerfen", "ctx 1000   # Kolonisten: Wachstumsmethode, aber erst ab 1000 Clans besteuern",
		"nth 40     # Eingeborene an der Bevoelkerungsgrenze: Zufriedenheit 40 halten", "# ctr 200  # FOEDERATION: Kolonistensteuer zaehlt doppelt"], "removed lines exactly: " + str(d[0]))
	ok(Array(d[1]) == ["xyz", "123 f m d", "# not        # Eingeborene bei der Wachstumsmethode unter 70 druecken duerfen", "ctx 500    # Kolonisten: Wachstumsmethode, aber erst ab 1000 Clans besteuern",
		"nth no     # Eingeborene an der Bevoelkerungsgrenze: Zufriedenheit 40 halten", "ctr 150  # FOEDERATION: Kolonistensteuer zaehlt doppelt", "ssp 50"], "added lines exactly: " + str(d[1]))
	# missing *** are added
	write_bytes(TMP + "rm_short.ini", "default\nNTP\n".to_ascii_buffer())
	ed.open(TMP + "rm_short.ini", PKG + "help/randmax.ini.cat")
	i = idx_of(ed, "", "mmc")
	ed.randmax_set(i, 3, "5000")
	ed.save()
	ok(FileAccess.get_file_as_string(TMP + "rm_short.ini") == "default\nNTP\n***\n***\nmmc 5000\n", "missing *** added, LF kept")
	ed.queue_free()
	await frames(1)


# ------------------------------------------------------------------ encodings

func test_encodings() -> void:
	print("\n== encodings")
	# Latin-1 file: the umlaut line stays byte for byte, a new value is Latin-1
	var b := PackedByteArray()
	b.append_array("[A]\r\nName=M".to_ascii_buffer())
	b.append(0xFC)                                     # ü
	b.append_array("ller\r\nX=1\r\n".to_ascii_buffer())
	write_bytes(TMP + "latin.ini", b)
	var f = SF.new()
	f.load_file(TMP + "latin.ini")
	ok(not f.utf8 and f.lines[1] == "Name=Müller", "Latin-1 read: " + f.lines[1])
	f.ini_set("A", "X", "Grün")
	f.save()
	var r := FileAccess.get_file_as_bytes(TMP + "latin.ini")
	var exp := PackedByteArray()
	exp.append_array("[A]\r\nName=M".to_ascii_buffer())
	exp.append(0xFC)
	exp.append_array("ller\r\nX=Gr".to_ascii_buffer())
	exp.append(0xFC)
	exp.append_array("n\r\n".to_ascii_buffer())
	ok(r == exp, "Latin-1 written back, new value in Latin-1")
	# UTF-8 file with LF
	write_bytes(TMP + "utf8.ini", "[A]\nName=Müller\nX = 1\n".to_utf8_buffer())
	f = SF.new()
	f.load_file(TMP + "utf8.ini")
	ok(f.utf8 and not f.crlf, "UTF-8 / LF detected")
	f.ini_set("A", "Y", "Grün")
	f.save()
	ok(FileAccess.get_file_as_string(TMP + "utf8.ini") == "[A]\nName=Müller\nX = 1\nY = Grün\n", "UTF-8 + LF kept, \" = \" taken over")
	# new section in a file without it
	f.ini_set("B", "Z", "1")
	f.save()
	ok(FileAccess.get_file_as_string(TMP + "utf8.ini").ends_with("Y = Grün\n\n[B]\nZ=1\n"), "new section at the end")
	# cp1252 bytes (0x80 €, 0x81 undefined) survive unchanged lines
	b = PackedByteArray([0x5B, 0x41, 0x5D, 0x0D, 0x0A, 0x45, 0x3D, 0x80, 0x81, 0x0D, 0x0A])
	write_bytes(TMP + "cp.ini", b)
	f = SF.new()
	f.load_file(TMP + "cp.ini")
	ok(f.lines[1] == "E=€\u0081", "cp1252 decoded")
	f.ini_add("A", "K", "€")
	f.save()
	var exp2 := b.duplicate()
	exp2.append_array(PackedByteArray([0x4B, 0x3D, 0x80, 0x0D, 0x0A]))
	ok(FileAccess.get_file_as_bytes(TMP + "cp.ini") == exp2, "cp1252 bytes kept, € written as 0x80")


# ------------------------------------------------------------------ the screen

func test_all_catalogues_ui() -> void:
	print("\n== editor with all five catalogues")
	write_bytes(TMP + "VPA64ADDON.INI", "[Host]\r\nNU=Yes\r\nNU-NoSupplies=No\r\n\r\n[Addon]\r\nUnity=No\r\nStarbase+=Yes\r\n\r\n[Starbase+]\r\nMaxMoney=1000\r\n".to_ascii_buffer())
	write_bytes(TMP + "VPA64CM3.INI", "[Planets]\r\nP-Bovis=Yes\r\nP-Detect=No\r\n[Setup]\r\nAccurate Pill/RGA=Yes\r\n[Ships]\r\nS-LowFuel=Yes\r\nS-Unknown=Yes\r\n".to_ascii_buffer())
	var sets := [
		[TMP + "VPA64SUITE.INI", "VPA64SUITE.INI.cat"],
		[TMP + "VPA64.INI", "VPA64.INI.cat"],
		[TMP + "VPA64ADDON.INI", "VPA64ADDON.INI.cat"],
		[TMP + "VPA64CM3.INI", "VPA64CM.INI.cat"],
		[TMP + "randmax.ini", "randmax.ini.cat"],
	]
	var ed = new_editor()
	var got_closed := [false]
	ed.closed.connect(func(_s): got_closed[0] = true)
	for s in sets:
		var before := FileAccess.get_file_as_bytes(s[0])
		ed.open(s[0], PKG + "help/" + s[1])
		await frames(2)
		var nk := 0
		for k in ed.items.size():
			if ed.items[k].kind == 0:
				continue
			nk += 1
			ed._select(k)          # help and control of every entry
		await frames(2)
		ok(nk > 0 and not ed.is_dirty() and FileAccess.get_file_as_bytes(s[0]) == before, "%s: %d entries shown with help and control, nothing changed" % [s[1], nk])
	var i: int = idx_of(ed, "", "ctx")
	ok(i >= 0, "randmax open")
	var cm = Ed.new()
	root.add_child(cm)
	cm.open(TMP + "VPA64CM3.INI", PKG + "help/VPA64CM.INI.cat")
	i = idx_of(cm, "Setup", "Accurate Pill/RGA")
	ok(i >= 0 and cm.items[i].li >= 0, "key with blanks and / found")
	cm.toggle(i)
	ok(cm.raw_value(cm.items[i]) == "No", "Yes -> No (style kept)")
	var unk := idx_of(cm, "Ships", "S-Unknown")
	ok(unk >= 0 and cm.items[unk].e < 0, "unknown key under other entries")
	cm.font_size = 20
	await frames(2)
	ok(cm.font_size == 20, "font size 20")
	cm.request_close()        # dirty: asks
	await frames(2)
	ok(cm._dlg_save.visible, "close asks about unsaved changes")
	cm._on_save_dlg_action(&"discard")
	ed.request_close()
	await frames(1)
	ok(got_closed[0], "closed emitted")
	cm.queue_free()
	ed.queue_free()
	await frames(2)
