# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
class_name IniDoc
extends RefCounted
## VPA64SUITE.INI and other small INI files, read and changed line by line.
##
## Like the console suite (PutStr): a changed value replaces just its own line,
## every other line - remarks, blank lines, order - stays as it is.  A new key
## goes to the end of its section, a new section to the end of the file.
## Nothing is written when the value is unchanged.  Keys and sections ignore
## case.  The file keeps its line ends and its encoding (UTF-8 when it is valid
## UTF-8 with non-ASCII letters, else Windows-1252).

var path: String = ""
var lines: PackedStringArray = PackedStringArray()
var crlf: bool = true
var utf8: bool = false


static func decode_bytes(b: PackedByteArray) -> Dictionary:
	## {"text": String, "utf8": bool}
	var has_hi := false
	for c in b:
		if c >= 128:
			has_hi = true
			break
	if not has_hi:
		return {"text": b.get_string_from_ascii(), "utf8": false}
	var s := b.get_string_from_utf8()
	# get_string_from_utf8 replaces broken sequences; compare lengths roughly
	if s.to_utf8_buffer() == b:
		return {"text": s, "utf8": true}
	var cp1252 := [0x20AC,0x81,0x201A,0x192,0x201E,0x2026,0x2020,0x2021,0x2C6,0x2030,0x160,0x2039,0x152,0x8D,0x17D,0x8F,
		0x90,0x2018,0x2019,0x201C,0x201D,0x2022,0x2013,0x2014,0x2DC,0x2122,0x161,0x203A,0x153,0x9D,0x17E,0x178]
	var out := ""
	for c in b:
		if c >= 0x80 and c <= 0x9F:
			out += String.chr(cp1252[c - 0x80])
		else:
			out += String.chr(c)
	return {"text": out, "utf8": false}


static func encode_text(s: String, as_utf8: bool) -> PackedByteArray:
	if as_utf8:
		return s.to_utf8_buffer()
	var out := PackedByteArray()
	for i in s.length():
		var c := s.unicode_at(i)
		match c:
			0x20AC: c = 0x80
			0x201E: c = 0x84
			0x2026: c = 0x85
			0x201C: c = 0x93
			0x201D: c = 0x94
			0x2013: c = 0x96
			0x2014: c = 0x97
		if c > 255:
			c = 63
		out.append(c)
	return out


func load_file(p: String) -> bool:
	path = p
	lines = PackedStringArray()
	crlf = true
	utf8 = false
	if not FileAccess.file_exists(p):
		return false
	var b := FileAccess.get_file_as_bytes(p)
	var d := decode_bytes(b)
	var text: String = d["text"]
	utf8 = d["utf8"]
	crlf = text.find("\r\n") >= 0 or text == ""
	text = text.replace("\r\n", "\n")
	if text.ends_with("\n"):
		text = text.substr(0, text.length() - 1)
	if text != "":
		lines = text.split("\n")
	return true


func save() -> bool:
	var nl := "\r\n" if crlf else "\n"
	var text := nl.join(lines)
	if lines.size() > 0:
		text += nl
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(encode_text(text, utf8))
	f.close()
	return true


static func _is_section(t: String) -> bool:
	return t.begins_with("[") and t.find("]") > 0


static func _section_name(t: String) -> String:
	return t.substr(1, t.find("]") - 1)


func _key_of(t: String) -> String:
	if t == "" or t.begins_with(";") or t.begins_with("#") or t.begins_with("["):
		return ""
	var p := t.find("=")
	if p <= 0:
		return ""
	return t.substr(0, p).strip_edges()


func get_value(section: String, key: String, def: String = "") -> String:
	var sec := ""
	for raw in lines:
		var t := raw.strip_edges()
		if _is_section(t):
			sec = _section_name(t)
			continue
		if sec.to_lower() != section.to_lower():
			continue
		var k := _key_of(t)
		if k != "" and k.to_lower() == key.to_lower():
			return t.substr(t.find("=") + 1).strip_edges()
	return def


func has_value(section: String, key: String) -> bool:
	return get_value(section, key, "\u0001") != "\u0001"


func get_int(section: String, key: String, def: int) -> int:
	var v := get_value(section, key, "")
	return int(v) if v.is_valid_int() else def


func get_bool(section: String, key: String, def: bool) -> bool:
	var v := get_value(section, key, "").to_lower()
	if v == "":
		return def
	return not (v == "0" or v == "false" or v == "no" or v == "off")


func sections() -> PackedStringArray:
	var out := PackedStringArray()
	for raw in lines:
		var t := raw.strip_edges()
		if _is_section(t):
			out.append(_section_name(t))
	return out


## PutStr of the console suite.  Saves at once; returns false if not writable.
func put(section: String, key: String, val: String) -> bool:
	if has_value(section, key):
		if get_value(section, key) == val:
			return true
	elif val == "":
		return true
	var sec := -1
	var last := -1
	var done := false
	for i in lines.size():
		var t := lines[i].strip_edges()
		if _is_section(t):
			if sec >= 0:
				break
			if _section_name(t).to_lower() == section.to_lower():
				sec = i
				last = i
		elif sec >= 0:
			if t != "" and not t.begins_with(";") and not t.begins_with("#"):
				last = i
				var k := _key_of(t)
				if k != "" and k.to_lower() == key.to_lower():
					lines[i] = key + "=" + val
					done = true
					break
	if not done:
		if sec < 0:
			if lines.size() > 0 and lines[lines.size() - 1].strip_edges() != "":
				lines.append("")
			lines.append("[" + section + "]")
			lines.append(key + "=" + val)
		else:
			lines.insert(last + 1, key + "=" + val)
	return save()


## 0.57: takes one line "key=..." out of a section
func remove_key(section: String, key: String) -> bool:
	var sec := ""
	for i in lines.size():
		var t := lines[i].strip_edges()
		if _is_section(t):
			sec = _section_name(t)
		elif sec.to_lower() == section.to_lower() and _key_of(t).to_lower() == key.to_lower():
			lines.remove_at(i)
			return save()
	return true


## takes a section out (its header and its keys; remarks above it stay)
func remove_section(section: String) -> void:
	var out := PackedStringArray()
	var skip := false
	for raw in lines:
		var t := raw.strip_edges()
		if _is_section(t):
			skip = _section_name(t).to_lower() == section.to_lower()
			if skip:
				continue
		if skip and (_key_of(t) != "" or t == ""):
			continue
		if skip and (t.begins_with(";") or t.begins_with("#")):
			skip = false
		out.append(raw)
	lines = out


## renames a section header (for renumbering [GameN])
func rename_section(old_name: String, new_name: String) -> void:
	for i in lines.size():
		var t := lines[i].strip_edges()
		if _is_section(t) and _section_name(t).to_lower() == old_name.to_lower():
			lines[i] = "[" + new_name + "]"
			return
