# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
class_name MarkdownBBCode
extends RefCounted
## Converts the Markdown of the suite's guides (LIESMICH.md / README.md) into
## BBCode for a RichTextLabel.
##
##   var r := MarkdownBBCode.convert(md_text, 17)
##   label.text = r.bbcode
##   r.headings -> [{level, text, line_index, ordinal}, ...]
##
## Supported: # .. ###### headings, paragraphs (joined lines), **bold**,
## *italic*, `code`, [text](link), - * + and 1. lists (nested by indent),
## > quotes, ``` code blocks, --- rules, | tables | with a separator row.
## Every [ and ] of the text is written as [lb] / [rb].
## An optional search term is highlighted everywhere in the text.

const COL_TEXT := "#e6ecf5"
const COL_HEAD1 := "#ffd27a"
const COL_HEAD2 := "#ffd27a"
const COL_HEAD3 := "#f3c66b"
const COL_HEAD4 := "#e9bb62"
const COL_ACCENT := "#4a7af0"
const COL_LINK := "#7fa6ff"
const COL_CODE := "#9fe0b4"
const COL_QUOTE := "#aab8cc"
const COL_RULE := "#2c3a58"
const COL_BULLET := "#6f95f5"
const COL_TABLE_HEAD_BG := "#1c2944"
const COL_TABLE_BG_A := "#121a2b"
const COL_TABLE_BG_B := "#0f1624"
const COL_TABLE_BORDER := "#2a3a5c"
const COL_HL_BG := "#8a6a10"
const COL_HL_FG := "#ffffff"

## Search term to highlight (lower case); set for the duration of convert().
static var _hl: String = ""
## Width of the text area in px (0 = unknown); used to size the rules.
static var _width_px: int = 0
static var _re_link: RegEx
static var _re_bold: RegEx
static var _re_italic: RegEx
static var _re_item: RegEx
static var _re_heading: RegEx
static var _re_table_sep: RegEx


static func _init_regex() -> void:
	if _re_link != null:
		return
	_re_link = RegEx.create_from_string("\\[([^\\]]+)\\]\\(([^)\\s]+)(?:\\s+\"[^\"]*\")?\\)")
	_re_bold = RegEx.create_from_string("\\*\\*(.+?)\\*\\*")
	_re_italic = RegEx.create_from_string("(?<![\\w*])\\*(?![\\s*])(.+?)(?<![\\s*])\\*(?![\\w*])")
	_re_item = RegEx.create_from_string("^( *)([-*+]|\\d{1,3}[.)])\\s+(.*)$")
	_re_heading = RegEx.create_from_string("^(#{1,6})\\s+(.*?)\\s*#*\\s*$")
	_re_table_sep = RegEx.create_from_string("^\\s*\\|?\\s*:?-{2,}:?\\s*(\\|\\s*:?-{2,}:?\\s*)*\\|?\\s*$")


## Converts Markdown to BBCode.  base_font_size is the body text size in px.
## highlight: optional search term, highlighted (case-insensitive) in the text.
## content_width_px: width of the text area, so that rules span it (0 = guess).
static func convert(md: String, base_font_size: int, highlight: String = "", content_width_px: int = 0) -> Dictionary:
	_init_regex()
	_hl = highlight.strip_edges().to_lower()
	_width_px = content_width_px
	var base: int = maxi(base_font_size, 6)
	var lines: PackedStringArray = md.replace("\r\n", "\n").replace("\r", "\n").replace("\t", "    ").split("\n")
	var out: PackedStringArray = []
	var headings: Array = []
	var i: int = 0
	var n: int = lines.size()
	var para: PackedStringArray = []

	while i < n:
		var line: String = lines[i]
		var stripped: String = line.strip_edges()

		# --- end of a paragraph?
		var starts_block: bool = stripped == "" or stripped.begins_with("#") or stripped.begins_with("```") \
			or stripped.begins_with(">") or _is_rule(stripped) or _re_item.search(line) != null \
			or (stripped.begins_with("|") and i + 1 < n and _re_table_sep.search(lines[i + 1]) != null)
		if starts_block and para.size() > 0:
			out.append(_paragraph(para))
			para.clear()

		if stripped == "":
			i += 1
			continue

		# --- fenced code block
		if stripped.begins_with("```"):
			var code: PackedStringArray = []
			i += 1
			while i < n and not lines[i].strip_edges().begins_with("```"):
				code.append(lines[i])
				i += 1
			i += 1  # closing fence
			var body: String = _esc_plain("\n".join(code))
			out.append("[indent][bgcolor=%s][code][color=%s]%s[/color][/code][/bgcolor][/indent]\n" % [COL_TABLE_BG_A, COL_CODE, body])
			continue

		# --- heading
		var hm: RegExMatch = _re_heading.search(stripped)
		if hm != null:
			var level: int = hm.get_string(1).length()
			var raw: String = hm.get_string(2)
			var plain: String = _plain(raw)
			headings.append({"level": level, "text": plain, "line_index": i, "ordinal": headings.size()})
			var h: String = _heading(level, raw, base)
			# no extra gap right after a --- line
			if h.begins_with("\n") and out.size() > 0 and out[out.size() - 1].begins_with("[font_size=10][code]"):
				h = h.substr(1)
			out.append(h)
			i += 1
			continue

		# --- rule
		if _is_rule(stripped):
			out.append(_rule(base))
			i += 1
			continue

		# --- quote
		if stripped.begins_with(">"):
			var q: PackedStringArray = []
			while i < n and lines[i].strip_edges().begins_with(">"):
				var t: String = lines[i].strip_edges().substr(1)
				q.append(t.strip_edges())
				i += 1
			out.append("[indent][color=%s]▍ [i]%s[/i][/color][/indent]\n" % [COL_QUOTE, _inline(" ".join(q).strip_edges())])
			continue

		# --- table
		if stripped.begins_with("|") and i + 1 < n and _re_table_sep.search(lines[i + 1]) != null:
			var rows: Array = []
			rows.append(_split_row(stripped))
			i += 2
			while i < n and lines[i].strip_edges().begins_with("|"):
				rows.append(_split_row(lines[i].strip_edges()))
				i += 1
			out.append(_table(rows, base))
			continue

		# --- list
		if _re_item.search(line) != null:
			var res: Dictionary = _list(lines, i)
			out.append(res.bbcode)
			i = res.next
			continue

		# --- paragraph text
		para.append(stripped)
		i += 1

	if para.size() > 0:
		out.append(_paragraph(para))

	_hl = ""
	return {"bbcode": "\n".join(out), "headings": headings}


# ------------------------------------------------------------------ blocks

static func _is_rule(s: String) -> bool:
	if s.length() < 3:
		return false
	var c: String = s[0]
	if c != "-" and c != "*" and c != "_":
		return false
	return s.replace(" ", "") == c.repeat(s.replace(" ", "").length())


static func _paragraph(para: PackedStringArray) -> String:
	# A line ending in two spaces or a backslash would be a hard break; the
	# guides do not use it, so all lines are simply joined.
	return _inline(" ".join(para)) + "\n"


static func _heading(level: int, raw: String, base: int) -> String:
	var body: String = _inline(raw)
	match level:
		1:
			return "[font_size=%d][b][color=%s]%s[/color][/b][/font_size]\n%s" % [roundi(base * 1.85), COL_HEAD1, body, _rule(base)]
		2:
			return "\n[font_size=%d][b][color=%s]%s[/color][/b][/font_size]\n%s" % [roundi(base * 1.45), COL_HEAD2, body, _thin_rule(base)]
		3:
			# no blank line below: the heading sits close to its text
			return "\n[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [roundi(base * 1.22), COL_HEAD3, body]
		_:
			return "[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [roundi(base * 1.06), COL_HEAD4, body]


static func _rule(_base: int) -> String:
	return _line("━", COL_ACCENT)


static func _thin_rule(_base: int) -> String:
	return _line("─", COL_RULE)


## A horizontal line of box-drawing characters in the mono font (10 px,
## about 6.1 px per character), as long as the text area is wide.
static func _line(ch: String, col: String) -> String:
	var count: int = 70
	if _width_px > 0:
		count = clampi(int(_width_px * 0.97 / 6.15), 8, 600)
	return "[font_size=10][code][color=%s]%s[/color][/code][/font_size]\n" % [col, ch.repeat(count)]


static func _split_row(s: String) -> PackedStringArray:
	var t: String = s.strip_edges()
	if t.begins_with("|"):
		t = t.substr(1)
	if t.ends_with("|") and not t.ends_with("\\|"):
		t = t.left(t.length() - 1)
	# split on | that is not escaped and not inside `code`
	var cells: PackedStringArray = []
	var cur: String = ""
	var in_code: bool = false
	var k: int = 0
	while k < t.length():
		var ch: String = t[k]
		if ch == "\\" and k + 1 < t.length() and t[k + 1] == "|":
			cur += "|"
			k += 2
			continue
		if ch == "`":
			in_code = not in_code
		if ch == "|" and not in_code:
			cells.append(cur.strip_edges())
			cur = ""
		else:
			cur += ch
		k += 1
	cells.append(cur.strip_edges())
	return cells


static func _table(rows: Array, base: int) -> String:
	var cols: int = 0
	for r: PackedStringArray in rows:
		cols = maxi(cols, r.size())
	var pad_x: int = maxi(6, roundi(base * 0.7))
	var pad_y: int = maxi(3, roundi(base * 0.3))
	var pad: String = "%d,%d,%d,%d" % [pad_x, pad_y, pad_x, pad_y]
	var s: String = "[table=%d]" % cols
	for ri: int in rows.size():
		var r: PackedStringArray = rows[ri]
		var bg: String = COL_TABLE_HEAD_BG if ri == 0 else (COL_TABLE_BG_A if ri % 2 == 1 else COL_TABLE_BG_B)
		for ci: int in cols:
			var txt: String = r[ci] if ci < r.size() else ""
			var body: String = _inline(txt)
			if ri == 0:
				body = "[b][color=%s]%s[/color][/b]" % [COL_HEAD2, body]
			# the last column takes the spare width
			var expand: String = " expand=1" if ci == cols - 1 else ""
			s += "[cell bg=%s border=%s padding=%s%s]%s[/cell]" % [bg, COL_TABLE_BORDER, pad, expand, body]
	s += "[/table]\n"
	return s


## Collects a (nested) list starting at line `start`.
## Returns {bbcode, next}.
static func _list(lines: PackedStringArray, start: int) -> Dictionary:
	var items: Array = []  # {indent, ordered, marker, text}
	var i: int = start
	var n: int = lines.size()
	while i < n:
		var line: String = lines[i]
		var m: RegExMatch = _re_item.search(line)
		if m != null:
			var marker: String = m.get_string(2)
			items.append({
				"indent": m.get_string(1).length(),
				"ordered": marker[0].is_valid_int(),
				"marker": marker,
				"text": m.get_string(3).strip_edges(),
			})
			i += 1
			continue
		var st: String = line.strip_edges()
		if st == "":
			# a blank line ends the list unless the next line continues it
			if i + 1 < n and (_re_item.search(lines[i + 1]) != null or lines[i + 1].begins_with("  ")) \
					and lines[i + 1].strip_edges() != "":
				i += 1
				continue
			break
		# a continuation line of the last item (indented, or lazy text)
		if line.begins_with(" ") or not (st.begins_with("#") or st.begins_with(">") or st.begins_with("|") \
				or st.begins_with("```") or _is_rule(st)):
			if items.size() > 0:
				items[items.size() - 1].text += " " + st
				i += 1
				continue
		break

	# indent -> level
	var levels: Array[int] = []
	var s: String = ""
	for it: Dictionary in items:
		var ind: int = it.indent
		while levels.size() > 0 and ind < levels[levels.size() - 1]:
			levels.pop_back()
		if levels.is_empty() or ind > levels[levels.size() - 1]:
			levels.append(ind)
		var depth: int = levels.size()  # 1 = top
		var mark: String
		if it.ordered:
			var num: String = it.marker.substr(0, it.marker.length() - 1)
			mark = "[b][color=%s]%s.[/color][/b]" % [COL_BULLET, num]
		else:
			var bullets: Array[String] = ["•", "◦", "▪"]
			mark = "[color=%s]%s[/color]" % [COL_BULLET, bullets[(depth - 1) % 3]]
		s += "[indent]".repeat(depth) + mark + " " + _inline(it.text) + "[/indent]".repeat(depth) + "\n"
	return {"bbcode": s, "next": i}


# ------------------------------------------------------------------ inline

## Inline Markdown -> BBCode: `code`, [text](link), **bold**, *italic*.
static func _inline(text: String) -> String:
	var out: String = ""
	var k: int = 0
	while k < text.length():
		var tick: int = text.find("`", k)
		if tick < 0:
			out += _links(text.substr(k))
			break
		var close: int = text.find("`", tick + 1)
		if close < 0:
			out += _links(text.substr(k))
			break
		out += _links(text.substr(k, tick - k))
		var code: String = text.substr(tick + 1, close - tick - 1)
		out += "[code][color=%s]%s[/color][/code]" % [COL_CODE, _leaf(code)]
		k = close + 1
	return out


static func _links(text: String) -> String:
	var out: String = ""
	var pos: int = 0
	for m: RegExMatch in _re_link.search_all(text):
		out += _emph(text.substr(pos, m.get_start() - pos))
		var label: String = _emph(m.get_string(1))
		var url: String = m.get_string(2)
		if url.begins_with("https://") or url.begins_with("http://"):
			out += "[url=%s][color=%s][u]%s[/u][/color][/url]" % [_esc_url(url), COL_LINK, label]
		else:
			out += "[color=%s]%s[/color]" % [COL_LINK, label]
		pos = m.get_end()
	out += _emph(text.substr(pos))
	return out


static func _emph(text: String) -> String:
	if text == "":
		return ""
	var b: RegExMatch = _re_bold.search(text)
	var it: RegExMatch = _re_italic.search(text)
	var m: RegExMatch = null
	var is_bold: bool = false
	if b != null and (it == null or b.get_start() <= it.get_start()):
		m = b
		is_bold = true
	elif it != null:
		m = it
	if m == null:
		return _leaf(text)
	var before: String = _leaf(text.substr(0, m.get_start()))
	var inner: String = _emph(m.get_string(1))
	var after: String = _emph(text.substr(m.get_end()))
	if is_bold:
		return before + "[b]" + inner + "[/b]" + after
	return before + "[i]" + inner + "[/i]" + after


## Plain text -> BBCode-safe text, with the search term highlighted.
static func _leaf(text: String) -> String:
	if _hl == "" or text == "":
		return _esc_plain(text)
	var low: String = text.to_lower()
	var out: String = ""
	var pos: int = 0
	while true:
		var f: int = low.find(_hl, pos)
		if f < 0:
			break
		out += _esc_plain(text.substr(pos, f - pos))
		out += "[bgcolor=%s][color=%s]%s[/color][/bgcolor]" % [COL_HL_BG, COL_HL_FG, _esc_plain(text.substr(f, _hl.length()))]
		pos = f + _hl.length()
	out += _esc_plain(text.substr(pos))
	return out


static func _esc_plain(text: String) -> String:
	# one pass, so that the inserted [lb]/[rb] are not escaped again
	if text.find("[") < 0 and text.find("]") < 0:
		return text
	var out: String = ""
	for ch: String in text:
		if ch == "[":
			out += "[lb]"
		elif ch == "]":
			out += "[rb]"
		else:
			out += ch
	return out


static func _esc_url(url: String) -> String:
	return url.replace("[", "%5B").replace("]", "%5D")


## Heading text without Markdown marks (for the table of contents).
static func _plain(raw: String) -> String:
	var t: String = raw
	if _re_link != null:
		t = _re_link.sub(t, "$1", true)
	return t.replace("**", "").replace("`", "").replace("*", "").strip_edges()
