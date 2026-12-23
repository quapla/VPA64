# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
class_name SettingsFile
extends RefCounted
## One settings file as lines, edited line by line (src/suite/suiteedit.pas,
## LoadFile / SaveFile / Ini* / Rm*).
##
## The file is never rewritten as a whole: a changed value replaces only the
## value part of its own line; remarks, blank lines, spacing and order stay.
## Encoding: valid UTF-8 with non-ASCII characters = UTF-8, otherwise
## Windows-1252 / Latin-1 (a pure ASCII file stays ANSI, as VPA reads it).
## The line end (CRLF / LF) is kept.  Before the first save a copy of the
## file as it was is kept as <file>.suite-bak.
## Lines that were not changed are written back byte for byte.

var path := ""
var lines: PackedStringArray = PackedStringArray()
var utf8 := false
var crlf := true
var dirty := false
var exists := false

var _raw: Array = []          # original bytes of each line (null for new lines)
var _orig: PackedStringArray = PackedStringArray()   # decoded text of _raw

const _CP1252 := [0x20AC, 0x81, 0x201A, 0x192, 0x201E, 0x2026, 0x2020, 0x2021,
	0x2C6, 0x2030, 0x160, 0x2039, 0x152, 0x8D, 0x17D, 0x8F,
	0x90, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014,
	0x2DC, 0x2122, 0x161, 0x203A, 0x153, 0x9D, 0x17E, 0x178]


# ------------------------------------------------------------------ encoding

static func is_utf8(b: PackedByteArray) -> bool:
	var i := 0
	var n := b.size()
	while i < n:
		var c := b[i]
		var k := 0
		if c < 0x80:
			k = 0
		elif (c & 0xE0) == 0xC0:
			k = 1
		elif (c & 0xF0) == 0xE0:
			k = 2
		elif (c & 0xF8) == 0xF0:
			k = 3
		else:
			return false
		if i + k >= n and k > 0:
			return false
		while k > 0:
			i += 1
			if (b[i] & 0xC0) != 0x80:
				return false
			k -= 1
		i += 1
	return true


## Bytes of a line as text (like U() of the suite: UTF-8 if it is valid
## UTF-8, otherwise Windows-1252).
static func decode(b: PackedByteArray) -> String:
	if is_utf8(b):
		return b.get_string_from_utf8()
	var s := ""
	for c in b:
		if c >= 0x80 and c <= 0x9F:
			s += String.chr(_CP1252[c - 0x80])
		elif c == 0:
			s += "?"
		else:
			s += String.chr(c)
	return s


## Text of a line as bytes in the encoding of the file.
func encode(s: String) -> PackedByteArray:
	if utf8:
		return s.to_utf8_buffer()
	var r := PackedByteArray()
	for i in s.length():
		var c := s.unicode_at(i)
		if c > 255 or (c >= 0x80 and c <= 0x9F):
			var k := _CP1252.find(c)
			c = 0x80 + k if k >= 0 else (c if c <= 255 else 0x3F)
		r.append(c)
	return r


# ------------------------------------------------------------------ load / save

func load_file(fn: String) -> bool:
	path = fn
	lines = PackedStringArray()
	_raw = []
	_orig = PackedStringArray()
	dirty = false
	var raw := PackedByteArray()
	exists = FileAccess.file_exists(fn)
	if exists:
		var fa := FileAccess.open(fn, FileAccess.READ)
		if fa == null:
			return false
		raw = fa.get_buffer(fa.get_length())
		fa.close()
	# CRLF if there is one (or the file is empty: Windows style)
	crlf = raw.is_empty()
	var hi := false
	for i in raw.size():
		if raw[i] == 13 and i + 1 < raw.size() and raw[i + 1] == 10:
			crlf = true
		if raw[i] > 127:
			hi = true
		if crlf and hi:
			break
	utf8 = hi and is_utf8(raw)
	# split like TStringList.Text: CR, LF and CRLF end a line
	var start := 0
	var i := 0
	var n := raw.size()
	while i < n:
		var c := raw[i]
		if c == 13 or c == 10:
			_add_raw(raw.slice(start, i))
			if c == 13 and i + 1 < n and raw[i + 1] == 10:
				i += 1
			start = i + 1
		i += 1
	if start < n:
		_add_raw(raw.slice(start, n))
	return true


func _add_raw(b: PackedByteArray) -> void:
	var t := decode(b)
	_raw.append(b)
	_orig.append(t)
	lines.append(t)


## The whole file as it would be written.
func to_bytes() -> PackedByteArray:
	var nl := PackedByteArray([13, 10]) if crlf else PackedByteArray([10])
	var out := PackedByteArray()
	for i in lines.size():
		if _raw[i] != null and lines[i] == _orig[i]:
			out.append_array(_raw[i])
		else:
			out.append_array(encode(lines[i]))
		out.append_array(nl)
	return out


func save() -> bool:
	if path == "":
		return false
	var data := to_bytes()
	var bak := path + ".suite-bak"
	if FileAccess.file_exists(path) and not FileAccess.file_exists(bak):
		var src := FileAccess.open(path, FileAccess.READ)
		if src == null:
			return false
		var old := src.get_buffer(src.get_length())
		src.close()
		var b := FileAccess.open(bak, FileAccess.WRITE)
		if b == null:
			return false
		b.store_buffer(old)
		b.close()
	var fa := FileAccess.open(path, FileAccess.WRITE)
	if fa == null:
		return false
	fa.store_buffer(data)
	fa.close()
	# what is in the file now counts as unchanged
	var raw_new: Array = []
	for i in lines.size():
		raw_new.append(_raw[i] if (_raw[i] != null and lines[i] == _orig[i]) else encode(lines[i]))
	_raw = raw_new
	_orig = lines.duplicate()
	dirty = false
	exists = true
	return true


## 0.56: a file that does not exist yet starts with these lines (VPA64's own
## layout with the defaults); it counts as changed, so saving creates it.
func use_template(tl: PackedStringArray) -> void:
	for t in tl:
		_raw.append(null)
		_orig.append("")
		lines.append(t)
	crlf = true
	dirty = tl.size() > 0


func count() -> int:
	return lines.size()


func set_line(li: int, text: String) -> void:
	if lines[li] != text:
		lines[li] = text
		dirty = true


func insert_line(li: int, text: String) -> void:
	lines.insert(li, text)
	_raw.insert(li, null)
	_orig.insert(li, "")
	dirty = true


func add_line(text: String) -> int:
	insert_line(lines.size(), text)
	return lines.size() - 1


func remove_line(li: int) -> void:
	lines.remove_at(li)
	_raw.remove_at(li)
	_orig.remove_at(li)
	dirty = true


# ------------------------------------------------------------------ ini

## Section the line belongs to ("" = before the first section).
func ini_sect_of(li: int) -> String:
	for i in range(li, -1, -1):
		var t := lines[i].strip_edges()
		if t.begins_with("[") and t.find("]") > 0:
			return t.substr(1, t.find("]") - 1)
	return ""


## Key and value of a "Key = Value" line, or {} if it is none.
func ini_key_of(li: int) -> Dictionary:
	var t := lines[li].strip_edges()
	if t == "" or t[0] in [";", "#", "["]:
		return {}
	var p := t.find("=")
	if p <= 0:
		return {}
	return {"key": t.substr(0, p).strip_edges(), "val": t.substr(p + 1).strip_edges()}


## Replaces the value of a line; spacing up to the value stays.
func ini_set_line(li: int, v: String) -> void:
	var s := lines[li]
	var p := s.find("=") + 1
	while p < s.length() and (s[p] == " " or s[p] == "\t"):
		p += 1
	set_line(li, s.substr(0, p) + v)


## A new key at the end of its section (a new section at the end of the
## file).  Writes " = " when the section writes it like that.  Returns the line.
func ini_add(sect: String, key: String, v: String) -> int:
	var sec := -1
	var last := -1
	var sep := "="
	for i in lines.size():
		var t := lines[i].strip_edges()
		if t.begins_with("["):
			if sec >= 0:
				break
			if t.nocasecmp_to("[" + sect + "]") == 0:
				sec = i
				last = i
		elif sec >= 0 and not ini_key_of(i).is_empty():
			last = i
			if lines[i].find(" = ") >= 0:
				sep = " = "
	if sec < 0:
		if lines.size() > 0 and lines[lines.size() - 1].strip_edges() != "":
			add_line("")
		add_line("[" + sect + "]")
		return add_line(key + sep + v)
	insert_line(last + 1, key + sep + v)
	return last + 1


## Line of a key in a section, -1 = not there.
func ini_find(sect: String, key: String) -> int:
	for i in lines.size():
		var kv := ini_key_of(i)
		if not kv.is_empty() and kv.key.nocasecmp_to(key) == 0 and ini_sect_of(i).nocasecmp_to(sect) == 0:
			return i
	return -1


## Sets a value: in its own line if it is there, otherwise as a new line.
func ini_set(sect: String, key: String, v: String) -> int:
	var li := ini_find(sect, key)
	if li >= 0:
		ini_set_line(li, v)
		return li
	return ini_add(sect, key, v)


# ------------------------------------------------------------------ randmax

static func _is_stars(t: String) -> bool:
	return t.strip_edges().begins_with("***")


## Part (1, 2 or 3) a line belongs to; parts are separated by "***".
func rm_part(li: int) -> int:
	var n := 1
	for i in li:
		if _is_stars(lines[i]):
			n += 1
	return n


## Code and value of a part-3 line: {code, val, commented}, {} if it is none.
## A commented setting is "# code ...".
func rm_parse(li: int) -> Dictionary:
	var t := lines[li].strip_edges()
	if t == "":
		return {}
	var commented := false
	if t.begins_with("#"):
		commented = true
		t = t.substr(1).strip_edges()
		if t == "":
			return {}
	var p := t.find("#")
	if p >= 0:
		t = t.substr(0, p).strip_edges()
	var code := t
	var val := ""
	p = t.find(" ")
	if p >= 0:
		code = t.substr(0, p)
		val = t.substr(p + 1).strip_edges()
	if code.length() != 3:
		return {}
	return {"code": code, "val": val, "commented": commented}


## Replaces code and value of a line, keeps its remark in the same column
## (a commented line is taken back).
func rm_set_line(li: int, code: String, val: String) -> void:
	var s := lines[li]
	var i := 0
	while i < s.length() and (s[i] == " " or s[i] == "\t"):
		i += 1
	if i < s.length() and s[i] == "#":
		s = s.substr(0, i) + s.substr(i + 1)
		while i < s.length() and s[i] == " ":
			s = s.substr(0, i) + s.substr(i + 1)
	var p := s.find("#")
	var rem := ""
	var col := 0                       # 1-based like the Pascal original
	if p >= 0:
		rem = s.substr(p)
		col = p + 1
	var left := code
	if val != "":
		left += " " + val
	if rem != "":
		if left.length() + 1 < col:
			left += " ".repeat(col - 1 - left.length())
		else:
			left += "   "
		left += rem
	set_line(li, left)


func rm_comment(li: int) -> void:
	if not lines[li].strip_edges(true, false).begins_with("#"):
		set_line(li, "# " + lines[li])


## End of part n: index of its "***" line, or the number of lines.
func rm_part_end(n: int) -> int:
	var k := 1
	for i in lines.size():
		if _is_stars(lines[i]):
			if k == n:
				return i
			k += 1
	return lines.size()


## Adds missing "***" lines, so there are three parts.
func rm_ensure_parts() -> void:
	var n := 0
	for t in lines:
		if _is_stars(t):
			n += 1
	while n < 2:
		add_line("***")
		n += 1


## Lines of part 1 or 2 that are settings (not empty, not remarks).
func rm_part_lines(part: int) -> PackedInt32Array:
	var r := PackedInt32Array()
	var p := 1
	for i in lines.size():
		var t := lines[i].strip_edges()
		if _is_stars(t):
			p += 1
			continue
		if p == part and t != "" and not t.begins_with("#"):
			r.append(i)
	return r


## Every active line of a code becomes a remark (= back to the default).
func rm_comment_code(code: String) -> void:
	for i in lines.size():
		if rm_part(i) != 3:
			continue
		var d := rm_parse(i)
		if not d.is_empty() and not d.commented and d.code.nocasecmp_to(code) == 0:
			rm_comment(i)


## Sets a code of part 3: the last active line, else a commented line of
## the code taken back, else a new line at the end.  val "" = on without
## value, "no" = off.  Returns the line.
func rm_set_code(code: String, val: String) -> int:
	var act := -1
	var com := -1
	for i in lines.size():
		if rm_part(i) != 3:
			continue
		var d := rm_parse(i)
		if d.is_empty() or d.code.nocasecmp_to(code) != 0:
			continue
		if d.commented:
			com = i
		else:
			act = i
	var li := act if act >= 0 else com
	if li >= 0:
		rm_set_line(li, code, val)
		return li
	rm_ensure_parts()
	return add_line(code + (" " + val if val != "" else ""))
