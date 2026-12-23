# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
class_name SettingsCatalog
extends RefCounted
## The settings catalogue of one kind of file (help/<file>.cat, format:
## help/FORMAT.txt).  Same logic as LoadCatalogue in src/suite/suiteedit.pas.
##
## Each entry is a Dictionary:
##   sect, key          ini: section pattern and key; randmax: code ("part1"/"part2")
##   typ                onoff, yesno, int, text, path, choice, color, days7, time,
##                      flag, flagint, flagtext, lines, secret, readonly
##   imin, imax         limits of int / flagint (NO_MIN / NO_MAX = none)
##   choices            PackedStringArray of choice
##   def                default value
##   short_de, short_en, help_de, help_en, effect_de, effect_en, example
##                      (paragraphs separated by "\n")
##   group_de, group_en

const NO_MIN := -2147483647
const NO_MAX := 2147483647

var entries: Array = []
var file := ""            # @file
var format := "ini"       # @format: ini | randmax
var title_de := ""
var title_en := ""
var intro_de := ""
var intro_en := ""
var path := ""


static func _add_para(s: String, p: String) -> String:
	return p if s == "" else s + "\n" + p


func load_file(fn: String) -> bool:
	entries.clear()
	file = ""
	format = "ini"
	title_de = ""
	title_en = ""
	intro_de = ""
	intro_en = ""
	path = fn
	if not FileAccess.file_exists(fn):
		return false
	var fa := FileAccess.open(fn, FileAccess.READ)
	if fa == null:
		return false
	var raw := fa.get_buffer(fa.get_length())
	fa.close()
	var text := raw.get_string_from_utf8()
	# 0.57: a BOM is U+FEFF.  Never as a literal "\ufeff": the export stores the
	# scripts as binary tokens and that literal comes back as "" - so in the .exe
	# every line lost its first character, no catalogue was read, and
	# randmax.ini was not shown at all.
	var bom := String.chr(0xFEFF)
	if text.begins_with(bom):
		text = text.substr(1)
	var g_de := ""
	var g_en := ""
	var cur: Dictionary = {}
	for line0 in text.split("\n"):
		var line: String = line0.trim_suffix("\r")
		if line.begins_with(bom):
			line = line.substr(1)
		var tl := line.strip_edges()
		if tl == "" or tl.begins_with("#"):
			continue
		if line.begins_with("@"):
			var p := line.find(" ")
			if p < 0:
				continue
			var f1 := line.substr(0, p).to_lower()
			var v := line.substr(p + 1).strip_edges()
			match f1:
				"@file": file = v
				"@format": format = v.to_lower()
				"@title.de": title_de = v
				"@title.en": title_en = v
				"@intro.de": intro_de = _add_para(intro_de, v)
				"@intro.en": intro_en = _add_para(intro_en, v)
				"@group":
					var q := v.find("|")
					if q >= 0:
						g_de = v.substr(0, q).strip_edges()
						g_en = v.substr(q + 1).strip_edges()
					else:
						g_de = v
						g_en = v
			continue
		if line.begins_with("== "):
			var v := line.substr(3).strip_edges()
			var p := v.find("/")
			cur = {
				"sect": v.substr(0, p) if p >= 0 else "",
				"key": v.substr(p + 1) if p >= 0 else v,
				"typ": "text", "imin": NO_MIN, "imax": NO_MAX,
				"choices": PackedStringArray(), "def": "",
				"short_de": "", "short_en": "", "help_de": "", "help_en": "",
				"effect_de": "", "effect_en": "", "example": "",
				"group_de": g_de, "group_en": g_en,
			}
			entries.append(cur)
			continue
		if cur.is_empty():
			continue
		var p := line.find(":")
		if p < 0:
			continue
		var f1 := line.substr(0, p).strip_edges().to_lower()
		var v := line.substr(p + 1).strip_edges()
		match f1:
			"type":
				var parts := v.split(" ", false)
				if parts.is_empty():
					continue
				cur.typ = parts[0].to_lower()
				if cur.typ == "int" or cur.typ == "flagint":
					if parts.size() > 1:
						cur.imin = _to_int_def(parts[1], NO_MIN)
					if parts.size() > 2:
						cur.imax = _to_int_def(parts[2], NO_MAX)
				elif cur.typ == "choice":
					var ch := PackedStringArray()
					for c in v.substr(6).strip_edges().split("|"):
						ch.append(c.strip_edges())
					cur.choices = ch
			"default": cur.def = v
			"short.de": cur.short_de = v
			"short.en": cur.short_en = v
			"de": cur.help_de = _add_para(cur.help_de, v)
			"en": cur.help_en = _add_para(cur.help_en, v)
			"effect.de": cur.effect_de = _add_para(cur.effect_de, v)
			"effect.en": cur.effect_en = _add_para(cur.effect_en, v)
			"example": cur.example = _add_para(cur.example, v)
	return true


static func _to_int_def(s: String, d: int) -> int:
	s = s.strip_edges()
	return s.to_int() if s.is_valid_int() else d


## Does a section / key of the file match the pattern of an entry?
## An exact name first (VPA64.INI has a real key "HighLight*"), then a
## pattern ending in "*" matches every name that starts like that.
static func match_pattern(pat: String, s: String) -> bool:
	if pat.nocasecmp_to(s) == 0:
		return true
	if pat != "" and pat.ends_with("*"):
		var n := pat.length() - 1
		return pat.substr(0, n).nocasecmp_to(s.substr(0, n)) == 0
	return false


## Index of the first entry matching section and key, -1 = none.
func find_entry(sect: String, key: String) -> int:
	for i in entries.size():
		if match_pattern(entries[i].sect, sect) and match_pattern(entries[i].key, key):
			return i
	return -1


func is_randmax() -> bool:
	return format == "randmax"
