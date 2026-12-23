# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
class_name SettingsEditor
extends PanelContainer
## The settings editor of the suite (Godot version of src/suite/suiteedit.pas).
##
## Shows the settings of one file (VPA64SUITE.INI, VPA64.INI, VPA64ADDON.INI,
## VPA64CM<n>.INI, randmax.ini) as a list, with the help of the selected
## setting and a control to change it next to it.  What each setting means
## comes from a catalogue help/<file>.cat (help/FORMAT.txt).
##
## The file is never rewritten as a whole: a changed value replaces only the
## value part of its own line (SettingsFile); a copy of the old file is kept
## as <file>.suite-bak before the first save.
##
##   open(file_path, cat_path, section_filter = "")
##   signal closed(saved)            the editor is done (saved = written once or more)
##   signal open_external(file_path) the user wants the file in a text editor
##                                   (closed follows right after)
##   font_size / font_size_changed   text size, Ctrl+Plus/Minus, Ctrl+wheel

signal closed(saved: bool)
signal open_external(file_path: String)
signal font_size_changed(size: int)

const _Cat := preload("res://scripts/catalog.gd")
const _File := preload("res://scripts/settings_file.gd")

const C_BG := Color("0d1320")
const C_PANEL := Color("111a2b")
const C_PANEL2 := Color("16213a")
const C_LINE := Color("24314d")
const C_TEXT := Color("e6ecf5")
const C_DIM := Color("8a97ad")
const C_ACCENT := Color("4a7af0")
const C_YELLOW := Color("ffd27a")
const C_CYAN := Color("8fd3ff")
const C_GREEN := Color("8be28b")
const C_RED := Color("ff6b6b")
const C_HEAD := Color("f0c060")

const FONT_MIN := 10
const FONT_MAX := 40

const VGA := [Color("000000"), Color("0000aa"), Color("00aa00"), Color("00aaaa"),
	Color("aa0000"), Color("aa00aa"), Color("aa5500"), Color("aaaaaa"),
	Color("555555"), Color("5555ff"), Color("55ff55"), Color("55ffff"),
	Color("ff5555"), Color("ff55ff"), Color("ffff55"), Color("ffffff")]
const COLOR_DE := ["Schwarz", "Blau", "Grün", "Türkis", "Rot", "Violett", "Braun", "Hellgrau",
	"Dunkelgrau", "Hellblau", "Hellgrün", "Helltürkis", "Hellrot", "Hellviolett", "Gelb", "Weiß"]
const COLOR_EN := ["Black", "Blue", "Green", "Cyan", "Red", "Magenta", "Brown", "LightGray",
	"DarkGray", "LightBlue", "LightGreen", "LightCyan", "LightRed", "LightMagenta", "Yellow", "White"]

## text size in pixels
var font_size: int = 16:
	set(v):
		v = clampi(v, FONT_MIN, FONT_MAX)
		if v == font_size:
			return
		font_size = v
		_apply_font()
		font_size_changed.emit(v)

var cat = _Cat.new()           # SettingsCatalog
var sf = _File.new()           # SettingsFile
var file_path := ""
var cat_path := ""
var sec_filter := ""

## kind 0 = heading, 1 = setting, 2 = line of randmax part 1/2
## {kind, e, li, sect, key, head, part}
var items: Array = []
var sel := -1
var saved_once := false

var _orig_vals: Dictionary = {}
var _orig_part_lines: Dictionary = {}
var _tree_items: Array = []
var _tree_sig := ""
var _selecting := false
var _pending: Callable = Callable()       # commits a value typed but not yet taken
var _after_dialog := ""                   # what the save question leads to
var _input_cb: Callable = Callable()
var _swatches: Array = []

# the screen
var _theme := Theme.new()
var _title: Label
var _changed_lbl: Label
var _hint: Label
var _tree: Tree
var _help: RichTextLabel
var _ctl_box: VBoxContainer
var _ctl_title: Label
var _msg: Label
var _btn_save: Button
var _btn_def: Button
var _btn_ext: Button
var _btn_close: Button
var _btn_about: Button
var _dlg_save: ConfirmationDialog
var _dlg_yes: ConfirmationDialog
var _dlg_input: ConfirmationDialog
var _input_edit: LineEdit
var _yes_cb: Callable = Callable()


func _init() -> void:
	_make_swatches()
	_build_ui()
	_apply_font()


# ================================================================ public

## Loads the catalogue and the file and shows them.  A file that does not
## exist yet is created at the first save.
func open(p_file: String, p_cat: String, section_filter: String = "") -> void:
	file_path = p_file
	cat_path = p_cat
	sec_filter = section_filter
	saved_once = false
	cat = _Cat.new()
	cat.load_file(p_cat)
	sf = _File.new()
	sf.load_file(p_file)
	var note := new_file_note(p_file.get_file())		# 0.56
	if not sf.exists:
		var tl := vpa_template(p_file.get_file(), cat)
		if tl.size() > 0:
			sf.use_template(tl)
	build_items()
	_snapshot()
	sel = -1
	_fill_tree()
	_select_first()
	_update_title()
	if sel < 0:
		_show_about()
	_message(note if not sf.exists else "", C_YELLOW)		# 0.56


# ---------------------------------------------------------------- 0.56: new files

## 0.56: the keys VPA64 itself writes when the file is saved in VPA64
## (vpa/ini.pas ini_save: "[SECTION]" in capitals, then "Key = Value" in the
## order of vpa/vpa4.pas Ini_Init_CMistakes / Ini_Init_Addon).  VPA64 never
## writes these files on its own: VPA64CM<n>.INI only when the user saves in
## Shift-F11 / Configure, VPA64ADDON.INI only from the add-on lines there
## (and c2nu.pl for planets.nu games).
const CM_KEYS := [["PLANETS", ["P-Bovis", "P-Detect", "P-Unhappy70", "P-LowNTax", "P-NoNTax", "P-DA_Max",
		"P-BldBase", "P-OneClan", "P-Planetoid", "P-Sweep"]],
	["BASE", ["B-RMT_TMx", "B-No_Bld", "B-Teleport"]],
	["SHIPS", ["S-btm0mc", "S-Stellar", "S-Radiation", "S-Wormhole", "S-TowWarn", "S-InWarp", "S-TooSlow",
		"S-HypWarn", "S-AHPWarn", "S-LowFuel", "S-ChkChun", "S-ChkMines", "S-Clone", "S-Glorypop",
		"S-Glorytrg", "S-IonStorm", "S-Seen", "S-HypWell", "S-Interd"]],
	["SETUP", ["Accurate Pill/RGA"]]]
const ADDON_KEYS := [["ADDON", ["Unity", "Starbase+", "Teleport", "Orbiter"]],
	["STARBASE+", ["MaxMoney"]],
	["HOST", ["NU", "NU-UnlimitedFuel", "NU-UnlimitedAmmo", "NU-NoSupplies", "NU-DirectTransferAmmo",
		"NU-DirectTransferMC", "NU-NuIonStorms"]]]


## 0.56: the lines of a new VPA64CM<n>.INI / VPA64ADDON.INI as VPA64 writes
## them, the values = defaults of the catalogue (On -> Yes, Off -> No, a
## number 0 -> "0000" like VPA's NStr00).  Empty for other files.
static func vpa_template(fname: String, c) -> PackedStringArray:
	var u := fname.to_upper()
	var spec: Array = []
	if u.begins_with("VPA64CM") and u.ends_with(".INI"):
		spec = CM_KEYS
	elif u == "VPA64ADDON.INI":
		spec = ADDON_KEYS
	var out := PackedStringArray()
	for sk in spec:
		out.append("[" + str(sk[0]) + "]")
		for k in sk[1]:
			var d := ""
			var e: int = c.find_entry(str(sk[0]), str(k)) if c != null else -1
			if e >= 0:
				d = str(c.entries[e].def).strip_edges()
			var lo := d.to_lower()
			if lo in ["on", "yes", "true"]:
				d = "Yes"
			elif lo in ["off", "no", "false", ""] and not d.is_valid_int():
				d = "No"
			elif d.is_valid_int() and int(d) == 0:
				d = "0000"
			out.append(str(k) + " = " + d)
	return out


## 0.56: what the editor says about a file that does not exist yet
static func new_file_note(fname: String) -> String:
	var u := fname.to_upper()
	if u.begins_with("VPA64CM") and u.ends_with(".INI"):
		return L.t("%s gibt es noch nicht (VPA64 schreibt sie erst, wenn man in Umschalt-F11 / Configure speichert). Angezeigt sind die Vorgaben von VPA64 (alle Prüfungen an); Speichern legt die Datei an.",
			"%s does not exist yet (VPA64 only writes it when you save in Shift-F11 / Configure). Shown are VPA64's defaults (all checks on); saving creates the file.") % fname
	if u == "VPA64ADDON.INI":
		return L.t("%s gibt es noch nicht (VPA64 schreibt sie nur beim Speichern der Zusätze in Umschalt-F11, bei planets.nu die Suite beim Holen). Angezeigt sind die Vorgaben (alles aus); Speichern legt die Datei an.",
			"%s does not exist yet (VPA64 only writes it when the add-ons are saved in Shift-F11; for planets.nu the suite writes it when fetching). Shown are the defaults (all off); saving creates the file.") % fname
	if u == "VPA64.INI":
		return L.t("%s gibt es noch nicht – VPA64 legt sie nicht selbst an, es gelten die Vorgaben. Speichern legt die Datei mit den geänderten Einträgen an.",
			"%s does not exist yet – VPA64 does not create it itself, the defaults apply. Saving creates the file with the changed entries.") % fname
	return L.t("%s gibt es noch nicht – Speichern legt die Datei an.", "%s does not exist yet – saving creates it.") % fname


## Saves the file (only the changed lines).  Returns false on an error.
func save() -> bool:
	if not _commit_pending():
		return false
	if not sf.dirty:
		_message(L.t("Nichts geändert.", "Nothing changed."), C_DIM)
		return true
	var was_new: bool = not sf.exists		# 0.56
	if sf.save():
		if was_new:
			saved_once = true
			_snapshot()
			_refresh_values()
			_update_title()
			_message(L.t("Gespeichert – Datei angelegt.", "Saved – file created."), C_GREEN)
			return true
		saved_once = true
		_snapshot()
		_refresh_values()
		_update_title()
		_message(L.t("Gespeichert.", "Saved.") + "  " + L.t("(Sicherung der alten Datei: ", "(backup of the old file: ") + file_path.get_file() + ".suite-bak)", C_GREEN)
		return true
	_message(L.t("FEHLER: Datei kann nicht geschrieben werden.", "ERROR: the file cannot be written."), C_RED)
	return false


func is_dirty() -> bool:
	return sf.dirty


## Asks about unsaved changes, then emits closed.
func request_close() -> void:
	_ask_then("close")


# ================================================================ items

func _l2(de: String, en: String) -> String:
	return L.t(de, en)


func _entry(e: int) -> Dictionary:
	return cat.entries[e] if e >= 0 else {}


func _typ(it: Dictionary) -> String:
	if it.e < 0:
		return "flagtext" if cat.is_randmax() else "text"
	return cat.entries[it.e].typ


func _add_item(kind: int, e: int, li: int, sect: String, key: String, head: String, part: int) -> void:
	items.append({"kind": kind, "e": e, "li": li, "sect": sect, "key": key, "head": head, "part": part})


## The list of the file: BuildIni / BuildRandmax of the console editor.
func build_items() -> void:
	items.clear()
	if cat.is_randmax():
		_build_randmax()
	else:
		_build_ini()


func _sect_title(sect: String, kv: Array, ls: PackedStringArray) -> String:
	for i in kv.size():
		if not kv[i].is_empty() and ls[i].nocasecmp_to(sect) == 0 and kv[i].key.nocasecmp_to("Title") == 0:
			return "[" + sect + "]  " + kv[i].val
	return "[" + sect + "]"


func _build_ini() -> void:
	var n: int = sf.count()
	var used: Array = []
	used.resize(n)
	used.fill(false)
	var kv: Array = []
	var ls := PackedStringArray()
	for i in n:
		kv.append(sf.ini_key_of(i))
		ls.append(sf.ini_sect_of(i))
	var last_g = null
	var ents: Array = cat.entries
	# 1. entries with a fixed section, in the order of the catalogue
	for j in ents.size():
		var en: Dictionary = ents[j]
		if en.sect.find("*") >= 0:
			continue
		if sec_filter != "" and en.sect.nocasecmp_to(sec_filter) != 0:
			continue
		var g := _l2(en.group_de, en.group_en)
		if last_g == null or g != last_g:
			last_g = g
			_add_item(0, -1, -1, "", "", "[" + en.sect + "]" if g == "" else g, 0)
		var any := false
		for i in n:
			if not kv[i].is_empty() and not used[i] and _Cat.match_pattern(en.key, kv[i].key) and ls[i].nocasecmp_to(en.sect) == 0:
				used[i] = true
				any = true
				_add_item(1, j, i, en.sect, kv[i].key, "", 0)
		if not any and en.key.find("*") < 0:
			_add_item(1, j, -1, en.sect, en.key, "", 0)
	# 2. sections like [Game1], [Game2]: each with its own heading
	var sects := PackedStringArray()
	for i in n:
		var s: String = sf.lines[i].strip_edges()
		if s.begins_with("[") and s.find("]") > 0:
			s = s.substr(1, s.find("]") - 1)
			if sec_filter != "" and s.nocasecmp_to(sec_filter) != 0:
				continue
			for en in ents:
				if en.sect.find("*") >= 0 and _Cat.match_pattern(en.sect, s):
					sects.append(s)
					break
	for s in sects:
		_add_item(0, -1, -1, "", "", _sect_title(s, kv, ls), 0)
		for j in ents.size():
			var en: Dictionary = ents[j]
			if en.sect.find("*") < 0 or not _Cat.match_pattern(en.sect, s):
				continue
			var any := false
			for i in n:
				if not kv[i].is_empty() and not used[i] and _Cat.match_pattern(en.key, kv[i].key) and ls[i].nocasecmp_to(s) == 0:
					used[i] = true
					any = true
					_add_item(1, j, i, s, kv[i].key, "", 0)
			if not any and en.key.find("*") < 0:
				_add_item(1, j, -1, s, en.key, "", 0)
	# 3. what the catalogue does not know
	var any3 := false
	for i in n:
		if not used[i] and not kv[i].is_empty() and (sec_filter == "" or ls[i].nocasecmp_to(sec_filter) == 0):
			if not any3:
				_add_item(0, -1, -1, "", "", _l2("Weitere Einträge (ohne Beschreibung)", "Other entries (no description)"), 0)
			any3 = true
			_add_item(1, cat.find_entry(ls[i], kv[i].key), i, ls[i], kv[i].key, "", 0)


func _build_randmax() -> void:
	var n: int = sf.count()
	var used: Array = []
	used.resize(n)
	used.fill(false)
	var part := PackedInt32Array()
	var pr: Array = []
	var p := 1
	for i in n:
		part.append(p)
		if sf.lines[i].strip_edges().begins_with("***"):
			p += 1
		pr.append(sf.rm_parse(i) if part[i] == 3 else {})
	var ents: Array = cat.entries
	var ep1 := -1
	var ep2 := -1
	for j in ents.size():
		if ents[j].key.nocasecmp_to("part1") == 0:
			ep1 = j
		elif ents[j].key.nocasecmp_to("part2") == 0:
			ep2 = j
	var last_g = null
	for j in ents.size():
		var en: Dictionary = ents[j]
		var g := _l2(en.group_de, en.group_en)
		if last_g == null or g != last_g:
			last_g = g
			_add_item(0, -1, -1, "", "", g, 0)
		if j == ep1 or j == ep2:
			var pp := 1 if j == ep1 else 2
			_add_item(1, j, -1, "", en.key, "", pp)
			for i in sf.rm_part_lines(pp):
				_add_item(2, j, i, "", "", "", pp)
			continue
		# part 3: the last active line counts
		var last := -1
		for i in n:
			if part[i] == 3 and not pr[i].is_empty() and not pr[i].commented and pr[i].code.nocasecmp_to(en.key) == 0:
				if last >= 0:
					used[last] = true
				last = i
		if last >= 0:
			used[last] = true
		_add_item(1, j, last, "", en.key, "", 3)
	var any := false
	for i in n:
		if part[i] == 3 and not used[i] and not pr[i].is_empty() and not pr[i].commented:
			if not any:
				_add_item(0, -1, -1, "", "", _l2("Weitere Einträge (ohne Beschreibung)", "Other entries (no description)"), 0)
			any = true
			_add_item(1, -1, i, "", pr[i].code, "", 3)


## The value as it stands in the file ("" if the line is not there).
func raw_value(it: Dictionary) -> String:
	if it.li < 0 or it.li >= sf.count():
		return ""
	if it.kind == 2:
		return sf.lines[it.li]
	if cat.is_randmax():
		var d: Dictionary = sf.rm_parse(it.li)
		return d.val if not d.is_empty() else ""
	var kv: Dictionary = sf.ini_key_of(it.li)
	return kv.val if not kv.is_empty() else ""


## The value that applies: the one in the file, else the default.
func cur_value(it: Dictionary) -> String:
	if it.li < 0 and it.e >= 0:
		return cat.entries[it.e].def
	return raw_value(it)


func _item_id(idx: int) -> String:
	var it: Dictionary = items[idx]
	var base := "%d|%s|%s|%d" % [it.kind, it.sect.to_lower(), it.key.to_lower(), it.part]
	var k := 0
	for i in idx:
		var o: Dictionary = items[i]
		if o.kind == it.kind and o.part == it.part and o.sect.nocasecmp_to(it.sect) == 0 and o.key.nocasecmp_to(it.key) == 0:
			k += 1
	return base + "#" + str(k)


func _snapshot() -> void:
	_orig_vals.clear()
	_orig_part_lines.clear()
	for i in items.size():
		var it: Dictionary = items[i]
		if it.kind == 1:
			_orig_vals[_item_id(i)] = raw_value(it) if it.li >= 0 else null
		elif it.kind == 2:
			_orig_part_lines[str(it.part) + "|" + raw_value(it)] = true


func is_changed(idx: int) -> bool:
	var it: Dictionary = items[idx]
	if it.kind == 2:
		return not _orig_part_lines.has(str(it.part) + "|" + raw_value(it))
	if it.kind != 1:
		return false
	var now = raw_value(it) if it.li >= 0 else null
	var id := _item_id(idx)
	if not _orig_vals.has(id):
		return now != null
	return _orig_vals[id] != now


func color_name(n: int) -> String:
	if n < 0 or n > 15:
		return "?"
	return _l2(COLOR_DE[n], COLOR_EN[n])


## Text and colour of the value in the list.
func show_value(idx: int) -> Array:
	var it: Dictionary = items[idx]
	if it.kind == 2:
		return [raw_value(it), C_GREEN]
	if cat.is_randmax() and it.part in [1, 2]:
		return [_l2("(Zeilen darunter)", "(lines below)"), C_DIM]
	var typ := _typ(it)
	if typ == "secret":
		return ["•••", C_DIM]
	if it.li < 0:
		if it.e >= 0 and cat.entries[it.e].def == "":
			return [_l2("(leer)", "(empty)"), C_DIM]
		if it.e >= 0:
			return [_l2("Vorgabe: ", "default: ") + cat.entries[it.e].def, C_DIM]
		return ["", C_DIM]
	var v := raw_value(it)
	if cat.is_randmax():
		if v == "":
			v = _l2("an", "on")
		elif v.nocasecmp_to("no") == 0:
			v = _l2("aus (no)", "off (no)")
	elif typ == "color":
		if v.is_valid_int() and int(v) >= 0 and int(v) <= 15:
			v += "  " + color_name(int(v))
	return [v, C_YELLOW if is_changed(idx) else C_TEXT]


func type_text(e: int) -> String:
	if e < 0:
		return _l2("Text", "text")
	var en: Dictionary = cat.entries[e]
	match en.typ:
		"onoff": return _l2("On / Off (Ein / Aus)", "On / Off")
		"yesno": return _l2("1 = ja, 0 = nein", "1 = yes, 0 = no")
		"int", "flagint":
			var s := _l2("Zahl", "number")
			if en.imin != _Cat.NO_MIN:
				s += " %d–%d" % [en.imin, en.imax]
			if en.typ == "flagint":
				s += _l2(" (oder ohne Zahl)", " (or without a number)")
			return s
		"choice": return " | ".join(en.choices)
		"color": return _l2("Farbe 0–15", "colour 0–15")
		"days7": return _l2("7 Zeichen So–Sa, _ = kein Hostlauf", "7 characters Sun–Sat, _ = no host")
		"time": return _l2("Uhrzeit hh:mm", "time hh:mm")
		"path": return _l2("Datei oder Ordner", "file or folder")
		"flag": return _l2("Schalter (an / aus / Vorgabe)", "switch (on / off / default)")
		"flagtext": return _l2("Schalter mit Text", "switch with text")
		"lines": return _l2("Textzeilen", "lines of text")
		"secret": return _l2("geheim – wird hier nicht gezeigt", "secret – not shown here")
		"readonly": return _l2("setzt das Programm selbst", "set by the program itself")
	return _l2("Text", "text")


## Checks a typed value; returns "" if it is fine, else why not.
func validate(e: int, v: String) -> String:
	if e < 0:
		return ""
	var en: Dictionary = cat.entries[e]
	var s := v.strip_edges()
	if en.typ == "int" or (en.typ == "flagint" and s != ""):
		if en.typ == "flagint" and s.nocasecmp_to("no") == 0:
			return ""
		if not s.is_valid_int() or int(s) < en.imin or int(s) > en.imax:
			if en.imin != _Cat.NO_MIN:
				return _l2("Bitte eine Zahl von %d bis %d.", "Please a number from %d to %d.") % [en.imin, en.imax]
			return _l2("Bitte eine Zahl.", "Please a number.")
	elif en.typ == "time":
		if s != "":
			var ok := s.length() == 5 and s[2] == ":" and s.substr(0, 2).is_valid_int() and s.substr(3, 2).is_valid_int() \
				and int(s.substr(0, 2)) < 24 and int(s.substr(3, 2)) < 60
			if not ok:
				return _l2("Bitte als hh:mm, z. B. 03:45.", "Please as hh:mm, e.g. 03:45.")
	elif en.typ == "days7":
		if s != "":
			var ok := s.length() == 7
			if ok:
				for c in s:
					if not ((c >= "A" and c <= "Z") or (c >= "a" and c <= "z") or c == "_"):
						ok = false
			if not ok:
				return _l2("Genau 7 Zeichen für So bis Sa, \"_\" = kein Hostlauf (z. B. _M_W_F_).",
					"Exactly 7 characters for Sun to Sat, \"_\" = no host (e.g. _M_W_F_).")
	return ""


# ---------------------------------------------------------------- changing

## ini: the new value of a setting (in its line, or as a new line).
func set_ini_value(idx: int, v: String) -> void:
	var it: Dictionary = items[idx]
	var n0: int = sf.count()
	if it.li >= 0:
		sf.ini_set_line(it.li, v)
	else:
		it.li = sf.ini_add(it.sect, it.key, v)
	if sf.count() != n0:
		_rebuild_keep(idx)
	else:
		_refresh_values()
	_update_title()


static func is_on(v: String) -> bool:
	return v.strip_edges().to_lower() in ["yes", "on", "true"]


## onoff: the word for on / off in the style of the old value.
static func onoff_word(old: String, on: bool) -> String:
	var o := old.strip_edges().to_lower()
	if o == "yes" or o == "no":
		return "Yes" if on else "No"
	if o == "true" or o == "false":
		return "True" if on else "False"
	return "On" if on else "Off"


## Switches an onoff / yesno setting (like Enter in the console editor).
func toggle(idx: int) -> void:
	var it: Dictionary = items[idx]
	var old := cur_value(it)
	if _typ(it) == "yesno":
		set_ini_value(idx, "0" if old.strip_edges() == "1" else "1")
	else:
		set_ini_value(idx, onoff_word(old, not is_on(old)))


## randmax part 3: mode 0 = default (comment out), 1 = on, 2 = off ("no"),
## 3 = value.
func randmax_set(idx: int, mode: int, val: String = "") -> void:
	var it: Dictionary = items[idx]
	if mode == 0:
		sf.rm_comment_code(it.key)
	else:
		var v := "" if mode == 1 else ("no" if mode == 2 else val.strip_edges())
		if it.li >= 0:
			sf.rm_set_line(it.li, it.key, v)
		else:
			sf.rm_set_code(it.key, v)
	_rebuild_keep(idx)
	_update_title()


## randmax part 1 / 2: a new line, below line item idx (kind 2) or at the
## end of the part (kind 1).
func randmax_insert(idx: int, text: String) -> void:
	if text.strip_edges() == "":
		return
	var it: Dictionary = items[idx]
	sf.rm_ensure_parts()
	var at: int = it.li + 1 if it.kind == 2 else sf.rm_part_end(it.part)
	sf.insert_line(at, text)
	build_items()
	var ni := -1
	for i in items.size():
		if items[i].kind == 2 and items[i].li == at:
			ni = i
	_fill_tree()
	_select(ni if ni >= 0 else idx)
	_update_title()


func randmax_change_line(idx: int, text: String) -> void:
	var it: Dictionary = items[idx]
	if text.strip_edges() == "":
		return
	sf.set_line(it.li, text)
	_rebuild_keep(idx)
	_update_title()


func randmax_delete_line(idx: int) -> void:
	var it: Dictionary = items[idx]
	if it.kind != 2:
		return
	sf.remove_line(it.li)
	_rebuild_keep(idx)
	_update_title()


## Del / "Vorgabe": back to the default.
func set_default(idx: int) -> void:
	if idx < 0 or idx >= items.size():
		return
	var it: Dictionary = items[idx]
	if it.kind == 2:
		_ask_yes(L.t("Zeile löschen?", "Delete the line?") + "\n\n" + raw_value(it), func(): randmax_delete_line(idx))
		return
	if it.kind != 1:
		return
	if cat.is_randmax():
		if it.part == 3 and it.li >= 0:
			randmax_set(idx, 0)
			_message(L.t("Auf die Vorgabe gesetzt (Zeile auskommentiert).", "Set to the default (line commented out)."), C_GREEN)
		else:
			_message(L.t("Steht schon auf der Vorgabe.", "Already at the default."), C_DIM)
		return
	var typ := _typ(it)
	if it.e < 0 or typ in ["secret", "readonly"]:
		_message(L.t("Hier gibt es keine Vorgabe.", "There is no default here."), C_DIM)
		return
	if it.li < 0:
		_message(L.t("Steht nicht in der Datei – es gilt schon die Vorgabe.", "Not in the file – the default applies already."), C_DIM)
		return
	set_ini_value(idx, cat.entries[it.e].def)
	_show_control()
	_message(L.t("Auf die Vorgabe gesetzt.", "Set to the default."), C_GREEN)


## After a change that moved lines: build the list again, keep the selection.
func _rebuild_keep(idx: int) -> void:
	var it: Dictionary = items[idx] if idx >= 0 and idx < items.size() else {}
	build_items()
	var ni := -1
	if not it.is_empty():
		for i in items.size():
			var o: Dictionary = items[i]
			if o.kind == it.kind and o.part == it.part and o.sect == it.sect and o.key == it.key and (o.kind != 2 or o.li == it.li):
				ni = i
				break
	if ni < 0:
		ni = clampi(idx, 0, items.size() - 1)
	if _signature() == _tree_sig:
		_refresh_values()
		sel = ni
	else:
		_fill_tree()
		_select(ni)


# ================================================================ the screen

func _box(c: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0, radius: int = 4, pad: int = 6) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.border_color = border
	b.set_border_width_all(bw)
	b.set_corner_radius_all(radius)
	b.content_margin_left = pad
	b.content_margin_right = pad
	b.content_margin_top = maxi(2, pad / 2)
	b.content_margin_bottom = maxi(2, pad / 2)
	return b


func _make_theme() -> void:
	var t := _theme
	for ty in ["Label", "Button", "CheckButton", "OptionButton", "LineEdit", "Tree", "PopupMenu", "RichTextLabel", "AcceptDialog", "ConfirmationDialog"]:
		t.set_color("font_color", ty, C_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("5d6a80"))
	t.set_color("default_color", "RichTextLabel", C_TEXT)
	t.set_stylebox("normal", "Button", _box(C_PANEL2, C_LINE, 1, 5, 12))
	t.set_stylebox("hover", "Button", _box(Color("1d2b4a"), C_ACCENT, 1, 5, 12))
	t.set_stylebox("pressed", "Button", _box(Color("2a3f70"), C_ACCENT, 1, 5, 12))
	t.set_stylebox("disabled", "Button", _box(Color("121a2a"), Color("1b2438"), 1, 5, 12))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), C_ACCENT, 2, 5, 12))
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		t.set_stylebox(s, "CheckButton", empty)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)
	t.set_color("font_pressed_color", "CheckButton", C_TEXT)
	t.set_stylebox("normal", "LineEdit", _box(Color("0a1019"), C_LINE, 1, 4, 8))
	t.set_stylebox("focus", "LineEdit", _box(Color(0, 0, 0, 0), C_ACCENT, 2, 4, 8))
	t.set_stylebox("read_only", "LineEdit", _box(Color("0f1624"), Color("1b2438"), 1, 4, 8))
	t.set_color("caret_color", "LineEdit", C_YELLOW)
	t.set_color("selection_color", "LineEdit", Color(0.29, 0.48, 0.94, 0.45))
	t.set_color("font_placeholder_color", "LineEdit", Color("5d6a80"))
	t.set_stylebox("panel", "Tree", _box(C_PANEL, C_LINE, 1, 4, 4))
	t.set_stylebox("focus", "Tree", empty)
	t.set_stylebox("selected", "Tree", _box(Color("223563"), Color(0, 0, 0, 0), 0, 3, 2))
	t.set_stylebox("selected_focus", "Tree", _box(Color("2b4380"), C_ACCENT, 1, 3, 2))
	t.set_stylebox("cursor", "Tree", empty)
	t.set_stylebox("cursor_unfocused", "Tree", empty)
	t.set_color("font_selected_color", "Tree", Color.WHITE)
	t.set_color("guide_color", "Tree", Color(0, 0, 0, 0))
	t.set_color("relationship_line_color", "Tree", Color(0, 0, 0, 0))
	t.set_constant("v_separation", "Tree", 5)
	t.set_constant("draw_guides", "Tree", 0)
	t.set_constant("draw_relationship_lines", "Tree", 0)
	t.set_stylebox("normal", "RichTextLabel", _box(C_PANEL, C_LINE, 1, 4, 14))
	t.set_stylebox("focus", "RichTextLabel", empty)
	t.set_stylebox("panel", "PopupMenu", _box(C_PANEL2, C_ACCENT, 1, 4, 6))
	t.set_stylebox("hover", "PopupMenu", _box(Color("2b4380"), Color(0, 0, 0, 0), 0, 3, 4))
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_stylebox("panel", "AcceptDialog", _box(C_PANEL, C_ACCENT, 1, 4, 14))
	t.set_stylebox("panel", "PanelContainer", _box(C_BG, Color(0, 0, 0, 0), 0, 0, 0))
	t.set_color("font_color", "TooltipLabel", C_TEXT)
	t.set_stylebox("panel", "TooltipPanel", _box(C_PANEL2, C_ACCENT, 1, 4, 8))
	t.set_stylebox("grabber", "VScrollBar", _box(Color("2a3754"), Color(0, 0, 0, 0), 0, 4, 4))
	t.set_stylebox("grabber_highlight", "VScrollBar", _box(Color("3a4c74"), Color(0, 0, 0, 0), 0, 4, 4))
	t.set_stylebox("scroll", "VScrollBar", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4, 2))
	t.set_constant("separation", "HSplitContainer", 8)


func _make_swatches() -> void:
	_swatches.clear()
	for c in VGA:
		var img := Image.create(28, 16, false, Image.FORMAT_RGBA8)
		img.fill(c)
		for x in 28:
			img.set_pixel(x, 0, Color("8a97ad"))
			img.set_pixel(x, 15, Color("8a97ad"))
		for y in 16:
			img.set_pixel(0, y, Color("8a97ad"))
			img.set_pixel(27, y, Color("8a97ad"))
		_swatches.append(ImageTexture.create_from_image(img))


func _build_ui() -> void:
	_make_theme()
	theme = _theme
	add_theme_stylebox_override("panel", _box(C_BG, Color(0, 0, 0, 0), 0, 0, 10))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# title line
	var top_pc := PanelContainer.new()
	top_pc.add_theme_stylebox_override("panel", _box(C_PANEL, C_LINE, 1, 4, 12))
	root.add_child(top_pc)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top_pc.add_child(top)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(_title)
	_changed_lbl = Label.new()
	_changed_lbl.add_theme_color_override("font_color", C_YELLOW)
	top.add_child(_changed_lbl)
	_btn_about = Button.new()
	_btn_about.pressed.connect(_show_about)
	_btn_about.focus_mode = Control.FOCUS_NONE
	top.add_child(_btn_about)

	# list | help
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(split)
	_tree = Tree.new()
	_tree.columns = 3
	_tree.hide_root = true
	_tree.select_mode = Tree.SELECT_ROW
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree.size_flags_stretch_ratio = 1.15
	_tree.custom_minimum_size = Vector2(380, 200)
	_tree.column_titles_visible = false
	_tree.set_column_expand(0, false)
	_tree.set_column_expand(1, true)
	_tree.set_column_expand(2, true)
	_tree.set_column_expand_ratio(1, 2)
	_tree.set_column_expand_ratio(2, 3)
	for c in 3:
		_tree.set_column_clip_content(c, true)
	_tree.item_selected.connect(_on_tree_selected)
	_tree.item_activated.connect(_on_tree_activated)
	split.add_child(_tree)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	split.add_child(right)
	_help = RichTextLabel.new()
	_help.bbcode_enabled = true
	_help.scroll_active = true
	_help.selection_enabled = true
	_help.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_help.custom_minimum_size = Vector2(320, 120)
	right.add_child(_help)
	var ctl_pc := PanelContainer.new()
	ctl_pc.add_theme_stylebox_override("panel", _box(C_PANEL2, C_ACCENT.darkened(0.35), 1, 4, 12))
	right.add_child(ctl_pc)
	var ctl_v := VBoxContainer.new()
	ctl_v.add_theme_constant_override("separation", 6)
	ctl_pc.add_child(ctl_v)
	_ctl_title = Label.new()
	_ctl_title.add_theme_color_override("font_color", C_DIM)
	ctl_v.add_child(_ctl_title)
	_ctl_box = VBoxContainer.new()
	_ctl_box.add_theme_constant_override("separation", 6)
	ctl_v.add_child(_ctl_box)
	_msg = Label.new()
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctl_v.add_child(_msg)

	# buttons
	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 10)
	root.add_child(bot)
	_btn_save = Button.new()
	_btn_save.pressed.connect(func(): save())
	bot.add_child(_btn_save)
	_btn_def = Button.new()
	_btn_def.pressed.connect(func(): set_default(sel))
	bot.add_child(_btn_def)
	_btn_ext = Button.new()
	_btn_ext.pressed.connect(func(): _ask_then("external"))
	bot.add_child(_btn_ext)
	_hint = Label.new()
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_color_override("font_color", C_DIM)
	_hint.clip_text = true
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bot.add_child(_hint)
	_btn_close = Button.new()
	_btn_close.pressed.connect(request_close)
	bot.add_child(_btn_close)

	# dialogs
	_dlg_save = ConfirmationDialog.new()
	_dlg_save.add_button("", true, "discard")
	_dlg_save.confirmed.connect(_on_save_dlg_ok)
	_dlg_save.custom_action.connect(_on_save_dlg_action)
	add_child(_dlg_save)
	_dlg_yes = ConfirmationDialog.new()
	_dlg_yes.confirmed.connect(func():
		if _yes_cb.is_valid():
			_yes_cb.call())
	add_child(_dlg_yes)
	_dlg_input = ConfirmationDialog.new()
	_input_edit = LineEdit.new()
	_input_edit.custom_minimum_size = Vector2(520, 0)
	_dlg_input.add_child(_input_edit)
	_dlg_input.register_text_enter(_input_edit)
	_dlg_input.confirmed.connect(func():
		if _input_cb.is_valid():
			_input_cb.call(_input_edit.text))
	add_child(_dlg_input)
	_set_texts()


func _set_texts() -> void:
	_btn_save.text = L.t("Speichern", "Save")
	_btn_save.tooltip_text = L.t("Strg+S – nur die geänderten Zeilen werden geschrieben", "Ctrl+S – only the changed lines are written")
	_btn_def.text = L.t("Vorgabe", "Default")
	_btn_def.tooltip_text = L.t("Entf – den gewählten Wert auf die Vorgabe setzen", "Del – set the chosen value to its default")
	_btn_ext.text = L.t("Im Texteditor öffnen", "Open in text editor")
	_btn_close.text = L.t("Schließen", "Close")
	_btn_close.tooltip_text = "Esc"
	_btn_about.text = L.t("Über die Datei", "About the file")
	_hint.text = L.t("Strg+S speichern · Strg +/− oder Strg+Mausrad Schrift · Esc schließen",
		"Ctrl+S save · Ctrl +/− or Ctrl+wheel text size · Esc close")
	_dlg_save.title = L.t("Ungespeicherte Änderungen", "Unsaved changes")
	_dlg_save.dialog_text = L.t("Änderungen speichern?", "Save the changes?")
	_dlg_save.ok_button_text = L.t("Speichern", "Save")
	_dlg_save.cancel_button_text = L.t("Abbrechen", "Cancel")
	for b in _dlg_save.get_ok_button().get_parent().get_children():
		if b is Button and b != _dlg_save.get_ok_button() and b != _dlg_save.get_cancel_button():
			b.text = L.t("Verwerfen", "Discard")
	_dlg_yes.title = L.t("Bitte bestätigen", "Please confirm")
	_dlg_yes.ok_button_text = L.t("Ja", "Yes")
	_dlg_yes.cancel_button_text = L.t("Nein", "No")
	_dlg_input.ok_button_text = L.t("Einfügen", "Insert")
	_dlg_input.cancel_button_text = L.t("Abbrechen", "Cancel")


func _apply_font() -> void:
	var fs := font_size
	_theme.default_font_size = fs
	for k in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
		_theme.set_font_size(k, "RichTextLabel", fs)
	_theme.set_font_size("font_size", "Tree", fs)
	_theme.set_font_size("title_button_font_size", "Tree", fs)
	_theme.set_font_size("font_size", "TooltipLabel", maxi(fs - 2, FONT_MIN))
	_theme.set_constant("v_separation", "Tree", maxi(4, fs / 3))
	_theme.set_constant("item_margin", "Tree", fs)
	if _tree != null:
		_tree.set_column_custom_minimum_width(0, _name_col_width())
	if sel >= 0 and _help != null:
		_show_help()


func _name_col_width() -> int:
	# as wide as the longest name, at most about 26 characters
	var w := 6
	for it in items:
		if it.kind == 1:
			w = maxi(w, it.key.length() + 1)
	w = mini(w, 26)
	return int(w * font_size * 0.62) + font_size * 2


func _update_title() -> void:
	var t := _l2(cat.title_de, cat.title_en)
	if t == "":
		t = file_path.get_file()
	_title.text = t + "  –  " + file_path
	_title.tooltip_text = file_path
	_changed_lbl.text = L.t("* geändert", "* changed") if sf.dirty else ""
	_btn_save.disabled = not sf.dirty


func _message(t: String, c: Color = C_DIM) -> void:
	if _msg == null:
		return
	_msg.text = t
	_msg.add_theme_color_override("font_color", c)
	_msg.visible = t != ""


# ---------------------------------------------------------------- tree

func _fill_tree() -> void:
	_selecting = true
	_tree.clear()
	_tree_items.clear()
	var root := _tree.create_item()
	var group: TreeItem = root
	var part_parent: TreeItem = null
	for i in items.size():
		var it: Dictionary = items[i]
		var ti: TreeItem
		if it.kind == 0:
			ti = _tree.create_item(root)
			group = ti
			part_parent = null
			ti.set_text(0, it.head)
			ti.set_metadata(0, i)
			for c in 3:
				ti.set_selectable(c, false)
				ti.set_custom_bg_color(c, Color("172341"))
				ti.set_custom_color(c, C_HEAD)
			ti.set_expand_right(0, true)
		elif it.kind == 2 and part_parent != null:
			ti = _tree.create_item(part_parent)
		else:
			ti = _tree.create_item(group)
			if it.kind == 1 and it.part in [1, 2]:
				part_parent = ti
		_tree_items.append(ti)
		if it.kind != 0:
			ti.set_metadata(0, i)
			_set_row(i, ti)
	_tree.set_column_custom_minimum_width(0, _name_col_width())
	_tree_sig = _signature()
	_selecting = false


## The shape of the list (kinds and names), to see if the tree still fits.
func _signature() -> String:
	var s := PackedStringArray()
	for it in items:
		s.append("%d/%s/%s/%s" % [it.kind, it.sect, it.key, it.head])
	return "|".join(s)


func _set_row(i: int, ti: TreeItem) -> void:
	var it: Dictionary = items[i]
	var sv := show_value(i)
	if it.kind == 2:
		ti.set_text(0, sv[0])
		ti.set_expand_right(0, true)
		ti.set_custom_color(0, C_YELLOW if is_changed(i) else C_GREEN)
		ti.set_tooltip_text(0, sv[0])
		return
	ti.set_text(0, it.key)
	ti.set_custom_color(0, C_TEXT)
	ti.set_text(1, sv[0])
	ti.set_custom_color(1, sv[1])
	ti.set_tooltip_text(1, sv[0])
	ti.set_icon(1, null)
	if _typ(it) == "color" and it.li >= 0:
		var v := raw_value(it)
		if v.is_valid_int() and int(v) >= 0 and int(v) <= 15:
			ti.set_icon(1, _swatches[int(v)])
			ti.set_icon_max_width(1, int(font_size * 1.4))
	var sh := ""
	if it.e >= 0:
		sh = _l2(cat.entries[it.e].short_de, cat.entries[it.e].short_en)
	ti.set_text(2, sh)
	ti.set_custom_color(2, C_DIM)
	ti.set_tooltip_text(2, sh)


func _refresh_values() -> void:
	if _signature() != _tree_sig:
		_fill_tree()
		if sel >= 0:
			_select(sel)
		return
	for i in items.size():
		if items[i].kind != 0 and _tree_items[i] != null:
			_set_row(i, _tree_items[i])
	if sel >= 0:
		_show_help()


func _select_first() -> void:
	for i in items.size():
		if items[i].kind != 0:
			_select(i)
			return
	sel = -1
	_show_help()
	_show_control()


func _select(i: int) -> void:
	if i < 0 or i >= items.size() or items[i].kind == 0:
		sel = -1
		_show_help()
		_show_control()
		return
	sel = i
	var ti: TreeItem = _tree_items[i]
	if ti != null:
		_selecting = true
		ti.select(0)
		_tree.scroll_to_item(ti, true)
		_selecting = false
	_show_help()
	_show_control()


func _on_tree_selected() -> void:
	if _selecting:
		return
	var ti := _tree.get_selected()
	if ti == null:
		return
	var i: int = ti.get_metadata(0)
	var sig := _tree_sig
	_commit_pending()
	_message("")
	if _tree_sig != sig:
		_select(i)
		return
	sel = i
	_show_help()
	_show_control()


## Enter / double click: switch on/off at once, otherwise into the control.
func _on_tree_activated() -> void:
	if sel < 0:
		return
	var it: Dictionary = items[sel]
	var typ := _typ(it)
	if it.kind == 1 and not cat.is_randmax() and typ in ["onoff", "yesno"]:
		toggle(sel)
		_show_control()
		return
	for c in _ctl_box.get_children():
		var f := _first_focusable(c)
		if f != null:
			f.grab_focus()
			if f is OptionButton:
				(f as OptionButton).show_popup()
			return


func _first_focusable(n: Node) -> Control:
	if n is LineEdit or n is OptionButton or n is SpinBox or n is CheckButton:
		if n is SpinBox:
			return (n as SpinBox).get_line_edit()
		return n
	for c in n.get_children():
		var f := _first_focusable(c)
		if f != null:
			return f
	return null


# ---------------------------------------------------------------- help

static func _esc(s: String) -> String:
	return s.replace("[", "\u0001").replace("]", "[rb]").replace("\u0001", "[lb]")


func _paras(s: String) -> String:
	return _esc(s).replace("\n", "\n\n")


func _c(c: Color) -> String:
	return "#" + c.to_html(false)


func _show_help() -> void:
	if _help == null:
		return
	if sel < 0 or sel >= items.size():
		_show_about()
		return
	var it: Dictionary = items[sel]
	var e: int = it.e
	var big := font_size + 4
	var t := ""
	if it.kind == 2:
		t += "[font_size=%d][b]%s[/b][/font_size]\n\n" % [big, _esc(_l2("Zeile in Teil 1 (geschützter Friendly Code)", "line of part 1 (protected friendly code)") if it.part == 1 else _l2("Planetenzeile in Teil 2", "planet line of part 2"))]
		t += "[color=%s]%s[/color]\n\n" % [_c(C_GREEN), _esc(raw_value(it))]
		t += "[color=%s]%s[/color]" % [_c(C_DIM), _esc(_l2("Unten ändern und mit Enter übernehmen; „Neue Zeile“ fügt eine Zeile darunter ein, „Zeile löschen“ (Entf) nimmt sie heraus. Die Erklärung steht beim Eintrag über diesen Zeilen.",
			"Change it below and press Enter; “New line” adds a line below, “Delete line” (Del) takes it out. The explanation is at the entry above these lines."))]
		if e >= 0:
			t += "\n\n" + _paras(_l2(cat.entries[e].help_de, cat.entries[e].help_en))
		_help.text = t
		_help.scroll_to_line(0)
		return
	t += "[font_size=%d][b]%s[/b][/font_size]" % [big, _esc(it.key)]
	if it.sect != "":
		t += "   [color=%s]%s[/color]" % [_c(C_DIM), _esc("[" + it.sect + "]")]
	t += "\n"
	if e < 0:
		t += "\n" + _esc(_l2("Zu diesem Eintrag gibt es keine Beschreibung. Er wird so gelassen, wie er ist, kann aber als Text geändert werden.",
			"There is no description for this entry. It is kept as it is, but can be changed as text."))
		_help.text = t
		_help.scroll_to_line(0)
		return
	var en: Dictionary = cat.entries[e]
	var sh := _l2(en.short_de, en.short_en)
	if sh != "":
		t += "[color=%s]%s[/color]\n" % [_c(C_CYAN), _esc(sh)]
	t += "\n[color=%s]%s %s" % [_c(C_DIM), _esc(_l2("Art:", "Kind:")), _esc(type_text(e))]
	if en.def != "":
		t += "\n" + _esc(_l2("Vorgabe: ", "Default: ") + en.def)
	if it.li < 0 and en.typ != "lines":
		t += "\n" + _esc(_l2("Steht nicht in der Datei – es gilt die Vorgabe.", "Not in the file – the default applies."))
	t += "[/color]\n\n"
	var h := _l2(en.help_de, en.help_en)
	if h != "":
		t += _paras(h) + "\n"
	var ef := _l2(en.effect_de, en.effect_en)
	if ef != "":
		t += "\n[color=%s][b]%s[/b][/color]\n%s\n" % [_c(C_YELLOW), _esc(_l2("Was sich ändert:", "What changes:")), _paras(ef)]
	if en.example != "":
		t += "\n[color=%s][b]%s[/b][/color]\n" % [_c(C_YELLOW), _esc(_l2("Beispiel:", "Example:"))]
		for l in en.example.split("\n"):
			t += "[indent][color=%s]%s[/color][/indent]\n" % [_c(C_GREEN), _esc(l)]
	_help.text = t
	_help.scroll_to_line(0)


func _show_about() -> void:
	if _help == null:
		return
	var t := "[font_size=%d][b]%s[/b][/font_size]\n\n" % [font_size + 4, _esc(_l2(cat.title_de, cat.title_en) if _l2(cat.title_de, cat.title_en) != "" else file_path.get_file())]
	var intro := _l2(cat.intro_de, cat.intro_en)
	if intro == "":
		intro = _l2("Zu dieser Datei gibt es keine Beschreibung.", "There is no description for this file.")
	t += _paras(intro) + "\n\n"
	t += "[color=%s]%s%s[/color]\n\n" % [_c(C_DIM), _esc(_l2("Datei: ", "File: ")), _esc(file_path)]
	t += "[color=%s]%s[/color]" % [_c(C_DIM), _esc(_l2("Gespeichert wird nur, was geändert wurde: der Wert in seiner eigenen Zeile. Bemerkungen und Reihenfolge bleiben. Vor dem ersten Speichern legt der Editor eine Kopie der alten Datei als ",
		"Only what was changed is saved: the value in its own line. Remarks and order stay. Before the first save the editor keeps a copy of the old file as ") + file_path.get_file() + ".suite-bak" + _l2(" an.", "."))]
	_help.text = t
	_help.scroll_to_line(0)


# ---------------------------------------------------------------- controls

func _clear_controls() -> void:
	_pending = Callable()
	for c in _ctl_box.get_children():
		_ctl_box.remove_child(c)
		c.queue_free()


func _row() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_ctl_box.add_child(h)
	return h


func _label(text: String, c: Color = C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	return b


func _show_control() -> void:
	if _ctl_box == null:
		return
	_clear_controls()
	_btn_def.disabled = true
	if sel < 0 or sel >= items.size() or items[sel].kind == 0:
		_ctl_title.text = L.t("Eine Einstellung in der Liste wählen.", "Choose a setting in the list.")
		return
	var it: Dictionary = items[sel]
	var typ := _typ(it)
	_ctl_title.text = (it.key if it.kind == 1 else _l2("Zeile", "Line")) + "  –  " + L.t("ändern:", "change:")
	if cat.is_randmax():
		_controls_randmax(it, typ)
	else:
		_controls_ini(it, typ)


func _controls_ini(it: Dictionary, typ: String) -> void:
	var idx := sel
	var cur := cur_value(it)
	if typ == "secret":
		_row().add_child(_label("•••   " + L.t("(geheim – wird hier weder gezeigt noch geändert)", "(secret – neither shown nor changed here)"), C_DIM))
		return
	if typ == "readonly":
		var r := _row()
		var le := LineEdit.new()
		le.text = cur
		le.editable = false
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(le)
		_ctl_box.add_child(_label(L.t("Diesen Wert setzt das Programm selbst – hier nicht änderbar.", "The program sets this value itself – not changed here."), C_DIM))
		return
	_btn_def.disabled = it.e < 0 or it.li < 0
	match typ:
		"onoff", "yesno":
			var cb := CheckButton.new()
			var on := is_on(cur) if typ == "onoff" else cur.strip_edges() == "1"
			cb.button_pressed = on
			cb.text = _onoff_text(typ, cur, on)
			cb.toggled.connect(func(p: bool):
				var old := cur_value(items[idx])
				if typ == "yesno":
					set_ini_value(idx, "1" if p else "0")
				else:
					set_ini_value(idx, onoff_word(old, p))
				cb.text = _onoff_text(typ, cur_value(items[idx]), p)
				_btn_def.disabled = items[idx].e < 0 or items[idx].li < 0)
			_row().add_child(cb)
			_ctl_box.add_child(_label(L.t("Enter oder Doppelklick in der Liste schaltet ebenfalls um.", "Enter or a double click in the list switches it as well."), C_DIM))
		"int":
			var en: Dictionary = cat.entries[it.e]
			var sb := SpinBox.new()
			sb.min_value = en.imin if en.imin != _Cat.NO_MIN else -999999999
			sb.max_value = en.imax if en.imax != _Cat.NO_MAX else 999999999
			sb.step = 1
			sb.rounded = true
			sb.custom_minimum_size = Vector2(font_size * 9, 0)
			sb.select_all_on_focus = true
			if cur.strip_edges().is_valid_int():
				sb.set_value_no_signal(int(cur))
			sb.value_changed.connect(func(v: float):
				set_ini_value(idx, str(int(v)))
				_btn_def.disabled = false)
			var r := _row()
			r.add_child(sb)
			if en.imin != _Cat.NO_MIN:
				r.add_child(_label("%d – %d" % [en.imin, en.imax], C_DIM))
			if not cur.strip_edges().is_valid_int() and cur != "":
				_ctl_box.add_child(_label(L.t("Steht jetzt in der Datei: ", "Now in the file: ") + cur, C_RED))
		"choice":
			var ob := OptionButton.new()
			var ch: PackedStringArray = cat.entries[it.e].choices
			var at := -1
			for k in ch.size():
				ob.add_item(ch[k], k)
				if ch[k].nocasecmp_to(cur.strip_edges()) == 0:
					at = k
			if at < 0 and cur != "":
				ob.add_item(cur + "  " + L.t("(unbekannt)", "(unknown)"), ch.size())
				at = ch.size()
			ob.select(at)
			ob.item_selected.connect(func(k: int):
				if k < ch.size():
					set_ini_value(idx, ch[k])
					_btn_def.disabled = false)
			_row().add_child(ob)
		"color":
			var ob := OptionButton.new()
			for k in 16:
				ob.add_icon_item(_swatches[k], "%d  %s" % [k, color_name(k)], k)
			var n := int(cur) if cur.strip_edges().is_valid_int() else -1
			ob.select(n if n >= 0 and n <= 15 else -1)
			ob.item_selected.connect(func(k: int):
				set_ini_value(idx, str(k))
				_btn_def.disabled = false)
			ob.custom_minimum_size = Vector2(font_size * 14, 0)
			_row().add_child(ob)
		_:
			_text_control(idx, cur, func(v: String): set_ini_value(idx, v.strip_edges()))


func _onoff_text(typ: String, cur: String, on: bool) -> String:
	if typ == "yesno":
		return (L.t("an", "on") if on else L.t("aus", "off")) + "   (" + ("1" if on else "0") + ")"
	return (L.t("an", "on") if on else L.t("aus", "off")) + "   (" + onoff_word(cur, on) + ")"


## A line of text with a check; Enter or the button takes it.
func _text_control(idx: int, cur: String, apply: Callable) -> void:
	var it: Dictionary = items[idx]
	var r := _row()
	var le := LineEdit.new()
	le.text = cur
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.placeholder_text = type_text(it.e)
	r.add_child(le)
	var take := func() -> bool:
		var why := validate(it.e, le.text)
		if why != "":
			_message(why, C_RED)
			return false
		var nv := le.text.strip_edges()
		var li: int = items[idx].li
		if (li >= 0 and nv != raw_value(items[idx])) or (li < 0 and nv != cur_value(items[idx])):
			apply.call(nv)
			_message(L.t("Übernommen.", "Taken."), C_GREEN)
		_pending = Callable()
		return true
	le.text_submitted.connect(func(_t: String): take.call())
	le.text_changed.connect(func(_t: String):
		_pending = take
		_live_check(it.e, le.text))
	r.add_child(_button(L.t("Übernehmen", "Take"), func(): take.call()))
	var hint := type_text(it.e)
	if it.e >= 0 and cat.entries[it.e].example != "":
		hint += "   ·   " + L.t("Beispiel: ", "Example: ") + cat.entries[it.e].example.split("\n")[0]
	_ctl_box.add_child(_label(hint, C_DIM))


func _live_check(e: int, text: String) -> void:
	var why := validate(e, text)
	if why != "":
		_message(why, C_RED)
	else:
		_message("")


func _commit_pending() -> bool:
	if _pending.is_valid():
		var f := _pending
		_pending = Callable()
		return f.call()
	return true


func _controls_randmax(it: Dictionary, typ: String) -> void:
	var idx := sel
	if it.kind == 2:
		_btn_def.disabled = false
		var r := _row()
		var le := LineEdit.new()
		le.text = raw_value(it)
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(le)
		var take := func() -> bool:
			if le.text.strip_edges() != "" and le.text != raw_value(items[idx]):
				randmax_change_line(idx, le.text)
				_message(L.t("Übernommen.", "Taken."), C_GREEN)
			_pending = Callable()
			return true
		le.text_submitted.connect(func(_t: String): take.call())
		le.text_changed.connect(func(_t: String): _pending = take)
		r.add_child(_button(L.t("Übernehmen", "Take"), func(): take.call()))
		var r2 := _row()
		r2.add_child(_button(L.t("Neue Zeile", "New line"), func():
			_ask_input(L.t("Neue Zeile unter dieser", "New line below this one"), func(t: String): randmax_insert(idx, t))))
		r2.add_child(_button(L.t("Zeile löschen", "Delete line"), func(): set_default(idx)))
		return
	if it.part in [1, 2]:
		var r := _row()
		r.add_child(_button(L.t("Neue Zeile", "New line"), func():
			_ask_input(L.t("Neue Zeile am Ende von Teil ", "New line at the end of part ") + str(it.part), func(t: String): randmax_insert(idx, t))))
		r.add_child(_label(L.t("Die Zeilen stehen darunter in der Liste; dort einzeln ändern oder löschen.", "The lines are below in the list; change or delete them there."), C_DIM))
		return
	_btn_def.disabled = it.li < 0
	var v := raw_value(it)
	var mode := 0
	if it.li < 0:
		mode = 0
	elif v == "":
		mode = 1
	elif v.nocasecmp_to("no") == 0:
		mode = 2
	else:
		mode = 3
	var ob := OptionButton.new()
	ob.add_item(L.t("Vorgabe (Zeile auskommentieren)", "default (comment the line out)"), 0)
	ob.add_item(L.t("an (ohne Wert)", "on (no value)"), 1)
	ob.add_item(L.t("aus (\"no\")", "off (\"no\")"), 2)
	var with_val := typ != "flag" or mode == 3
	if with_val:
		ob.add_item(L.t("Wert:", "value:"), 3)
	ob.select(mode)
	var r := _row()
	r.add_child(ob)
	var le := LineEdit.new()
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.text = v if mode == 3 else ""
	le.placeholder_text = type_text(it.e)
	le.editable = mode == 3
	le.visible = with_val
	r.add_child(le)
	var take := func() -> bool:
		var why := validate(it.e, le.text)
		if le.text.strip_edges() == "":
			why = L.t("Bitte einen Wert eingeben (oder „an“ wählen).", "Please enter a value (or choose “on”).")
		if why != "":
			_message(why, C_RED)
			return false
		if le.text.strip_edges() != raw_value(items[idx]) or items[idx].li < 0:
			randmax_set(idx, 3, le.text)
			_message(L.t("Übernommen.", "Taken."), C_GREEN)
		_pending = Callable()
		return true
	var bt := _button(L.t("Übernehmen", "Take"), func(): take.call())
	bt.visible = with_val
	bt.disabled = mode != 3
	r.add_child(bt)
	ob.item_selected.connect(func(k: int):
		le.editable = k == 3
		bt.disabled = k != 3
		if k == 3:
			if le.text == "" and it.e >= 0:
				le.text = cat.entries[it.e].def
			le.grab_focus()
			_pending = take
			return
		randmax_set(idx, k)
		_btn_def.disabled = k == 0)
	le.text_submitted.connect(func(_t: String): take.call())
	le.text_changed.connect(func(_t: String):
		_pending = take
		_live_check(it.e, le.text))
	_ctl_box.add_child(_label(type_text(it.e), C_DIM))


# ---------------------------------------------------------------- dialogs

func _ask_yes(q: String, cb: Callable) -> void:
	_yes_cb = cb
	_dlg_yes.dialog_text = q
	_dlg_yes.popup_centered()


func _ask_input(title: String, cb: Callable) -> void:
	_input_cb = cb
	_dlg_input.title = title
	_input_edit.text = ""
	_dlg_input.popup_centered()
	_input_edit.grab_focus()


func _ask_then(what: String) -> void:
	if not _commit_pending():
		return
	if not sf.dirty:
		_finish(what)
		return
	_after_dialog = what
	_set_texts()
	_dlg_save.popup_centered()


func _on_save_dlg_ok() -> void:
	if save():
		_finish(_after_dialog)


func _on_save_dlg_action(action: StringName) -> void:
	if action == &"discard":
		_dlg_save.hide()
		sf.dirty = false
		_finish(_after_dialog)


func _finish(what: String) -> void:
	if what == "external":
		open_external.emit(file_path)
	closed.emit(saved_once)


# ---------------------------------------------------------------- keys

func _any_dialog() -> bool:
	return _dlg_save.visible or _dlg_yes.visible or _dlg_input.visible


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _any_dialog():
		return
	if event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		if k.ctrl_pressed or k.meta_pressed:
			match k.keycode:
				KEY_S:
					save()
					get_viewport().set_input_as_handled()
				KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
					font_size += 1
					get_viewport().set_input_as_handled()
				KEY_MINUS, KEY_KP_SUBTRACT:
					font_size -= 1
					get_viewport().set_input_as_handled()
				KEY_0, KEY_KP_0:
					font_size = 16
					get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.ctrl_pressed:
		var m := event as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_WHEEL_UP:
			font_size += 1
			get_viewport().set_input_as_handled()
		elif m.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			font_size -= 1
			get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _any_dialog():
		return
	var k := event as InputEventKey
	if k == null or not k.pressed:
		return
	if k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		request_close()
	elif k.keycode == KEY_DELETE and _tree.has_focus():
		get_viewport().set_input_as_handled()
		set_default(sel)
	elif k.keycode == KEY_F1:
		get_viewport().set_input_as_handled()
		_show_about()
