# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
class_name GuideView
extends PanelContainer
## Full-screen reader for the guides (LIESMICH.md / README.md).
##
##   var g := GuideView.new()
##   add_child(g)
##   g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
##   g.open("res://../LIESMICH.md", "res://../README.md")
##   g.closed.connect(func(): g.queue_free())
##
## Keys: Esc closes, Ctrl+Plus/Minus and Ctrl+wheel change the text size
## (Ctrl+0 back to normal), Ctrl+F search (Enter = next hit, Shift+Enter =
## previous), PageUp/PageDown, Home/End, arrows scroll.

signal closed
signal font_size_changed(size: int)

const MIN_FONT := 10
const MAX_FONT := 44
const DEFAULT_FONT := 17

const COL_BG := Color("#0d1320")
const COL_BAR := Color("#141c2e")
const COL_TEXT := Color("#e6ecf5")
const COL_DIM := Color("#93a1b8")
const COL_ACCENT := Color("#4a7af0")
const COL_TITLE := Color("#ffd27a")

## Body text size in px.  Setting it renders the guide again.
var font_size: int = DEFAULT_FONT:
	set(v):
		v = clampi(v, MIN_FONT, MAX_FONT)
		if v == font_size:
			return
		font_size = v
		if is_node_ready():
			_apply_font_size()
			_render(true)
		font_size_changed.emit(font_size)

var _path: String = ""
var _other_path: String = ""
var _md: String = ""
var _headings: Array = []
var _heading_pos: Array[int] = []  # character index of each heading in the parsed text
var _missing: bool = false
var _rendered_width: int = 0
var _resize_timer: Timer

var _search_term: String = ""
var _hits: Array[int] = []
var _hit_index: int = -1

var _title: Label
var _toc_btn: MenuButton
var _search: LineEdit
var _search_info: Label
var _smaller_btn: Button
var _bigger_btn: Button
var _lang_btn: Button
var _close_btn: Button
var _text: RichTextLabel
var _hint: Label

var _font_regular: SystemFont
var _font_bold: SystemFont
var _font_italic: SystemFont
var _font_bold_italic: SystemFont
var _font_mono: SystemFont


func _init() -> void:
	_build_fonts()
	_build_ui()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_font_size()
	_update_texts()
	var lang: Node = _lang_node()
	if lang != null and lang.has_signal("changed") and not lang.is_connected("changed", _update_texts):
		lang.connect("changed", _update_texts)


# ------------------------------------------------------------------ public

## Shows the guide at md_path (UTF-8).  other_md_path is the same guide in
## the other language; the language button switches between the two.
func open(md_path: String, other_md_path: String = "") -> void:
	_path = md_path
	_other_path = other_md_path
	_load()
	_update_texts()
	_render(false)
	_text.scroll_to_line(0)
	if is_inside_tree():
		_text.grab_focus.call_deferred()


# ------------------------------------------------------------------ build

func _build_fonts() -> void:
	var sans: PackedStringArray = ["Segoe UI", "Noto Sans", "DejaVu Sans", "Liberation Sans", "Arial", "sans-serif"]
	_font_regular = SystemFont.new()
	_font_regular.font_names = sans
	_font_bold = SystemFont.new()
	_font_bold.font_names = sans
	_font_bold.font_weight = 700
	_font_italic = SystemFont.new()
	_font_italic.font_names = sans
	_font_italic.font_italic = true
	_font_bold_italic = SystemFont.new()
	_font_bold_italic.font_names = sans
	_font_bold_italic.font_weight = 700
	_font_bold_italic.font_italic = true
	_font_mono = SystemFont.new()
	_font_mono.font_names = ["Cascadia Mono", "Consolas", "DejaVu Sans Mono", "Liberation Mono", "Courier New", "monospace"]


func _flat_box(c: Color, pad_x: float = 0.0, pad_y: float = 0.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _style_button(b: Button) -> void:
	var normal := _flat_box(Color("#1b2640"), 12, 5)
	normal.set_corner_radius_all(5)
	normal.border_color = Color("#2c3c60")
	normal.set_border_width_all(1)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#24345a")
	hover.border_color = COL_ACCENT
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = COL_ACCENT
	var focus := normal.duplicate() as StyleBoxFlat
	focus.draw_center = false
	focus.border_color = COL_ACCENT
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_font_override("font", _font_regular)
	b.focus_mode = Control.FOCUS_NONE  # keys stay with the text


func _build_ui() -> void:
	add_theme_stylebox_override("panel", _flat_box(COL_BG))
	mouse_filter = Control.MOUSE_FILTER_STOP

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	add_child(vb)

	# --- top bar
	var bar := PanelContainer.new()
	var bar_sb := _flat_box(COL_BAR, 14, 8)
	bar_sb.border_color = Color("#22304d")
	bar_sb.border_width_bottom = 1
	bar.add_theme_stylebox_override("panel", bar_sb)
	vb.add_child(bar)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	bar.add_child(hb)

	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.add_theme_color_override("font_color", COL_TITLE)
	_title.add_theme_font_override("font", _font_bold)
	_title.clip_text = true
	hb.add_child(_title)

	_toc_btn = MenuButton.new()
	_toc_btn.flat = false
	_style_button(_toc_btn)
	_toc_btn.get_popup().id_pressed.connect(_on_toc_id)
	var pop := _toc_btn.get_popup()
	pop.add_theme_stylebox_override("panel", _flat_box(Color("#141c2e"), 6, 6))
	pop.add_theme_color_override("font_color", COL_TEXT)
	pop.add_theme_color_override("font_hover_color", Color.WHITE)
	pop.add_theme_color_override("font_separator_color", COL_DIM)
	var hov := _flat_box(COL_ACCENT)
	hov.set_corner_radius_all(3)
	pop.add_theme_stylebox_override("hover", hov)
	pop.add_theme_font_override("font", _font_regular)
	pop.max_size = Vector2i(900, 700)
	hb.add_child(_toc_btn)

	_search = LineEdit.new()
	_search.custom_minimum_size = Vector2(220, 0)
	_search.clear_button_enabled = true
	_search.add_theme_font_override("font", _font_regular)
	_search.add_theme_color_override("font_color", COL_TEXT)
	_search.add_theme_color_override("font_placeholder_color", COL_DIM)
	_search.add_theme_color_override("caret_color", COL_TITLE)
	var se := _flat_box(Color("#0a0f1a"), 10, 4)
	se.border_color = Color("#2c3c60")
	se.set_border_width_all(1)
	se.set_corner_radius_all(5)
	var sef := se.duplicate() as StyleBoxFlat
	sef.border_color = COL_ACCENT
	sef.set_border_width_all(2)
	_search.add_theme_stylebox_override("normal", se)
	_search.add_theme_stylebox_override("focus", sef)
	_search.text_submitted.connect(_on_search_submitted)
	_search.text_changed.connect(_on_search_changed)
	hb.add_child(_search)

	_search_info = Label.new()
	_search_info.add_theme_color_override("font_color", COL_DIM)
	_search_info.add_theme_font_override("font", _font_regular)
	_search_info.custom_minimum_size = Vector2(70, 0)
	hb.add_child(_search_info)

	_smaller_btn = Button.new()
	_smaller_btn.text = "A−"
	_style_button(_smaller_btn)
	_smaller_btn.pressed.connect(func() -> void: font_size -= 1)
	hb.add_child(_smaller_btn)

	_bigger_btn = Button.new()
	_bigger_btn.text = "A+"
	_style_button(_bigger_btn)
	_bigger_btn.pressed.connect(func() -> void: font_size += 1)
	hb.add_child(_bigger_btn)

	_lang_btn = Button.new()
	_style_button(_lang_btn)
	_lang_btn.pressed.connect(_on_lang_pressed)
	hb.add_child(_lang_btn)

	_close_btn = Button.new()
	_style_button(_close_btn)
	_close_btn.pressed.connect(_close)
	hb.add_child(_close_btn)

	# --- text
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 4)
	vb.add_child(margin)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = true
	_text.scroll_following = false
	_text.selection_enabled = true
	_text.context_menu_enabled = true
	_text.focus_mode = Control.FOCUS_ALL
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.add_theme_color_override("default_color", COL_TEXT)
	_text.add_theme_color_override("selection_color", Color(0.29, 0.48, 0.94, 0.45))
	_text.add_theme_color_override("table_odd_row_bg", Color(0, 0, 0, 0))
	_text.add_theme_color_override("table_even_row_bg", Color(0, 0, 0, 0))
	_text.add_theme_color_override("table_border", Color("#2a3a5c"))
	_text.add_theme_font_override("normal_font", _font_regular)
	_text.add_theme_font_override("bold_font", _font_bold)
	_text.add_theme_font_override("italics_font", _font_italic)
	_text.add_theme_font_override("bold_italics_font", _font_bold_italic)
	_text.add_theme_font_override("mono_font", _font_mono)
	_text.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_text.add_theme_stylebox_override("normal", _flat_box(COL_BG, 0, 0))
	_text.meta_clicked.connect(_on_meta_clicked)
	_text.resized.connect(_on_text_resized)
	_resize_timer = Timer.new()
	_resize_timer.one_shot = true
	_resize_timer.wait_time = 0.25
	_resize_timer.timeout.connect(_on_resize_settled)
	add_child(_resize_timer)
	# a calmer scroll bar
	var vsb := _text.get_v_scroll_bar()
	var grab := _flat_box(Color("#34466e"))
	grab.set_corner_radius_all(4)
	var grab_h := grab.duplicate() as StyleBoxFlat
	grab_h.bg_color = COL_ACCENT
	var track := _flat_box(Color("#111827"))
	track.content_margin_left = 6
	track.content_margin_right = 6
	vsb.add_theme_stylebox_override("scroll", track)
	vsb.add_theme_stylebox_override("grabber", grab)
	vsb.add_theme_stylebox_override("grabber_highlight", grab_h)
	vsb.add_theme_stylebox_override("grabber_pressed", grab_h)
	margin.add_child(_text)

	# --- key hint
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", COL_DIM)
	_hint.add_theme_font_override("font", _font_regular)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var hint_bar := PanelContainer.new()
	var hsb := _flat_box(COL_BAR, 10, 5)
	hsb.border_color = Color("#22304d")
	hsb.border_width_top = 1
	hint_bar.add_theme_stylebox_override("panel", hsb)
	hint_bar.add_child(_hint)
	vb.add_child(hint_bar)


func _apply_font_size() -> void:
	var ui: int = clampi(font_size - 1, 13, 26)
	for c: Control in [_title, _toc_btn, _search, _search_info, _smaller_btn, _bigger_btn, _lang_btn, _close_btn]:
		c.add_theme_font_size_override("font_size", ui)
	_title.add_theme_font_size_override("font_size", ui + 2)
	_hint.add_theme_font_size_override("font_size", clampi(font_size - 3, 12, 22))
	_toc_btn.get_popup().add_theme_font_size_override("font_size", clampi(font_size, 14, 28))
	_toc_btn.get_popup().add_theme_constant_override("v_separation", maxi(6, font_size / 2))
	for n: StringName in [&"normal_font_size", &"bold_font_size", &"italics_font_size", &"bold_italics_font_size"]:
		_text.add_theme_font_size_override(n, font_size)
	_text.add_theme_font_size_override(&"mono_font_size", maxi(MIN_FONT, font_size - 1))
	# generous line spacing for tired eyes
	_text.add_theme_constant_override("line_separation", maxi(4, roundi(font_size * 0.45)))
	_text.add_theme_constant_override("table_h_separation", 0)
	_text.add_theme_constant_override("table_v_separation", 0)


# ------------------------------------------------------------------ texts

## The autoload L (scripts/lang.gd), looked up at run time so that this
## script also compiles where the autoloads are not there yet (tests).
func _lang_node() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("L") if tree != null else null


func _t(de: String, en: String) -> String:
	var lang: Node = _lang_node()
	return lang.call("t", de, en) if lang != null else de


func _is_en() -> bool:
	var lang: Node = _lang_node()
	return lang != null and bool(lang.call("is_en"))

func _update_texts() -> void:
	if _title == null:
		return
	_toc_btn.text = _t("Inhalt", "Contents")
	_toc_btn.tooltip_text = _t("Inhaltsverzeichnis – zu einem Abschnitt springen", "Table of contents – jump to a section")
	_search.placeholder_text = _t("Suchen …  (Strg+F)", "Search …  (Ctrl+F)")
	_smaller_btn.tooltip_text = _t("Schrift kleiner (Strg+Minus)", "Smaller text (Ctrl+Minus)")
	_bigger_btn.tooltip_text = _t("Schrift größer (Strg+Plus)", "Larger text (Ctrl+Plus)")
	_close_btn.text = _t("Schließen", "Close")
	_close_btn.tooltip_text = _t("Anleitung schließen (Esc)", "Close the guide (Esc)")
	_lang_btn.visible = _other_path != ""
	_lang_btn.text = "English" if _guide_is_german() else "Deutsch"
	_lang_btn.tooltip_text = _t("Die Anleitung in der anderen Sprache zeigen", "Show the guide in the other language")
	_hint.text = _t(
		"Esc schließen  ·  Bild↑/Bild↓ Pos1/Ende blättern  ·  Strg+F suchen, Enter nächster Treffer  ·  Strg+Plus/Minus oder Strg+Mausrad Schriftgröße",
		"Esc close  ·  PgUp/PgDn Home/End scroll  ·  Ctrl+F search, Enter next hit  ·  Ctrl+Plus/Minus or Ctrl+wheel text size")
	var fname: String = _path.get_file()
	if _missing:
		_title.text = _t("Anleitung", "Guide")
	elif _headings.size() > 0:
		_title.text = String(_headings[0].text)
	else:
		_title.text = fname
	_update_search_info()


func _guide_is_german() -> bool:
	var f: String = _path.get_file().to_upper()
	if f.begins_with("LIESMICH") or f.begins_with("TIPPS") or f.ends_with("_DE.MD") or f.ends_with(".DE.MD"):
		return true
	if f.begins_with("README") or f.begins_with("TIPS") or f.ends_with("_EN.MD") or f.ends_with(".EN.MD"):
		return false
	return not _is_en()


# ------------------------------------------------------------------ loading / rendering

func _load() -> void:
	_missing = false
	_md = ""
	if _path != "" and FileAccess.file_exists(_path):
		var f := FileAccess.open(_path, FileAccess.READ)
		if f != null:
			var buf: PackedByteArray = f.get_buffer(f.get_length())
			f.close()
			# strip a UTF-8 BOM
			if buf.size() >= 3 and buf[0] == 0xEF and buf[1] == 0xBB and buf[2] == 0xBF:
				buf = buf.slice(3)
			_md = buf.get_string_from_utf8()
	if _md == "":
		_missing = true
		var shown: String = _path if _path != "" else "?"
		_md = _t(
			"# Anleitung nicht gefunden\n\nDie Datei `%s` ist nicht da oder leer.\n\nSie gehört in den Ordner der Suite, neben `vpa64suite.exe`. Am einfachsten packst du das ZIP der Suite noch einmal aus – deine Spiele und Einstellungen bleiben dabei erhalten.\n\nMit **Esc** geht es zurück." % shown,
			"# Guide not found\n\nThe file `%s` is missing or empty.\n\nIt belongs in the suite's folder, next to `vpa64suite.exe`. The easiest fix is to unpack the suite's ZIP again – your games and settings are kept.\n\nPress **Esc** to go back." % shown)
	_search_term = ""
	_hits.clear()
	_hit_index = -1


## Renders the Markdown.  keep_scroll keeps the reading position (as a
## fraction of the text) when the size changes.
func _render(keep_scroll: bool) -> void:
	if _text == null:
		return
	var vsb := _text.get_v_scroll_bar()
	var frac: float = 0.0
	if keep_scroll and vsb.max_value > vsb.page:
		frac = vsb.value / maxf(1.0, vsb.max_value - vsb.page)
	var w: int = int(_text.size.x)
	if w < 50 and is_inside_tree():
		w = int(get_viewport_rect().size.x) - 38  # not laid out yet: margins
	_rendered_width = w
	w -= 24  # minus the scroll bar
	var r: Dictionary = MarkdownBBCode.convert(_md, font_size, _search_term, maxi(w, 0))
	_headings = r.headings
	_text.text = r.bbcode
	_index_text()
	_fill_toc()
	_update_texts()
	if keep_scroll:
		_restore_scroll.call_deferred(frac)


## The rules are as wide as the text: render again after a resize.
func _on_text_resized() -> void:
	if _md != "" and absi(int(_text.size.x) - _rendered_width) > 8 and _resize_timer.is_inside_tree():
		_resize_timer.start()


func _on_resize_settled() -> void:
	if absi(int(_text.size.x) - _rendered_width) > 8:
		_render(true)


func _restore_scroll(frac: float) -> void:
	var vsb := _text.get_v_scroll_bar()
	vsb.value = frac * maxf(0.0, vsb.max_value - vsb.page)


## Finds headings and search hits in the plain (parsed) text.
func _index_text() -> void:
	var plain: String = _text.get_parsed_text()
	_heading_pos.clear()
	var from: int = 0
	for h: Dictionary in _headings:
		var p: int = plain.find(String(h.text), from)
		if p < 0:
			p = plain.find(String(h.text))
		_heading_pos.append(p)
		if p >= 0:
			from = p + String(h.text).length()
	_hits.clear()
	if _search_term != "":
		var low: String = plain.to_lower()
		var pos: int = low.find(_search_term)
		while pos >= 0:
			_hits.append(pos)
			pos = low.find(_search_term, pos + _search_term.length())


func _fill_toc() -> void:
	var pop := _toc_btn.get_popup()
	pop.clear()
	for idx: int in _headings.size():
		var h: Dictionary = _headings[idx]
		var lvl: int = int(h.level)
		if lvl > 3:
			continue
		var label: String = "      ".repeat(maxi(0, lvl - 1)) + ("" if lvl <= 1 else ("• " if lvl == 2 else "◦ ")) + String(h.text)
		pop.add_item(label, idx)
	_toc_btn.disabled = pop.item_count == 0


func _scroll_to_char(pos: int) -> void:
	if pos < 0:
		return
	var line: int = _text.get_character_line(pos)
	if line >= 0:
		_text.scroll_to_line(maxi(0, line))


func _on_toc_id(id: int) -> void:
	if id >= 0 and id < _heading_pos.size():
		_scroll_to_char(_heading_pos[id])
	_text.grab_focus()


# ------------------------------------------------------------------ search

func _on_search_changed(_t: String) -> void:
	# The term is applied on Enter, so typing stays fast.
	if _search.text.strip_edges() == "" and _search_term != "":
		_search_term = ""
		_render(true)


func _on_search_submitted(t: String) -> void:
	_find(t, not Input.is_key_pressed(KEY_SHIFT))


func _find(t: String, forward: bool) -> void:
	var term: String = t.strip_edges().to_lower()
	if term == "":
		if _search_term != "":
			_search_term = ""
			_render(true)
		return
	if term != _search_term:
		_search_term = term
		_hit_index = -1
		_render(false)
	if _hits.is_empty():
		_update_search_info()
		return
	if forward:
		_hit_index = (_hit_index + 1) % _hits.size()
	else:
		_hit_index = (_hit_index - 1 + _hits.size()) % _hits.size()
	_scroll_to_hit.call_deferred()
	_update_search_info()


func _scroll_to_hit() -> void:
	if _hit_index < 0 or _hit_index >= _hits.size():
		return
	var line: int = _text.get_character_line(_hits[_hit_index])
	# a few lines of context above the hit
	_text.scroll_to_line(maxi(0, line - 3))


func _update_search_info() -> void:
	if _search_info == null:
		return
	if _search_term == "":
		_search_info.text = ""
	elif _hits.is_empty():
		_search_info.text = _t("nichts", "none")
	else:
		_search_info.text = "%d / %d" % [maxi(1, _hit_index + 1), _hits.size()]


# ------------------------------------------------------------------ actions

func _on_lang_pressed() -> void:
	if _other_path == "":
		return
	var a: String = _path
	_path = _other_path
	_other_path = a
	var term: String = _search.text
	_load()
	_render(false)
	_text.scroll_to_line(0)
	if term.strip_edges() != "":
		_find(term, true)
	_update_texts()


func _close() -> void:
	closed.emit()


func _on_meta_clicked(meta: Variant) -> void:
	var s: String = str(meta)
	if s.begins_with("https://") or s.begins_with("http://"):
		OS.shell_open(s)


# ------------------------------------------------------------------ input

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and mb.ctrl_pressed \
			and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		if get_global_rect().has_point(mb.position):
			font_size += 1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			get_viewport().set_input_as_handled()
		return
	var k := ev as InputEventKey
	if k == null or not k.pressed:
		return
	var code: Key = k.keycode
	if k.ctrl_pressed and not k.alt_pressed:
		match code:
			KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
				font_size += 1
				get_viewport().set_input_as_handled()
			KEY_MINUS, KEY_KP_SUBTRACT:
				font_size -= 1
				get_viewport().set_input_as_handled()
			KEY_0, KEY_KP_0:
				font_size = DEFAULT_FONT
				get_viewport().set_input_as_handled()
			KEY_F:
				_search.grab_focus()
				_search.select_all()
				get_viewport().set_input_as_handled()
		return
	if code == KEY_ESCAPE:
		if _toc_btn.get_popup().visible:
			return  # the menu closes itself
		get_viewport().set_input_as_handled()
		_close()
		return
	if code == KEY_F3:
		_find(_search.text, not k.shift_pressed)
		get_viewport().set_input_as_handled()


func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var k := ev as InputEventKey
	if k == null or not k.pressed:
		return
	var vsb := _text.get_v_scroll_bar()
	var line_px: float = font_size * 1.6
	match k.keycode:
		KEY_PAGEDOWN:
			vsb.value += vsb.page * 0.9
		KEY_PAGEUP:
			vsb.value -= vsb.page * 0.9
		KEY_HOME:
			vsb.value = 0
		KEY_END:
			vsb.value = vsb.max_value
		KEY_DOWN:
			vsb.value += line_px
		KEY_UP:
			vsb.value -= line_px
		KEY_SPACE:
			vsb.value += vsb.page * 0.9 * (-1.0 if k.shift_pressed else 1.0)
		_:
			return
	get_viewport().set_input_as_handled()
