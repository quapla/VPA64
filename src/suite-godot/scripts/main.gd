# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
extends Control
## VPA64 Suite - the window.  Left the games, right the selected game with
## its steps (fetch, optimise, play, upload, mark done), below what the
## programs said.  The guide and the settings editor open over the window.

const C_BG := Color("#0d1320")
const C_PANEL := Color("#111a2b")
const C_CARD := Color("#141e31")
const C_LINE := Color("#1f2a40")
const C_TEXT := Color("#e6ecf5")
const C_DIM := Color("#8a97ad")
const C_ACCENT := Color("#4a7af0")
const C_GREEN := Color("#2a9a68")
const C_GOLD := Color("#ffd27a")
const C_RED := Color("#ff9b8a")
const C_OK := Color("#7fdca7")
const VERSION := "0.60"               ## 0.56: shown in the window title
const SLEEP_GAP_S := 60.0            ## 0.56: a pause of _process longer than this = the PC slept

var sel: int = 0                     ## index into Suite.games
var runner := Runner.new()
var checker := Runner.new()
var busy := false
var playing := false                  ## 0.58: busy only because VPA64 runs: the server may be asked
var stop_check := false               ## 0.58: end the check after the current question
var checking := false                 ## 0.58: _check_all is under way
var _err_logged := {}                 ## 0.58: game number -> last error of the server check in the log
const CHECK_LIMIT_S := 55             ## 0.58: one question to the server is ended after this time
var last_check_ms: int = -1          ## 0.56: kept for "asked at"; the due check uses the wall clock
var last_check_unix: float = -1.0    ## 0.56: wall clock of the last server check
var _last_tick_unix: float = 0.0     ## 0.56: wall clock of the last _process (sleep detection)
var overlay: Control = null

# widgets
var root_box: HBoxContainer
var list_box: VBoxContainer
var check_label: Label
var head_sub: Label
var head_title: Label
var head_host: Label
var cards: Dictionary = {}
var step_buttons: Array = []
var extra_box: HFlowContainer
var progress: ProgressBar
var status_label: Label
var log_view: RichTextLabel
var hint_label: Label
var helps_btn: Button = null           ## 0.55
var extra_btn: Dictionary = {}       ## 0.52: the extra buttons by key
var last_output: String = ""         ## 0.53: what the last program of run() printed


func _ready() -> void:
	theme = _make_theme(Suite.gui_font)
	get_window().title = "VPA64 Suite " + VERSION		# 0.56
	get_window().min_size = Vector2i(900, 600)
	L.changed.connect(_build)
	_build()
	if Suite.first_start:
		_ask_language()


func _process(_d: float) -> void:
	if runner.running:
		progress.value = fmod(Time.get_ticks_msec() / 12.0, 100.0)
		status_label.text = status_label.get_meta("base", "") + "  " + str(runner.elapsed_s()) + " s"
	# 0.56: energy saving - the suite runs in low processor mode and never asks
	# Windows to stay awake (no wake timers, keep_screen_on=false).  While the
	# PC sleeps nothing is polled; a jump of the wall clock between two frames
	# means it slept, and the due server check runs right away.
	var now := Time.get_unix_time_from_system()
	if _last_tick_unix > 0.0 and now - _last_tick_unix > SLEEP_GAP_S:
		if Suite.auto_check_min > 0:
			log_add(L.t("Zurück aus dem Ruhezustand (%d min) – frage die Server jetzt.", "Back from sleep (%d min) – asking the servers now.") % int((now - _last_tick_unix) / 60.0), C_DIM)
			last_check_unix = -1.0
	_last_tick_unix = now
	if Suite.auto_check_min > 0 and not checking and (not busy or playing):		# 0.58: also with VPA64, the guide or the settings open
		if last_check_unix < 0.0 or now - last_check_unix > Suite.auto_check_min * 60.0 or now < last_check_unix:
			_check_all()


# ================================================================ theme

func _box(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 10, pad: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1 if border.a > 0 else 0)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	return s


func _make_theme(fs: int) -> Theme:
	var t := Theme.new()
	t.default_font_size = fs
	t.set_color("font_color", "Label", C_TEXT)
	t.set_color("font_color", "Button", C_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("#5d6a80"))
	t.set_stylebox("normal", "Button", _box(Color("#1a2438"), Color("#2c3a55"), 8, 14))
	t.set_stylebox("hover", "Button", _box(Color("#22304a"), Color("#3a4c70"), 8, 14))
	t.set_stylebox("pressed", "Button", _box(Color("#2a3a5a"), C_ACCENT, 8, 14))
	t.set_stylebox("disabled", "Button", _box(Color("#151d2c"), Color("#1f2a40"), 8, 14))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), C_ACCENT, 8, 14))
	t.set_stylebox("panel", "PanelContainer", _box(C_PANEL, C_LINE, 12, 16))
	t.set_stylebox("normal", "LineEdit", _box(Color("#0b111c"), Color("#2c3a55"), 6, 8))
	t.set_stylebox("focus", "LineEdit", _box(Color("#0b111c"), C_ACCENT, 6, 8))
	t.set_color("font_color", "LineEdit", C_TEXT)
	t.set_stylebox("background", "ProgressBar", _box(C_LINE, Color(0, 0, 0, 0), 4, 0))
	t.set_stylebox("fill", "ProgressBar", _box(C_ACCENT, Color(0, 0, 0, 0), 4, 0))
	t.set_color("default_color", "RichTextLabel", C_TEXT)
	t.set_stylebox("panel", "AcceptDialog", _box(C_PANEL, C_LINE, 10, 16))
	return t


func _label(text: String, size: int = 0, color: Color = C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l


func _button(text: String, cb: Callable, color: Color = Color(0, 0, 0, 0)) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	b.custom_minimum_size.y = 44
	if color.a > 0:
		b.add_theme_stylebox_override("normal", _box(color.darkened(0.35), color, 8, 14))
		b.add_theme_stylebox_override("hover", _box(color.darkened(0.2), color.lightened(0.2), 8, 14))
	return b


# ================================================================ layout

func _build() -> void:
	for c in get_children():
		if c != overlay and not (c is Window):		# 0.55: open menus and dialogs stay (the server check rebuilds the page)
			c.queue_free()
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)
	root_box = HBoxContainer.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_box.add_theme_constant_override("separation", 0)
	add_child(root_box)
	if overlay != null:
		move_child(overlay, get_child_count() - 1)

	# ---- left: the games
	var side := PanelContainer.new()
	side.custom_minimum_size.x = 320
	side.add_theme_stylebox_override("panel", _box(Color("#0f1726"), C_LINE, 0, 18))
	root_box.add_child(side)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	side.add_child(sv)
	sv.add_child(_label("VPA64 Suite", int(Suite.gui_font * 1.4)))
	var n_new := 0
	for g in Suite.games:
		if Suite.new_turn_there(g):
			n_new += 1
	sv.add_child(_label(L.t("Spiele: %d · neue Züge: %d", "games: %d · new turns: %d") % [Suite.games.size(), n_new], 0, C_DIM))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(scroll)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(list_box)
	_fill_list()
	check_label = _label("", int(Suite.gui_font * 0.8), C_DIM)
	check_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(check_label)
	_update_check_label()
	var row1 := HBoxContainer.new()
	sv.add_child(row1)
	var nb := _button(L.t("+ Neues Spiel", "+ New game"), _new_game_dialog)
	nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(nb)
	row1.add_child(_button(L.t("Jetzt fragen", "Ask now"), _ask_now))
	var row2 := HBoxContainer.new()
	sv.add_child(row2)
	var sb := _button(L.t("Einstellungen", "Settings"), _open_settings.bind(Suite.ini_path(), "VPA64SUITE.INI.cat", ""))
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(sb)
	var hb := _button(L.t("Anleitung", "Guide"), _open_guide)
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(hb)
	# 0.53: the collection of help files (was Alt-F1 in VPA) next to the language
	var row3 := HBoxContainer.new()
	sv.add_child(row3)
	var hf := _button(L.t("Hilfen …", "Help files …"), _helps_menu)
	helps_btn = hf
	hf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row3.add_child(hf)
	var lb := _button(L.t("Language: English", "Sprache: Deutsch"), _toggle_lang)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row3.add_child(lb)

	# ---- right: the selected game
	var main := MarginContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s in ["left", "right", "top", "bottom"]:
		main.add_theme_constant_override("margin_" + s, 26)
	root_box.add_child(main)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 16)
	main.add_child(mv)
	var head := HBoxContainer.new()
	mv.add_child(head)
	var hl := VBoxContainer.new()
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	head_sub = _label("", 0, C_DIM)
	hl.add_child(head_sub)
	head_title = _label("", int(Suite.gui_font * 2.0))
	hl.add_child(head_title)
	var hr := VBoxContainer.new()
	head.add_child(hr)
	var hl2 := _label(L.t("Nächster Hostlauf", "Next host run"), 0, C_DIM)
	hl2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hr.add_child(hl2)
	head_host = _label("", int(Suite.gui_font * 1.5), C_GOLD)
	head_host.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hr.add_child(head_host)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	mv.add_child(grid)
	cards.clear()
	for k in [["turn", L.t("Zug", "Turn")], ["status", L.t("Status", "Status")], ["server", L.t("Server", "Server")], ["msg", L.t("Nachrichten", "Messages")]]:
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(pc)
		var cv := VBoxContainer.new()
		pc.add_child(cv)
		cv.add_child(_label(k[1], int(Suite.gui_font * 0.8), C_DIM))
		var v := _label("", int(Suite.gui_font * 1.3))
		v.clip_text = true
		cv.add_child(v)
		cards[k[0]] = v

	var steps := PanelContainer.new()
	mv.add_child(steps)
	var stv := VBoxContainer.new()
	stv.add_theme_constant_override("separation", 12)
	steps.add_child(stv)
	var sth := HBoxContainer.new()
	stv.add_child(sth)
	var stl := _label(L.t("Dein Zug", "Your turn"))
	stl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sth.add_child(stl)
	sth.add_child(_button(L.t("Alles der Reihe nach", "All in a row"), _act.bind("all"), C_GREEN))
	var sg := GridContainer.new()
	sg.columns = 4							# 0.60: the planets are set by VPA64 itself (Alt-R)
	sg.add_theme_constant_override("h_separation", 10)
	stv.add_child(sg)
	step_buttons.clear()
	for s in [["fetch", L.t("1 · Zug holen", "1 · Fetch turn")],
			["play", L.t("2 · Spielen und hochladen", "2 · Play and upload")], ["upload", L.t("3 · Hochladen", "3 · Upload")],
			["ready", L.t("4 · Zug fertig melden", "4 · Mark turn done")]]:
		var b := _button(s[1], _act.bind(s[0]), C_ACCENT if s[0] == "play" else Color(0, 0, 0, 0))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 56
		sg.add_child(b)
		step_buttons.append(b)
	var pr := HBoxContainer.new()
	stv.add_child(pr)
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.custom_minimum_size = Vector2(200, 10)
	progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress.value = 0
	pr.add_child(progress)
	status_label = _label(L.t("Bereit.", "Ready."), int(Suite.gui_font * 0.85), C_DIM)
	status_label.custom_minimum_size.x = 380
	pr.add_child(status_label)
	hint_label = _label("", int(Suite.gui_font * 0.85), C_GOLD)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stv.add_child(hint_label)

	extra_box = HFlowContainer.new()
	extra_box.add_theme_constant_override("h_separation", 8)
	extra_box.add_theme_constant_override("v_separation", 8)
	mv.add_child(extra_box)
	for e in [["messages", L.t("Nachrichten lesen", "Read messages")], ["catchup", L.t("# Fehlende Züge nachholen", "# Catch up on missing turns")],
			["login", L.t("An-/Ummelden", "Log in / switch account")], ["backup", L.t("Sicherung jetzt", "Backup now")],
			["list", L.t("Spieleliste vom Server", "Server game list")], ["players", L.t("Spielerprofile holen", "Fetch player profiles")],
			["game_settings", L.t("Spiel-Einstellungen", "Game settings")],
			["vpa_settings", L.t("VPA64-Einstellungen", "VPA64 settings")], ["folder", L.t("Ordner öffnen", "Open folder")],
			["remove", L.t("Aus der Liste nehmen", "Remove from list")]]:
		var eb := _button(e[1], _act.bind(e[0]))
		extra_box.add_child(eb)
		extra_btn[e[0]] = eb

	var lp := PanelContainer.new()
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(lp)
	log_view = RichTextLabel.new()
	log_view.bbcode_enabled = true
	log_view.scroll_following = true
	log_view.selection_enabled = true
	log_view.context_menu_enabled = true	# 0.44: right click: copy / select all
	log_view.focus_mode = Control.FOCUS_CLICK	# 0.44: Ctrl-C / Ctrl-A after a click into the report
	log_view.deselect_on_focus_loss_enabled = false
	log_view.add_theme_font_size_override("normal_font_size", int(Suite.gui_font * 0.85))
	log_view.add_theme_font_override("normal_font", _mono())
	lp.add_child(log_view)
	_show_game()


func _mono() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "DejaVu Sans Mono", "Liberation Mono", "monospace"])
	return f


func _fill_list() -> void:
	for c in list_box.get_children():
		c.queue_free()
	if Suite.games.is_empty():
		var l := _label(L.t("Noch keine Spiele.\nMit „+ Neues Spiel“ anlegen.", "No games yet.\nCreate one with “+ New game”."), 0, C_DIM)
		list_box.add_child(l)
		return
	for i in Suite.games.size():
		var g: Dictionary = Suite.games[i]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 64
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var badge := ""
		if Suite.new_turn_there(g):
			badge = L.t("  – NEU: Zug %d", "  – NEW: turn %d") % Suite.srv_turn[g["n"]]
		elif Suite.new_msg_there(g):
			badge = L.t("  – Nachricht", "  – message")
		b.text = "%s%s\n%s %s%s · %s %s · %s" % [g["title"], badge, g["host"], g["hostid"], _race_tag(g), L.t("Zug", "turn"), Suite.game_turn(g), _over_tag(g) if _over_tag(g) != "" else Suite.status_text(g["status"])]
		var on: bool = i == sel
		b.add_theme_stylebox_override("normal", _box(Color("#1b2b47") if on else C_CARD, C_ACCENT if on else C_LINE, 10, 14))
		b.add_theme_stylebox_override("hover", _box(Color("#20314f"), Color("#3a5a9a"), 10, 14))
		if badge != "":
			b.add_theme_color_override("font_color", C_OK if Suite.new_turn_there(g) else C_GOLD)
		b.pressed.connect(func(): _select(i))
		list_box.add_child(b)


func _select(i: int) -> void:
	sel = i
	_fill_list()
	_show_game()


func _game() -> Dictionary:
	if sel < 0 or sel >= Suite.games.size():
		return {}
	return Suite.games[sel]


func _show_game() -> void:
	var g := _game()
	var has := not g.is_empty()
	for b in step_buttons:
		b.disabled = not has or busy
	for b in extra_box.get_children():
		b.disabled = not has or busy
	if not has:
		head_sub.text = ""
		head_title.text = L.t("Willkommen", "Welcome")
		head_host.text = ""
		for k in cards:
			cards[k].text = "–"
		hint_label.text = L.t("Lege links mit „+ Neues Spiel“ dein erstes Spiel an. Die Anleitung erklärt jeden Schritt.",
			"Create your first game with “+ New game” on the left. The guide explains every step.")
		return
	var hostname: String = {"NU": "planets.nu", "PCC": "PlanetsCentral", "FILE": L.t("Dateien", "files")}.get(g["host"], g["host"])
	head_sub.text = "%s · %s %s · %s %d" % [hostname, L.t("Spiel", "game"), g["hostid"], L.t("Spieler", "player"), g["player"]]
	head_title.text = g["title"]
	_profiles_hint(g)                            # 0.49
	var nh := Suite.next_host(g)
	head_host.text = nh if nh != "" else "–"
	cards["turn"].text = Suite.game_turn(g)
	cards["status"].text = Suite.status_text(g["status"])
	cards["server"].text = str(Suite.srv_turn.get(g["n"], "–")) if g["host"] == "NU" else "–"
	cards["msg"].text = L.t("neu", "new") if Suite.new_msg_there(g) else "–"
	var hint := ""
	if Suite.new_turn_there(g):
		hint = L.t("Auf planets.nu liegt Zug %d bereit – „Alles der Reihe nach“ holt und startet ihn.", "Turn %d is ready on planets.nu – “All in a row” fetches and starts it.") % Suite.srv_turn[g["n"]]
	elif g["status"] in ["geaendert", "geaendert-fertig"]:
		hint = L.t("In VPA64 wurde seit dem letzten Hochladen etwas geändert – „3 · Hochladen“.", "Something changed in VPA64 since the last upload – “3 · Upload”.")
	var no_access: bool = not Suite.has_access(g)		# 0.53: an access key must be in the file
	if hint == "" and no_access:
		hint = L.t("Noch kein Zugang – „An-/Ummelden“.", "No access yet – “Log in / switch account”.")
	hint_label.text = hint
	# 0.53: log in again or switch the account at any time - the button stays for NU and PCC
	if extra_btn.has("login"):
		extra_btn["login"].visible = g["host"] != "FILE"


func _update_check_label() -> void:
	if check_label == null:
		return
	if last_check_ms < 0:
		check_label.text = L.t("planets.nu wird gleich gefragt …", "planets.nu will be asked shortly …") if Suite.auto_check_min > 0 else ""
		return
	var t := str(check_label.get_meta("at", Time.get_time_string_from_system().substr(0, 5)))
	var lines := PackedStringArray([L.t("planets.nu zuletzt gefragt um ", "planets.nu last asked at ") + t])
	# 0.58: games without an answer are named; the reason is in the log
	var bad := PackedStringArray()
	for g in Suite.games:
		if Suite.srv_err.get(g["n"], "") != "":
			bad.append(g["title"])
	if not bad.is_empty():
		lines.append(L.t("Keine Antwort für: ", "No answer for: ") + ", ".join(bad))
	check_label.text = "\n".join(lines)
	check_label.add_theme_color_override("font_color", C_RED if not bad.is_empty() else C_DIM)


func log_add(text: String, color: Color = C_TEXT) -> void:
	if log_view == null:
		return
	log_view.push_color(color)
	log_view.add_text(text.strip_edges(false, true) + "\n")
	log_view.pop()


# ================================================================ running programs

func _set_busy(b: bool, label: String = "") -> void:
	busy = b
	status_label.set_meta("base", label)
	status_label.text = label if b else L.t("Bereit.", "Ready.")
	if not b:
		progress.value = 0
	_show_game()


func win(p: String) -> String:
	return p.replace("/", "\\") if OS.get_name() == "Windows" else p


## runs one program and waits; returns the exit code
func run(workdir: String, exe: String, args: Array, label: String, hide_from: int = -1, interactive: bool = false) -> int:
	var a := PackedStringArray()
	for x in args:
		var sx := str(x)
		# a switch like /FF stays as it is; only paths get backslashes
		a.append(sx if sx.begins_with("/") and not sx.begins_with("//") else win(sx))
	status_label.set_meta("base", label)
	# 0.58: never two c2nu.pl at once - a check under way stops after its current question
	if checking and not interactive:
		status_label.set_meta("base", L.t("Warte auf die laufende Abfrage …", "Waiting for the question under way …"))
	while checking and not interactive:
		stop_check = true
		await get_tree().create_timer(0.1).timeout
	status_label.set_meta("base", label)
	runner.start(win(workdir), win(exe), a, hide_from, interactive)
	log_add(runner.shown_line, C_DIM)
	var res: Array = await runner.finished
	var code: int = res[0]
	last_output = str(res[1])		# 0.53
	if str(res[1]).strip_edges() != "":
		log_add(str(res[1]))
	return code


func perl_script(g: Dictionary) -> String:
	return Suite.abs_path(Suite.c2nu if g["host"] == "NU" else Suite.c2connect)


func _act(what: String) -> void:
	if busy:
		return
	var g := _game()
	if g.is_empty():
		return
	match what:
		"game_settings":
			_open_settings(Suite.ini_path(), "VPA64SUITE.INI.cat", Suite.section(g))
			return
		"vpa_settings":
			_vpa_settings_menu(g)
			return
		"login":
			_login_dialog(g)
			return
		"folder":
			DirAccess.make_dir_recursive_absolute(Suite.game_path(g))
			OS.shell_open(Suite.game_path(g))
			return
		"remove":
			_remove_dialog(g)
			return
		"messages":
			_messages_dialog(g)
			return
		"catchup":
			_catchup_dialog(g)
			return
	_set_busy(true, "…")
	match what:
		"fetch":
			await do_fetch(g)
		"play":
			if await do_play(g):
				await do_upload(g)
		"upload":
			await do_upload(g)
		"ready":
			await do_ready(g)
		"all":
			if await do_fetch(g):
				if await do_play(g):
					await do_upload(g)
		"backup":
			log_add(Suite.backup(g))
		"list":
			if g["host"] == "FILE":
				log_add(L.t("Dieses Spiel hat keinen Server.", "This game has no server."), C_GOLD)
			else:
				await run(Suite.game_path(g), Suite.exe_path(Suite.perl), [perl_script(g), "list"], L.t("Frage den Server …", "Asking the server …"))
		"players":
			await do_players(g, true)
	_set_busy(false)
	_fill_list()
	_show_game()


func do_fetch(g: Dictionary) -> bool:
	var gd := Suite.game_path(g)
	var before := Suite.game_turn(g)
	DirAccess.make_dir_recursive_absolute(gd)
	if Suite.backup_before_fetch:
		log_add(Suite.backup(g), C_DIM)
	var rc := 0
	var label := L.t("Hole den Zug …", "Fetching the turn …")
	if g["host"] == "NU":
		rc = await run(gd, Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2nu), "--dropmines=0", "unpack", g["hostid"]], label)
	elif g["host"] == "PCC":
		var args := [Suite.abs_path(Suite.c2connect), "rst"]
		var path := await _pcc_path(g)		# 0.54: the server path, not the game's name
		if path == "":
			return false
		args += [path, str(g["player"])]
		rc = await run(gd, Suite.exe_path(Suite.perl), args, label)
		if rc == 0 and last_output.find("Result downloaded successfully") < 0:
			rc = 1
	else:
		var inb: String = g["inbox"] if str(g["inbox"]) != "" else "Up-Down"		# 0.54: like VGAPSUIT.BAT
		DirAccess.make_dir_recursive_absolute(Suite.abs_path(inb))
		var src := Suite.abs_path(inb).path_join(g["rst_file"])
		if not FileAccess.file_exists(src):
			log_add(L.t("FEHLER: %s nicht gefunden", "ERROR: %s not found") % src, C_RED)
			rc = -1
		elif DirAccess.rename_absolute(src, gd.path_join(src.get_file())) != OK:
			log_add(L.t("FEHLER: Datei lässt sich nicht verschieben", "ERROR: file cannot be moved"), C_RED)
			rc = -1
	if rc != 0:
		log_add(L.t("Holen fehlgeschlagen (Code %d).", "Fetch failed (code %d).") % rc, C_RED)
		return false
	Suite.set_status(g, "geholt")
	if g["host"] == "NU":
		var nh := Suite.note_next_host(g)
		if nh != "":
			log_add(L.t("Nächster Hostlauf laut planets.nu: ", "Next host run according to planets.nu: ") + nh)
		if before != "-" and Suite.game_turn(g) == before:
			log_add(L.t("Der Server hat wieder Zug %s geliefert – der Host ist noch nicht gelaufen.", "The server delivered turn %s again – the host has not run yet.") % before, C_GOLD)
		else:
			log_add(L.t("Zug %s geholt.", "Turn %s fetched.") % Suite.game_turn(g), C_OK)
		if not FileAccess.file_exists(gd.path_join("VPA64PLAYERS.INI")):
			await do_players(g, false)
	else:
		log_add(L.t("Geholt.", "Fetched."), C_OK)
	return true


## 0.54: PlanetsCentral wants the game's path on the server (e.g. u/quapla/northstar20), as
## "c2connect.pl list" shows it. HostId may hold the game number or the name: then the path is
## looked up in the list once and stored as HostId.
func _pcc_path(g: Dictionary) -> String:
	var id := str(g["hostid"]).strip_edges()
	if id.find("/") >= 0:
		return id
	var gd := Suite.game_path(g)
	var rc := await run(gd, Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2connect), "list"], L.t("Suche den Spielpfad bei PlanetsCentral …", "Looking up the game path at PlanetsCentral …"))
	var found := ""
	if rc == 0:
		for line in last_output.split("\n"):
			var l := line.strip_edges()
			if l == "" or l.begins_with("Game ") or l.begins_with("---"):
				continue
			var parts := l.split(" ", false)
			var nr := ""
			var p := ""
			if parts.size() >= 2 and parts[0].is_valid_int():
				nr = parts[0]
				p = parts[1]
			elif parts.size() >= 1:
				p = parts[0]
			if p.find("/") < 0:
				continue
			var rest := l.substr(l.find(p) + p.length()).strip_edges()
			if (id != "" and (nr == id or p.get_file().to_lower() == id.to_lower() or rest.to_lower().begins_with(id.to_lower()))) \
					or (id == "" and found == ""):
				found = p
				break
	if found == "":
		log_add(L.t("Spielpfad bei PlanetsCentral nicht gefunden für „%s“. Unter „Spiel-Einstellungen“ bei der Spielnummer den Pfad aus der Liste oben eintragen (z. B. u/name/spiel).", "Game path at PlanetsCentral not found for “%s”. In “Game settings” enter the path from the list above as game number (e.g. u/name/game).") % id, C_RED)
		return ""
	g["hostid"] = found
	Suite.ini.put("Game%d" % g["n"], "HostId", found)
	Suite.ini.save()
	log_add(L.t("Spielpfad bei PlanetsCentral: %s (gespeichert)", "Game path at PlanetsCentral: %s (stored)") % found, C_OK)
	return found


func do_players(g: Dictionary, force: bool) -> void:
	if g["host"] != "NU":
		if force:
			log_add(L.t("Spielerprofile gibt es nur bei planets.nu.", "Player profiles exist only on planets.nu."), C_GOLD)
		return
	if not FileAccess.file_exists(Suite.game_path(g).path_join("c2rst.txt")):
		if force:
			log_add(L.t("Noch kein Zug geholt.", "No turn fetched yet."), C_GOLD)
		return
	var rc := await run(Suite.game_path(g), Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2nu), "players"], L.t("Hole die Spielerprofile …", "Fetching the player profiles …"))
	if rc != 0:
		log_add(L.t("Die Spielerprofile ließen sich nicht holen.", "The player profiles could not be fetched."), C_GOLD)


func _split_opts(s: String) -> Array:
	var out: Array = []
	for p in s.split(" ", false):
		out.append(p)
	return out


## a path relative to a folder (VPA64 keeps the game folder in a short string)
func rel_path(from_dir: String, to: String) -> String:
	var a := from_dir.replace("\\", "/").trim_suffix("/").split("/")
	var b := to.replace("\\", "/").trim_suffix("/").split("/")
	if a.size() == 0 or b.size() == 0 or a[0].to_lower() != b[0].to_lower():
		return to
	var i := 0
	while i < a.size() and i < b.size() and a[i].to_lower() == b[i].to_lower():
		i += 1
	var parts := PackedStringArray()
	for _k in range(i, a.size()):
		parts.append("..")
	for k in range(i, b.size()):
		parts.append(b[k])
	return "/".join(parts) if parts.size() > 0 else "."


func do_play(g: Dictionary) -> bool:
	if Suite.nu_ini_old(g):
		log_add(L.t("VPA64NU.INI ist älter als diese Version – wird neu geschrieben.", "VPA64NU.INI is older than this version – it is written again."))
		await run(Suite.game_path(g), Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2nu), "nuini"], "nuini …")
	Suite.mark_seen(g)
	var vpa := Suite.abs_path(Suite.vpa64)
	var vdir := vpa.get_base_dir()
	var args := [str(g["player"]), rel_path(vdir, Suite.game_path(g))] + _split_opts(Suite.vpa_options)
	# 0.49: what VPA64 writes into its window (VPA64CON.LOG, VPA64 4.1.66) shows here too
	var con := vdir.path_join("VPA64CON.LOG")
	if FileAccess.file_exists(con):
		DirAccess.remove_absolute(con)
	var tail := {"pos": 0, "rest": ""}
	# 0.56: how long until VPA64 shows a sign of life (start delay, item 24):
	# VPA64CON.LOG is created by VPA64 at once (empty), the first line in it
	# or VPA64START.LOG (written by VPA64 at its first start phase) is "output"
	var slog := vdir.path_join("VPA64START.LOG")
	if FileAccess.file_exists(slog):
		DirAccess.remove_absolute(slog)
	var watch := {"t0": Time.get_ticks_msec(), "created": -1.0, "first": -1.0, "warned": false}
	log_add(L.t("VPA64 wird gestartet …", "starting VPA64 …"), C_DIM)
	var tm := Timer.new()
	tm.wait_time = 0.5
	add_child(tm)
	tm.timeout.connect(func():
		_con_tail(con, tail)
		_start_watch(con, slog, watch))
	tm.start()
	playing = true
	var rc := await run(vdir, vpa, args, L.t("VPA64 läuft – nach dem Beenden wird hochgeladen …", "VPA64 is running – the turn is uploaded when it ends …"), -1, true)
	playing = false
	tm.stop()
	_con_tail(con, tail)
	if str(tail["rest"]).strip_edges() != "":
		log_add(str(tail["rest"]).strip_edges(), C_DIM)
	tm.queue_free()
	# 0.50: VPA64 crashed and its window was closed by hand - no upload
	if FileAccess.file_exists(con):
		var ct := FileAccess.get_file_as_string(con)
		if ct.contains("has occurred. Please report") or ct.contains("unhandled exception") or ct.contains("Runtime error"):
			log_add(L.t("VPA64 ist abgestürzt (siehe oben) – es wird nicht hochgeladen.", "VPA64 crashed (see above) – nothing is uploaded."), C_RED)
			return false
	if rc == Runner.QUICK_END:
		log_add(L.t("VPA64 hat sich gleich wieder beendet – der Grund stand im VPA64-Fenster. Es wird nicht hochgeladen.", "VPA64 ended right away – the reason was shown in the VPA64 window. Nothing is uploaded."), C_GOLD)
		return false
	if rc != 0:
		log_add(L.t("VPA64 wurde mit Code %d beendet.", "VPA64 ended with code %d.") % rc, C_RED)
		return false
	Suite.set_status(g, "geaendert-fertig" if Suite.was_ready(g) else "geaendert")
	return true


## 0.56: start delay - notes in the report while VPA64 starts (see do_play)
func _start_watch(con: String, slog: String, w: Dictionary) -> void:
	if float(w["first"]) >= 0.0:
		return
	var el := (Time.get_ticks_msec() - int(w["t0"])) / 1000.0
	if float(w["created"]) < 0.0 and FileAccess.file_exists(con):
		w["created"] = el
	var out := FileAccess.file_exists(slog)
	if not out and FileAccess.file_exists(con):
		var f := FileAccess.open(con, FileAccess.READ)
		if f != null:
			out = f.get_length() > 0
			f.close()
	if out:
		w["first"] = el
		if el > 5.0:
			var t := L.t("VPA64 brauchte %d s bis zur ersten Ausgabe", "VPA64 took %d s until first output") % int(el)
			if float(w["created"]) >= 0.0 and el - float(w["created"]) > 5.0:
				t += L.t(" (das Programm lief schon nach %d s).", " (the program was already running after %d s).") % int(w["created"])
			else:
				t += "."
			log_add(t, C_GOLD)
	elif el >= 10.0 and not bool(w["warned"]):
		w["warned"] = true
		log_add(L.t("Windows/Virenscanner prüft das Programm noch … (Klick ins Fenster kann helfen)", "Windows/virus scanner is still checking the program … (clicking into the window may help)"), C_GOLD)


## 0.56: the turn checker of PCC2ng (c2check, PCC II licence, tools\c2check.exe)
## before a THost/PHost/PlanetsCentral turn goes out.  Only where a TRN and its
## RST exist (planets.nu turns are no TRN files).  Returns false only when the
## checker found errors and the player chose not to upload.
func check_turn(g: Dictionary) -> bool:
	var gd := Suite.game_path(g)
	var exe := Suite.base_dir + ("tools/c2check.exe" if OS.get_name() == "Windows" else "tools/c2check")
	var trn := gd.path_join("PLAYER%d.TRN" % g["player"])
	var rst := gd.path_join("player%d.rst" % g["player"])
	if not FileAccess.file_exists(exe):
		return true
	if not FileAccess.file_exists(trn) or not FileAccess.file_exists(rst):
		log_add(L.t("Zugprüfung übersprungen (keine RST/TRN im Spielordner).", "Turn check skipped (no RST/TRN in the game folder)."), C_DIM)
		return true
	var specs := Suite.base_dir + "tools/specs"
	var args := ["-r", str(g["player"]), gd]
	if DirAccess.dir_exists_absolute(specs):
		args.append(specs)
	var rc := await run(gd, exe, args, L.t("Prüfe den Zug (c2check) …", "Checking the turn (c2check) …"))
	var out := last_output
	if rc == 0:
		log_add(L.t("Zugprüfung: keine Fehler gefunden.", "Turn check: no errors found."), C_OK)
		return true
	if out.contains("Check aborted") or out.contains("cannot handle"):
		log_add(L.t("Zugprüfung: c2check kann dieses Spiel nicht prüfen (z. B. erweiterte Schiffsliste) – der Zug wird ungeprüft hochgeladen.", "Turn check: c2check cannot check this game (e.g. an extended ship list) – the turn is uploaded unchecked."), C_GOLD)
		return true
	log_add(L.t("Zugprüfung: c2check meldet Fehler (Code %d) – Einzelheiten oben und in check.log im Spielordner.", "Turn check: c2check reports errors (code %d) – details above and in check.log in the game folder.") % rc, C_RED)
	if await _ask_yes(L.t("Zugprüfung", "Turn check"), L.t("Die Zugprüfung hat Fehler im Zug gefunden (siehe Bericht und check.log).\nDer Host könnte Befehle verwerfen oder den Zug ablehnen.\n\nTrotzdem hochladen?", "The turn check found errors in the turn (see the report and check.log).\nThe host may drop commands or reject the turn.\n\nUpload anyway?"), L.t("Trotzdem hochladen", "Upload anyway"), L.t("Abbrechen", "Cancel")):
		log_add(L.t("Wird trotz der Fehler hochgeladen.", "Uploading despite the errors."), C_GOLD)
		return true
	log_add(L.t("Nicht hochgeladen – erst in VPA64 nachsehen.", "Not uploaded – have a look in VPA64 first."), C_GOLD)
	return false


func do_upload(g: Dictionary) -> bool:
	var gd := Suite.game_path(g)
	var rc := 0
	var label := L.t("Lade den Zug hoch …", "Uploading the turn …")
	if g["host"] != "NU" and not await check_turn(g):		# 0.56
		return false
	if g["host"] == "NU":
		# 0.59: was the turn marked done before?  Then it stays done - ask the server,
		# the suite does not see what was done in the browser
		if not Suite.was_ready(g):
			await _ask_ready(g)
		rc = await run(gd, Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2nu), "maketurn"], label)
	elif g["host"] == "PCC":
		rc = await run(gd, Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2connect), "trn", str(g["player"])], label)
	else:
		var trn := gd.path_join("PLAYER%d.TRN" % g["player"])
		var outb: String = g["outbox"] if str(g["outbox"]) != "" else "Up-Down"		# 0.54
		var dst := Suite.abs_path(outb).path_join("player%d.trn" % g["player"])
		if not FileAccess.file_exists(trn):
			log_add(L.t("FEHLER: keine TRN-Datei – erst mit VPA64 spielen und speichern.", "ERROR: no TRN file – play and save with VPA64 first."), C_RED)
			rc = -1
		else:
			DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
			rc = DirAccess.copy_absolute(trn, dst)
			log_add(L.t("Kopiert nach ", "Copied to ") + dst)
	if rc != 0:
		log_add(L.t("Hochladen fehlgeschlagen (Code %d).", "Upload failed (code %d).") % rc, C_RED)
		return false
	if g["host"] != "NU":
		Suite.set_status(g, "gesendet")
		return true
	if Suite.was_ready(g):
		if await run(gd, Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2nu), "ready"], L.t("Melde wieder fertig …", "Marking done again …")) == 0:
			Suite.set_status(g, "fertig")
			log_add(L.t("Hochgeladen und wieder fertig gemeldet.", "Uploaded and marked done again."), C_OK)
		else:
			Suite.set_status(g, "gespielt")
			log_add(L.t("Hochgeladen, aber das Fertigmelden ging nicht – „4 · Zug fertig melden“.", "Uploaded, but marking done failed – “4 · Mark turn done”."), C_GOLD)
	else:
		Suite.set_status(g, "gespielt")
		log_add(L.t("Hochgeladen. Wenn alles passt: „4 · Zug fertig melden“.", "Uploaded. When all is right: “4 · Mark turn done”."), C_OK)
	return true


func do_ready(g: Dictionary) -> void:
	if g["host"] != "NU":
		log_add(L.t("Fertig melden geht von hier nur bei planets.nu.", "Marking done works from here only on planets.nu."), C_GOLD)
		return
	if g["status"] in ["geaendert", "geaendert-fertig"]:
		log_add(L.t("ACHTUNG: In VPA64 wurde seit dem letzten Hochladen etwas geändert – erst hochladen.", "CAUTION: something changed in VPA64 since the last upload – upload first."), C_GOLD)
	var gd := Suite.game_path(g)
	var rc := await run(gd, Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2nu), "ready"], L.t("Melde den Zug fertig …", "Marking the turn done …"))
	if rc != 0:
		log_add(L.t("Fertigmelden fehlgeschlagen (Code %d).", "Marking done failed (code %d).") % rc, C_RED)
		return
	Suite.set_status(g, "fertig")
	rc = await run(gd, Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2nu), "runhost"], L.t("Starte den Host …", "Starting the host …"))
	if rc == 0:
		log_add(L.t("Fertig gemeldet, Host gestartet.", "Marked done, host started."), C_OK)
	else:
		log_add(L.t("Fertig gemeldet. Den Host startet der Server nicht (das darf meist nur der Spielleiter).", "Marked done. The server did not start the host (usually only the game master may)."), C_OK)


# ================================================================ asking planets.nu

## 0.58: the question of one game failed - once per reason into the log
func _check_error(g: Dictionary, why: String, asked: bool = true) -> void:
	if asked:
		Suite.srv_err[g["n"]] = why
	if _err_logged.get(g["n"], "") != why:
		_err_logged[g["n"]] = why
		log_add(L.t("planets.nu, Spiel %s: %s", "planets.nu, game %s: %s") % [g["title"], why], C_GOLD)


## 0.59: before an upload: does planets.nu have this turn as done already?
func _ask_ready(g: Dictionary) -> void:
	if str(g["hostid"]).strip_edges() == "":
		return
	while checking:
		stop_check = true
		await get_tree().create_timer(0.1).timeout
	checking = true					# no second c2nu.pl meanwhile
	stop_check = false
	var r: Array = await _ask_server(g, ["info", g["hostid"], "--brief"])
	checking = false
	if r[0] != "":
		log_add(L.t("Ob der Zug schon fertig gemeldet war, ließ sich nicht fragen: %s", "Could not ask whether the turn was marked done already: %s") % r[0], C_GOLD)
	elif Suite.sync_ready(g, str(r[1])):
		log_add(L.t("Der Zug war auf planets.nu schon fertig gemeldet und bleibt es.", "The turn was marked done on planets.nu already and stays so."), C_DIM)


## 0.58: asks c2nu.pl one question; "" = answered, else the reason
func _ask_server(g: Dictionary, args: Array) -> Array:
	var a := PackedStringArray([win(Suite.abs_path(Suite.c2nu))])
	for x in args:
		a.append(str(x))
	checker.limit_s = CHECK_LIMIT_S
	checker.start(win(Suite.game_path(g)), win(Suite.exe_path(Suite.perl)), a)
	var r: Array = await checker.finished
	var out := str(r[1])
	if r[0] == Runner.TIMED_OUT:
		return [L.t("keine Antwort innerhalb von %d s", "no answer within %d s") % CHECK_LIMIT_S, out]
	if r[0] != 0:
		var last := ""
		for line in out.split("\n"):
			if line.strip_edges() != "":
				last = line.strip_edges()
		return [last if last != "" else L.t("Fehler (Code %d)", "error (code %d)") % r[0], out]
	return ["", out]


func _ask_now() -> void:
	if checking:
		log_add(L.t("Die Abfrage läuft schon.", "The server is being asked already."), C_DIM)
		return
	if busy and not playing:
		log_add(L.t("Bitte warten, bis der laufende Schritt fertig ist.", "Please wait until the current step is done."), C_DIM)
		return
	_err_logged.clear()
	_check_all()


func _check_all() -> void:
	if checking:
		return
	checking = true
	stop_check = false
	last_check_ms = Time.get_ticks_msec()
	last_check_unix = Time.get_unix_time_from_system()		# 0.56
	var news := false
	for g in Suite.games.duplicate():
		if stop_check:
			break
		if g["host"] != "NU":
			continue
		if str(g["hostid"]).strip_edges() == "":				# 0.58: no longer skipped silently
			_check_error(g, L.t("keine Spielnummer eingetragen (Einstellungen des Spiels)", "no game number entered (settings of the game)"), false)
			continue
		var gd := Suite.game_path(g)
		if not FileAccess.file_exists(gd.path_join("c2nu.ini")):
			_check_error(g, L.t("noch nicht angemeldet („Anmelden“)", "not logged in yet (“Log in”)"), false)
			continue
		if check_label != null:
			check_label.text = L.t("Frage planets.nu nach %s …", "Asking planets.nu about %s …") % g["title"]
		var r: Array = await _ask_server(g, ["info", g["hostid"], "--brief"])
		var got := false
		for line in str(r[1]).split("\n"):
			line = line.strip_edges()
			if line.begins_with("info.turn="):
				got = true
				var t := int(line.substr(10))
				if t > Suite.srv_turn.get(g["n"], 0) and t > Suite.local_turn(g):
					news = true
				Suite.srv_turn[g["n"]] = t
			elif line.begins_with("info.timetohost="):
				Suite.srv_text[g["n"]] = line.substr(16)
		if not got:
			_check_error(g, r[0] if r[0] != "" else L.t("keine gültige Antwort", "no valid answer"))
			continue
		Suite.srv_err.erase(g["n"])
		_err_logged.erase(g["n"])
		Suite.sync_ready(g, str(r[1]))			# 0.59
		if stop_check:
			break
		r = await _ask_server(g, ["activity"])
		if r[0] == "":
			for line in str(r[1]).split("\n"):
				line = line.strip_edges()
				if line.begins_with("activity.maxid="):
					var m := int(line.substr(15))
					if m > Suite.srv_msg.get(g["n"], 0) and m > Suite.seen_msg(g) and Suite.seen_msg(g) > 0:
						news = true
					Suite.srv_msg[g["n"]] = m
			if Suite.srv_msg.get(g["n"], 0) > 0 and not FileAccess.file_exists(Suite.seen_file(g)):
				Suite.mark_seen(g)
	if stop_check:
		last_check_unix = -1.0				# 0.58: broken off by a step: ask again right after it
	checking = false
	if check_label != null:
		check_label.set_meta("at", Time.get_time_string_from_system().substr(0, 5))
	_update_check_label()
	for g in Suite.games:                        # 0.45: like the console suite, new messages right away
		if Suite.new_msg_there(g) and not _msg_logged.has(str(g["n"]) + ":" + str(Suite.srv_msg.get(g["n"], 0))):
			_msg_logged[str(g["n"]) + ":" + str(Suite.srv_msg.get(g["n"], 0))] = true
			_log_new_messages(g)
	if news:
		_beep()                                  # like the console suite: 880 Hz, 150 ms
		DisplayServer.window_request_attention()
	_fill_list()
	_show_game()


var _beeper: AudioStreamPlayer


## a short tone for a new turn or message (the console suite uses
## Windows.Beep(880,150)); made once as a small WAV in memory
func _beep() -> void:
	if _beeper == null:
		var rate := 22050
		var n := int(rate * 0.15)
		var data := PackedByteArray()
		data.resize(n * 2)
		for i in n:
			var env := minf(1.0, minf(i, n - i) / (rate * 0.005))   # 5 ms fade in/out, no click
			var v := int(sin(TAU * 880.0 * i / rate) * 0.5 * env * 32767.0)
			data.encode_s16(i * 2, v)
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = rate
		wav.stereo = false
		wav.data = data
		_beeper = AudioStreamPlayer.new()
		_beeper.stream = wav
		add_child(_beeper)
	_beeper.play()


# ================================================================ dialogs

func _dialog(title: String) -> AcceptDialog:
	var d := AcceptDialog.new()
	d.title = title
	d.theme = theme
	d.min_size = Vector2i(520, 0)
	add_child(d)
	d.close_requested.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	return d


func _ask_language() -> void:
	var d := ConfirmationDialog.new()
	d.title = "VPA64 Suite"
	d.theme = theme
	d.dialog_text = "Sprache / Language"
	d.ok_button_text = "Deutsch"
	d.cancel_button_text = "English"
	add_child(d)
	d.confirmed.connect(func(): Suite.create_ini("DE"); d.queue_free(); _build(); _open_guide())
	d.canceled.connect(func(): Suite.create_ini("EN"); d.queue_free(); _build(); _open_guide())
	d.popup_centered()


func _toggle_lang() -> void:
	var l := "DE" if L.is_en() else "EN"
	Suite.ini.put("Global", "Language", l)
	L.set_lang(l)


## 0.53: log in with user name and password; true = the script said so.
## c2nu.pl before 0.4.43 ended with code 0 even when the login failed, so the answer counts.
## The password goes to the script as an argument (as in the batch files);
## the log shows *** in its place, the suite stores it nowhere.
func _do_login(g: Dictionary, u: String, p: String) -> bool:
	DirAccess.make_dir_recursive_absolute(Suite.game_path(g))
	var rc := await run(Suite.game_path(g), Suite.exe_path(Suite.perl), [perl_script(g), "login", u, p], L.t("Melde an …", "Logging in …"), 3)
	return rc == 0 and last_output.find("Login succeeded") >= 0


## 0.53: "Log in / switch account" - at any time, for NU and PCC: user name and
## password, for planets.nu also the access of another planets.nu game
func _login_dialog(g: Dictionary) -> void:
	if g["host"] == "FILE":
		log_add(L.t("Dieses Spiel hat keinen Server.", "This game has no server."), C_GOLD)
		return
	var nu: bool = g["host"] == "NU"
	var d := _dialog(L.t("An-/Ummelden bei ", "Log in / switch account at ") + ("planets.nu" if nu else "PlanetsCentral"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	d.add_child(v)
	var cur := Suite.access_user(g)
	var state := L.t("Noch kein Zugang in diesem Spiel.", "No access in this game yet.")
	if Suite.has_access(g):
		state = L.t("Angemeldet als „%s“.", "Logged in as “%s”.") % cur if cur != "" else L.t("Ein Zugang ist eingerichtet.", "An access is set up.")
	v.add_child(_label(state, 0, C_GOLD))
	var script := "c2nu.pl" if nu else "c2connect.pl"
	var info := _label(L.t("Benutzername und Passwort gehen nur an %s; die Suite speichert sie nicht.\nIm Spielordner bleibt nur ein Zugangsschlüssel. Ein anderes Konto ersetzt den alten Zugang.",
		"User name and password go to %s only; the suite does not store them.\nOnly an access key stays in the game folder. Another account replaces the old access.") % script, 0, C_DIM)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	# planets.nu: the access key belongs to the account - take it from another game
	var src := OptionButton.new()
	src.add_item(L.t("– mit Benutzername und Passwort anmelden –", "– log in with user name and password –"))
	var src_games := []
	if nu:
		for og in Suite.games:
			if og["n"] != g["n"] and og["host"] == "NU" and Suite.has_access(og):
				var ou := Suite.access_user(og)
				src.add_item(L.t("Zugang aus „%s“ übernehmen", "access of “%s”") % og["title"] + ("  (" + ou + ")" if ou != "" else ""))
				src_games.append(og)
	if not src_games.is_empty():
		v.add_child(src)
	var user := LineEdit.new()
	user.placeholder_text = L.t("Benutzername", "User name")
	user.text = cur
	v.add_child(user)
	var pw := LineEdit.new()
	pw.secret = true
	pw.placeholder_text = L.t("Passwort (wird nicht gespeichert)", "Password (is not stored)")
	v.add_child(pw)
	src.item_selected.connect(func(i):
		user.editable = i == 0
		pw.editable = i == 0)
	d.ok_button_text = L.t("Anmelden", "Log in")
	d.add_cancel_button(L.t("Abbrechen", "Cancel"))
	d.register_text_enter(pw)
	d.confirmed.connect(func():
		var u := user.text.strip_edges()
		var p := pw.text
		var from := src.selected
		d.queue_free()
		if from > 0:
			if _copy_access(src_games[from - 1], g):
				log_add(L.t("Zugang aus „%s“ übernommen.", "Access of “%s” taken over.") % src_games[from - 1]["title"], C_OK)
			else:
				log_add(L.t("Im anderen Spiel ist kein Zugang.", "The other game has no access."), C_RED)
			_show_game()
			return
		if u == "" or p == "":
			log_add(L.t("Benutzername und Passwort fehlen – nicht angemeldet.", "User name and password missing – not logged in."), C_GOLD)
			return
		_set_busy(true, "…")
		var ok: bool = await _do_login(g, u, p)
		log_add(L.t("Angemeldet als „%s“.", "Logged in as “%s”.") % u if ok else L.t("Anmeldung fehlgeschlagen – Benutzername und Passwort prüfen (der alte Zugang bleibt).", "Login failed – check user name and password (the old access stays)."), C_OK if ok else C_RED)
		_set_busy(false))
	d.popup_centered()
	if user.text == "":
		user.grab_focus()
	else:
		pw.grab_focus()


func _new_game_dialog() -> void:
	var d := _dialog(L.t("Neues Spiel", "New game"))
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 12)
	d.add_child(gr)
	var f := {}
	var add := func(key: String, label: String, ctl: Control):
		gr.add_child(_label(label))
		ctl.custom_minimum_size.x = 300
		gr.add_child(ctl)
		f[key] = ctl
	var host := OptionButton.new()
	host.add_item("planets.nu")
	host.add_item("PlanetsCentral")
	host.add_item(L.t("Ergebnisdatei (Mail, anderer Host)", "result file (mail, other host)"))
	add.call("host", "Server", host)
	var hid := LineEdit.new()
	hid.placeholder_text = L.t("z. B. 541612 (aus der Adresszeile)", "e.g. 541612 (from the address bar)")
	add.call("hostid", L.t("Spielnummer", "Game number"), hid)
	var pl := SpinBox.new()
	pl.min_value = 1
	pl.max_value = 11
	pl.value = 1
	add.call("player", L.t("Deine Spielernummer (Slot)", "Your player number (slot)"), pl)
	var dir := LineEdit.new()
	dir.placeholder_text = L.t("Ordnername, z. B. HS541612", "folder name, e.g. HS541612")
	add.call("dir", L.t("Ordner", "Folder"), dir)
	var title := LineEdit.new()
	add.call("title", L.t("Name in der Liste", "Name in the list"), title)
	var inbox := LineEdit.new()
	add.call("inbox", L.t("Nur Dateien: Eingangsordner", "Files only: inbox folder"), inbox)
	var rst := LineEdit.new()
	rst.placeholder_text = "player1.rst"
	add.call("rst", L.t("Nur Dateien: RST-Datei", "Files only: RST file"), rst)
	var outbox := LineEdit.new()
	add.call("outbox", L.t("Nur Dateien: Ausgangsordner", "Files only: outbox folder"), outbox)
	# 0.52: the access right away - from another planets.nu game of the account, or user name and password
	var src := OptionButton.new()
	src.add_item(L.t("– mit Benutzername und Passwort anmelden –", "– log in with user name and password –"))
	var src_games := []
	for og in Suite.games:
		if og["host"] == "NU" and FileAccess.file_exists(Suite.game_path(og).path_join("c2nu.ini")):
			src.add_item(L.t("Zugang aus „%s“ übernehmen", "access of “%s”") % og["title"])
			src_games.append(og)
	add.call("src", L.t("Zugang (planets.nu)", "Access (planets.nu)"), src)
	var user := LineEdit.new()
	user.placeholder_text = L.t("Benutzername", "User name")
	add.call("user", L.t("Benutzername", "User name"), user)
	var pw := LineEdit.new()
	pw.secret = true
	pw.placeholder_text = L.t("wird nicht gespeichert", "is not stored")
	add.call("pw", L.t("Passwort", "Password"), pw)
	if src_games.size() > 0:
		src.selected = 1
	var upd := func(_i = 0):
		var nu: bool = host.selected == 0
		var srv: bool = host.selected != 2
		src.disabled = not nu or src_games.is_empty()
		var by_pw: bool = srv and (not nu or src.selected == 0)
		user.editable = by_pw
		pw.editable = by_pw
		# 0.53: PlanetsCentral wants the path of the game on the server (c2connect.pl rst PATH PLAYER)
		hid.placeholder_text = L.t("z. B. 541612 (aus der Adresszeile)", "e.g. 541612 (from the address bar)") if nu else (L.t("Pfad auf dem Server, z. B. u/name/games/1-spiel", "path on the server, e.g. u/name/games/1-game") if srv else "")
	src.item_selected.connect(upd)
	host.item_selected.connect(upd)
	upd.call()
	hid.text_changed.connect(func(t): if dir.text == "" or dir.text.begins_with("NU"): dir.text = "NU" + t.strip_edges())
	d.ok_button_text = L.t("Anlegen", "Create")
	d.add_cancel_button(L.t("Abbrechen", "Cancel"))
	d.confirmed.connect(func():
		if dir.text.strip_edges() == "":
			return
		var hosts := ["NU", "PCC", "FILE"]
		Suite.add_game({"dir": dir.text.strip_edges(), "title": title.text.strip_edges() if title.text.strip_edges() != "" else dir.text.strip_edges(),
			"host": hosts[host.selected], "hostid": hid.text.strip_edges(), "player": int(pl.value),
			"inbox": inbox.text.strip_edges(), "rst_file": rst.text.strip_edges(), "outbox": outbox.text.strip_edges()})
		var u := user.text.strip_edges()
		var p := pw.text
		var from := src.selected
		var h: String = hosts[host.selected]
		d.queue_free()
		sel = Suite.games.size() - 1
		_build()
		log_add(L.t("Spiel angelegt.", "Game created."), C_OK)
		var ng: Dictionary = Suite.games[sel]
		if h == "NU" and from > 0 and _copy_access(src_games[from - 1], ng):
			log_add(L.t("Zugang aus „%s“ übernommen. Als Nächstes: „1 · Zug holen“.", "Access of “%s” taken over. Next: “1 · Fetch turn”.") % src_games[from - 1]["title"], C_OK)
		elif h != "FILE" and u != "" and p != "":
			_set_busy(true, "…")
			var ok: bool = await _do_login(ng, u, p)		# 0.53
			log_add(L.t("Angemeldet. Als Nächstes: „1 · Zug holen“.", "Logged in. Next: “1 · Fetch turn”.") if ok else L.t("Anmeldung fehlgeschlagen – „An-/Ummelden“.", "Login failed – “Log in / switch account”."), C_OK if ok else C_RED)
			_set_busy(false)
		elif h != "FILE":
			log_add(L.t("Noch kein Zugang – „An-/Ummelden“.", "No access yet – “Log in / switch account”."), C_GOLD)
		_show_game())
	d.popup_centered()


# 0.52: archive (final ZIP to OldGamesDir or <games>/old games, folder deleted),
# delete (asked twice), only off the list, or cancel
func _remove_dialog(g: Dictionary) -> void:
	var dir := Suite.game_path(g).simplify_path()
	var games := Suite.abs_path(Suite.games_dir).simplify_path()
	var inside := dir.begins_with(games + "/") and dir.length() > games.length() + 1
	var shared := false
	for og in Suite.games:
		if og["n"] != g["n"] and Suite.game_path(og).simplify_path() == dir:
			shared = true
	var there := DirAccess.dir_exists_absolute(dir)
	var may_delete := there and inside and not shared
	var old := _old_dir()
	var d := AcceptDialog.new()
	d.theme = theme
	d.title = L.t("Aus der Liste nehmen", "Remove from list")
	var txt := L.t("„%s“ aus der Liste nehmen?\n\n", "Remove “%s” from the list?\n\n") % g["title"]
	if may_delete:
		txt += L.t("Archivieren: ZIP nach %s, dann den Spielordner löschen.\nLöschen: den Spielordner ohne Sicherung löschen.\n", "Archive: a ZIP to %s, then the game folder is deleted.\nDelete: the game folder is deleted without a backup.\n") % old
	elif there:
		txt += L.t("Der Ordner wird noch von einem anderen Spiel benutzt oder liegt nicht im Spieleordner – er bleibt.\n", "The folder is used by another game or is not inside the games folder – it stays.\n")
	txt += L.t("Nur aus der Liste: alle Dateien bleiben.", "Only off the list: all files stay.")
	d.dialog_text = txt
	d.ok_button_text = L.t("Abbrechen", "Cancel")
	if may_delete:
		d.add_button(L.t("Archivieren", "Archive"), false, "archive")
		d.add_button(L.t("Löschen", "Delete"), false, "delete")
	d.add_button(L.t("Nur aus der Liste", "Only off the list"), false, "list")
	add_child(d)
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	d.custom_action.connect(func(a: StringName):
		d.queue_free()
		if a == "list":
			_take_off_list(g)
			log_add(L.t("Aus der Liste genommen – die Dateien liegen weiter in %s", "Taken off the list – the files stay in %s") % dir, C_OK)
		elif a == "archive":
			var zn := old.path_join(dir.get_file() + "-" + Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-") + ".zip")
			var err := _zip_tree(dir, zn)
			if err != "":
				log_add(err + L.t(" – nichts gelöscht.", " – nothing deleted."), C_RED)
				return
			_take_off_list(g)
			_delete_tree(dir)
			log_add(L.t("Archiviert nach %s, Spielordner gelöscht.", "Archived to %s, game folder deleted.") % zn, C_OK)
		elif a == "delete":
			var c := ConfirmationDialog.new()
			c.theme = theme
			c.title = L.t("Löschen", "Delete")
			c.dialog_text = L.t("„%s“ wirklich löschen – ohne Sicherung?\nDas lässt sich nicht rückgängig machen.", "Really delete “%s” – without a backup?\nThis cannot be undone.") % g["title"]
			c.ok_button_text = L.t("Löschen", "Delete")
			c.cancel_button_text = L.t("Abbrechen", "Cancel")
			add_child(c)
			c.confirmed.connect(func():
				c.queue_free()
				_take_off_list(g)
				_delete_tree(dir)
				log_add(L.t("Aus der Liste genommen und gelöscht.", "Taken off the list and deleted."), C_OK))
			c.canceled.connect(c.queue_free)
			c.popup_centered())
	d.popup_centered()


func _old_dir() -> String:
	if Suite.old_games_dir != "":
		return Suite.abs_path(Suite.old_games_dir)
	return Suite.abs_path(Suite.games_dir).path_join("old games")


func _take_off_list(g: Dictionary) -> void:
	var n: int = g["n"]
	var cnt := Suite.ini.get_int("Global", "Count", 0)
	Suite.ini.remove_section("Game%d" % n)
	for k in range(n + 1, cnt + 1):
		Suite.ini.rename_section("Game%d" % k, "Game%d" % (k - 1))
	Suite.ini.save()
	Suite.ini.put("Global", "Count", str(cnt - 1))
	Suite.reload()
	sel = 0
	_build()


## all files below dir into one ZIP (the login files only with BackupKeyFiles=1); "" = done
func _zip_tree(dir: String, zn: String) -> String:
	DirAccess.make_dir_recursive_absolute(zn.get_base_dir())
	var z := ZIPPacker.new()
	if z.open(zn) != OK:
		return L.t("FEHLER: ZIP nicht möglich: ", "ERROR: cannot write the ZIP: ") + zn
	var stack := [""]
	while not stack.is_empty():
		var rel: String = stack.pop_back()
		var da := DirAccess.open(dir.path_join(rel))
		if da == null:
			continue
		for sub in da.get_directories():
			stack.append(rel.path_join(sub) if rel != "" else sub)
		for name in da.get_files():
			if not Suite.backup_key_files and name.to_lower() in ["c2nu.ini", "c2nu.bak", "c2connect.ini"]:
				continue
			var rp: String = rel.path_join(name) if rel != "" else name
			z.start_file(rp)
			z.write_file(FileAccess.get_file_as_bytes(dir.path_join(rp)))
			z.close_file()
	z.close()
	if not FileAccess.file_exists(zn):
		return L.t("FEHLER: ZIP fehlt: ", "ERROR: ZIP missing: ") + zn
	return ""


func _delete_tree(dir: String) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	for sub in da.get_directories():
		_delete_tree(dir.path_join(sub))
	for name in da.get_files():
		DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)


## 0.52: the access key belongs to the planets.nu account - user, apikey and cookies from one game into another
func _copy_access(from_g: Dictionary, to_g: Dictionary) -> bool:
	var src := Suite.game_path(from_g).path_join("c2nu.ini")
	if not FileAccess.file_exists(src):
		return false
	var keep := PackedStringArray()
	for line in FileAccess.get_file_as_string(src).split("\n"):
		var l := line.strip_edges()
		if l.begins_with("user=") or l.begins_with("apikey=") or l.begins_with("cookie_"):
			keep.append(l)
	if keep.is_empty():
		return false
	var dst_dir := Suite.game_path(to_g)
	DirAccess.make_dir_recursive_absolute(dst_dir)
	# 0.53: switching the account of a game: its other lines stay, only the access is replaced
	var dst := dst_dir.path_join("c2nu.ini")
	if FileAccess.file_exists(dst):
		var other := PackedStringArray()
		for line in FileAccess.get_file_as_string(dst).split("\n"):
			var l := line.strip_edges()
			if l != "" and not (l.begins_with("user=") or l.begins_with("apikey=") or l.begins_with("cookie_")):
				other.append(l)
		other.append_array(keep)
		keep = other
	var f := FileAccess.open(dst, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("\n".join(keep) + "\n")
	f.close()
	return true


## 0.55: a menu right below its button (above it when the window has no room below)
func _popup_below(m: PopupMenu, b) -> void:
	if b == null or not is_instance_valid(b):
		m.popup_centered()
		return
	m.reset_size()
	var r: Rect2 = b.get_global_rect()
	var sz := m.get_contents_minimum_size()
	var win := get_viewport().get_visible_rect().size
	var y := r.position.y + r.size.y + 2
	if y + sz.y > win.y:
		y = r.position.y - sz.y - 2
	var x := clampf(r.position.x, 0, max(0.0, win.x - sz.x))
	m.popup(Rect2i(Vector2i(int(x), int(y)), Vector2i(int(max(sz.x, r.size.x)), int(sz.y))))


func _vpa_settings_menu(g: Dictionary) -> void:
	var m := PopupMenu.new()
	m.theme = theme
	var vdir := Suite.abs_path(Suite.vpa64).get_base_dir()
	var files := [[vdir.path_join("VPA64.INI"), "VPA64.INI.cat", L.t("VPA64.INI – für alle Spiele", "VPA64.INI – for all games")],
		[Suite.game_path(g).path_join("VPA64ADDON.INI"), "VPA64ADDON.INI.cat", L.t("VPA64ADDON.INI – Zusätze dieses Spiels", "VPA64ADDON.INI – add-ons of this game")],
		[Suite.game_path(g).path_join("VPA64CM%d.INI" % g["player"]), "VPA64CM.INI.cat", L.t("Liste der häufigen Fehler (Umschalt-F11)", "list of common mistakes (Shift-F11)")]]
	m.add_separator(L.t("Welche Einstellungen?", "Which settings?"))	# 0.55
	for i in files.size():
		m.add_item(files[i][2], i)
	add_child(m)
	m.id_pressed.connect(func(id):
		var f: Array = files[id]
		# 0.56: a missing file is no longer refused with "VPA64 creates it on its
		# first start" (wrong: VPA64 writes it only when saved in VPA64); the
		# editor shows the defaults and creates the file when saving
		_open_settings(f[0], f[1], "")
		m.queue_free())
	_popup_below(m, extra_btn.get("vpa_settings", null))


# 0.53: the collection of help files - Alt-F1 of VPA moved into the suite.
# VPA64SUITE.INI [Helps] Count / Help1=Title|Target ...; [Global] HelpViewer
func _helps_menu() -> void:
	var list: Array = Suite.helps()
	var m := PopupMenu.new()
	m.theme = theme
	m.add_item(L.t("Tipps und Tricks", "Tips and tricks"), 1003)		# 0.57: always there
	m.add_separator()
	for i in list.size():
		m.add_item(list[i]["title"], i)
	if list.is_empty():
		m.add_item(L.t("(noch keine Hilfen eingetragen)", "(no help files yet)"), 999)
		m.set_item_disabled(m.get_item_index(999), true)
	m.add_separator()
	m.add_item(L.t("Hilfe hinzufügen …", "Add a help file …"), 1000)
	m.add_item(L.t("Hilfen bearbeiten …", "Edit help files …"), 1001)
	m.add_item(L.t("Hilfen im Texteditor …", "Help files in the text editor …"), 1002)
	add_child(m)
	m.id_pressed.connect(func(id):
		m.queue_free()
		if id == 1000:
			_edit_helps_dialog(true)
		elif id == 1001:
			_edit_helps_dialog(false)
		elif id == 1002:
			Suite.save_helps(list)			# 0.57: the lines must be in the file to be edited there
			OS.create_process(Suite.exe_path(Suite.editor), PackedStringArray([win(Suite.ini_path())]))
		elif id == 1003:
			_open_md("TIPPS.md", "TIPS.md")
		elif id >= 0 and id < list.size():
			_open_help(list[id]))
	m.close_requested.connect(m.queue_free)
	_popup_below(m, helps_btn)		# 0.55


func _open_help(h: Dictionary) -> void:
	var target: String = Suite.help_target(h["path"])
	var web: bool = target.find("://") > 0
	if not web and not FileAccess.file_exists(target) and not DirAccess.dir_exists_absolute(target):
		log_add(L.t("Hilfe „%s“: %s nicht gefunden.", "Help “%s”: %s not found.") % [h["title"], win(target)], C_RED)
		return
	var viewer := Suite.help_viewer.strip_edges()
	if web or viewer == "":			# 0.57: a web address always in the browser
		if OS.shell_open(target if web else win(target)) != OK:
			log_add(L.t("Hilfe „%s“ lässt sich nicht öffnen.", "Help “%s” cannot be opened.") % h["title"], C_RED)
			return
	elif OS.create_process(Suite.exe_path(viewer), PackedStringArray([win(target)])) < 0:
		log_add(L.t("HelpViewer „%s“ lässt sich nicht starten.", "HelpViewer “%s” cannot be started.") % viewer, C_RED)
		return
	log_add(L.t("Hilfe geöffnet: ", "Help opened: ") + h["title"], C_DIM)


## 0.57: the help files with two fields each: name and target (file or web
## address).  add = only one new entry, else the whole list.
func _edit_helps_dialog(add: bool) -> void:
	var list: Array = Suite.helps()
	var d := ConfirmationDialog.new()
	d.title = L.t("Hilfe hinzufügen", "Add a help file") if add else L.t("Hilfen bearbeiten", "Edit help files")
	d.theme = theme
	d.ok_button_text = L.t("Speichern", "Save")
	d.cancel_button_text = L.t("Abbrechen", "Cancel")
	d.dialog_hide_on_ok = false
	add_child(d)
	var v := VBoxContainer.new()
	d.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var h1 := _label(L.t("1. Name", "1. Name"), 0, C_DIM)
	h1.custom_minimum_size.x = 300
	head.add_child(h1)
	head.add_child(_label(L.t("2. Ziel (Datei oder Internetadresse)", "2. Target (file or web address)"), 0, C_DIM))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(900, 60 if add else mini(440, 50 * maxi(list.size(), 1) + 10))
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	var warn := _label("", 0, C_RED)
	v.add_child(warn)
	for h in ([{"title": "", "path": ""}] if add else list):
		_help_row(box, h, not add)
	d.canceled.connect(d.queue_free)
	d.confirmed.connect(func():
		var out: Array = list.duplicate() if add else []
		for row in box.get_children():
			if row.is_queued_for_deletion():
				continue
			var t: String = row.get_child(0).text.strip_edges()
			var p: String = Suite.help_store_target(row.get_child(1).text)
			if t == "" or p == "":
				warn.text = L.t("Bitte Name und Ziel ausfüllen.", "Please fill in name and target.")
				return
			out.append({"title": t, "path": p})
		if Suite.save_helps(out):
			log_add(L.t("Hilfen gespeichert.", "Help files saved."), C_OK)
		else:
			log_add(L.t("FEHLER: VPA64SUITE.INI kann nicht geschrieben werden.", "ERROR: VPA64SUITE.INI cannot be written."), C_RED)
		d.queue_free())
	d.popup_centered()
	if add:
		box.get_child(0).get_child(0).grab_focus()


## 0.57: one line of the dialog: name, target, file chooser, delete
func _help_row(box: VBoxContainer, h: Dictionary, can_delete: bool) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var name_edit := LineEdit.new()
	name_edit.text = h["title"]
	name_edit.custom_minimum_size.x = 300
	row.add_child(name_edit)
	var target := LineEdit.new()
	target.text = h["path"]
	target.placeholder_text = L.t("https://…  oder Datei", "https://…  or file")
	target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(target)
	var fb := _button("…", func(): _choose_help_file(row, target, name_edit))
	fb.tooltip_text = L.t("Datei wählen", "Choose a file")
	row.add_child(fb)
	if can_delete:
		var x := _button("×", row.queue_free)
		x.tooltip_text = L.t("Eintrag löschen", "Delete the entry")
		row.add_child(x)


func _choose_help_file(row: Control, target: LineEdit, name_edit: LineEdit) -> void:
	var fd := FileDialog.new()
	fd.theme = theme
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.title = L.t("Hilfedatei wählen", "Choose a help file")
	fd.current_dir = Suite.base_dir
	fd.min_size = Vector2i(820, 560)
	row.add_child(fd)
	fd.canceled.connect(fd.queue_free)
	fd.file_selected.connect(func(path: String):
		fd.queue_free()
		target.text = Suite.help_store_target(path)
		if name_edit.text.strip_edges() == "":
			name_edit.text = path.replace("\\", "/").get_file())
	fd.popup_centered()


# ================================================================ overlays

func _close_overlay() -> void:
	if overlay != null:
		overlay.queue_free()
		overlay = null


func _keep_font(size: int) -> void:
	Suite.gui_font = size
	Suite.ini.put("Global", "GuiFontSize", str(size))


func _open_guide() -> void:
	_open_md("LIESMICH.md", "README.md")


## 0.57: the guide or the tips page, German and English file next to the suite
func _open_md(de_name: String, en_name: String) -> void:
	var gs := load("res://scripts/guide_view.gd")
	if gs == null:
		return
	_close_overlay()
	overlay = gs.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	overlay.font_size = Suite.gui_font
	if overlay.has_signal("font_size_changed"):
		overlay.font_size_changed.connect(_keep_font)
	overlay.closed.connect(_close_overlay)
	var de := Suite.base_dir + de_name
	var en := Suite.base_dir + en_name
	if L.is_en():
		overlay.open(en, de)
	else:
		overlay.open(de, en)


func _open_settings(file: String, cat: String, section_filter: String) -> void:
	var es := load("res://scripts/settings_editor.gd")
	if es == null:
		return
	_close_overlay()
	overlay = es.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	overlay.font_size = Suite.gui_font
	if overlay.has_signal("font_size_changed"):
		overlay.font_size_changed.connect(_keep_font)
	overlay.closed.connect(func(_saved): _close_overlay(); Suite.reload(); theme = _make_theme(Suite.gui_font); _build())
	if overlay.has_signal("open_external"):
		overlay.open_external.connect(func(p): OS.create_process(Suite.exe_path(Suite.editor), PackedStringArray([win(p)])))
	overlay.open(file, Suite.base_dir + "help/" + cat, section_filter)


func _unhandled_input(ev: InputEvent) -> void:
	if overlay != null:
		return
	if ev is InputEventKey and ev.pressed and ev.ctrl_pressed:
		if ev.keycode == KEY_PLUS or ev.keycode == KEY_KP_ADD or ev.keycode == KEY_EQUAL:
			_zoom(1)
		elif ev.keycode == KEY_MINUS or ev.keycode == KEY_KP_SUBTRACT:
			_zoom(-1)
	elif ev is InputEventKey and ev.pressed and ev.keycode == KEY_F1:
		_open_guide()


func _zoom(d: int) -> void:
	var s := clampi(Suite.gui_font + d, 11, 40)
	if s == Suite.gui_font:
		return
	_keep_font(s)
	theme = _make_theme(s)
	_build()


# ---------------------------------------------------------------- 0.45
# messages of the players (VPA64CHAT.TXT, written by c2nu.pl when fetching and
# on every look at the server) and catching up on missing turns - both as in
# the console suite ([M] and [#])

var _msg_logged := {}


func _race_short(g: Dictionary, r: int) -> String:
	if r == 0:
		return "Host"
	var res := L.t("Spieler ", "Player ") + str(r)
	if r < 1 or r > 11:
		return res
	var f := FileAccess.open(Suite.game_path(g).path_join("RACE.NM"), FileAccess.READ)
	if f == null:
		return res
	f.seek(11 * 30 + (r - 1) * 20)
	var b := f.get_buffer(20)
	f.close()
	var t := ""
	for c in b:
		if c >= 32:
			t += char(c)
	t = t.strip_edges()
	return res if t == "" else "%s (%d)" % [t, r]


## the lines of VPA64CHAT.TXT: [id, turn, date, dir, race, text]
func _chat(g: Dictionary) -> Array:
	var fn := Suite.game_path(g).path_join("VPA64CHAT.TXT")
	var out := []
	if not FileAccess.file_exists(fn):
		return out
	for line in _cp437(FileAccess.get_file_as_bytes(fn)).split("\n"):
		var f := line.strip_edges(false, true).split("\t")
		if f.size() < 6:
			continue
		var txt := f[5]
		for j in range(6, f.size()):
			txt += " " + f[j]
		out.append([f[0], f[1], f[2], f[3], int(f[4]) if f[4].is_valid_int() else 0, txt])
	# 0.49: sent ones (VPA64CHAT.SNT, c2nu 0.4.38: "D<date time>" first) - unless the list has them
	var snt := Suite.game_path(g).path_join("VPA64CHAT.SNT")
	if FileAccess.file_exists(snt):
		var have := {}
		for m in out:
			if m[3] == "O":
				have[str(m[5]).strip_edges().substr(0, 40)] = true
		for line in _cp437(FileAccess.get_file_as_bytes(snt)).split("\n"):
			var f := line.strip_edges(false, true).split("\t")
			var date := ""
			if f.size() > 0 and f[0].begins_with("D"):
				date = f[0].substr(1)
				f.remove_at(0)
			if f.size() < 3:
				continue
			var txt := f[2]
			for j in range(3, f.size()):
				txt += " " + f[j]
			if have.has(txt.strip_edges().substr(0, 40)):
				continue
			out.append(["s", f[0], date, "O", int(f[1]) if f[1].is_valid_int() else 0, txt])
		out.sort_custom(func(a, b): return int(a[1]) < int(b[1]) if int(a[1]) != int(b[1]) else str(a[2]) < str(b[2]))
	return out


func _msg_is_new(m: Array, seen: int) -> bool:
	return m[0] != "" and m[0].substr(0, 1).is_valid_int() and int(m[0]) > seen


func _msg_head(g: Dictionary, m: Array) -> String:
	var h := ""
	if m[3] == "O":
		h = L.t("an ", "to ") + _race_short(g, m[4])
	elif m[3] == "P":
		h = _race_short(g, m[4]) + L.t(" an alle", " to all")
	else:
		h = L.t("Diplomatie", "Diplomacy") if m[0].begins_with("m") else _race_short(g, m[4])
	return L.t("Zug ", "Turn ") + m[1] + ("" if m[2] == "" else " " + m[2]) + "  " + h


## below, in the report: the new messages, short (they stay new until read)
func _log_new_messages(g: Dictionary) -> void:
	var seen := Suite.seen_msg(g)
	var first := true
	for m in _chat(g):
		if not _msg_is_new(m, seen) or m[3] == "O":
			continue
		if first:
			log_add(L.t("Neue Nachrichten in %s:", "New messages in %s:") % g["title"], C_GOLD)
			first = false
		var t: String = m[5]
		log_add("  " + _msg_head(g, m) + ": " + (t if t.length() <= 220 else t.substr(0, 220) + " …"))
	if not first:
		log_add(L.t("  (ganz: „Nachrichten lesen“)", "  (in full: “Read messages”)"), C_DIM)


func _messages_dialog(g: Dictionary) -> void:
	var msgs := _chat(g)
	var d := _dialog(L.t("Nachrichten – ", "Messages – ") + g["title"])
	d.min_size = Vector2i(900, 640)
	var v := VBoxContainer.new()
	d.add_child(v)
	var opt := OptionButton.new()
	opt.add_item(L.t("Neue und die letzten 15", "New ones and the last 15"))
	opt.add_item(L.t("Alle", "All"))
	opt.add_item(L.t("Alle ohne Diplomatie-Meldungen", "All without diplomacy notes"))
	v.add_child(opt)
	var rt := RichTextLabel.new()
	rt.selection_enabled = true
	rt.context_menu_enabled = true
	rt.focus_mode = Control.FOCUS_CLICK
	rt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rt.custom_minimum_size = Vector2(860, 540)
	rt.add_theme_font_override("normal_font", _mono())
	v.add_child(rt)
	var seen := Suite.seen_msg(g)
	var fill := func(mode: int) -> void:
		rt.clear()
		var shown := 0
		for i in msgs.size():
			var m: Array = msgs[i]
			var isnew := _msg_is_new(m, seen)
			if mode == 2 and m[0].begins_with("m"):
				continue
			if mode == 0 and not isnew and i < msgs.size() - 15:
				continue
			rt.push_color(C_GOLD if isnew else (Color("#7fc8ff") if m[3] == "O" else C_DIM))
			rt.add_text((L.t("NEU ", "NEW ") if isnew else "    ") + _msg_head(g, m) + "\n")
			rt.pop()
			rt.add_text("    " + m[5] + "\n\n")
			shown += 1
		if shown == 0:
			rt.add_text(L.t("Keine Nachrichten (VPA64CHAT.TXT entsteht beim Holen des Zugs).", "No messages (VPA64CHAT.TXT is made when the turn is fetched)."))
		rt.add_text(L.t("Antworten: in VPA64 mit Alt-D, dann Enter auf dem Spieler.", "To reply: in VPA64 press Alt-D, then Enter on the player."))
	opt.item_selected.connect(fill)
	fill.call(0)
	# everything shown is read now
	var mx := 0
	for m in msgs:
		if m[0] != "" and m[0].substr(0, 1).is_valid_int():
			mx = maxi(mx, int(m[0]))
	if mx > Suite.srv_msg.get(g["n"], 0):
		Suite.srv_msg[g["n"]] = mx
	Suite.mark_seen(g)
	d.confirmed.connect(d.queue_free)
	d.popup_centered()
	_show_game()


func _catchup_dialog(g: Dictionary) -> void:
	if g["host"] != "NU":
		log_add(L.t("Fehlende Züge nachholen geht nur bei planets.nu.", "Catching up on missing turns works only on planets.nu."), C_GOLD)
		return
	var t := Suite.local_turn(g)
	var cur: int = maxi(t, Suite.srv_turn.get(g["n"], 0))
	var d := ConfirmationDialog.new()
	d.title = L.t("Fehlende Züge nachholen", "Catch up on missing turns")
	d.theme = theme
	add_child(d)
	var v := VBoxContainer.new()
	d.add_child(v)
	var info := _label(L.t("Jeder Zug wird geholt und in VPA64 eingelesen, der älteste zuerst; zum Schluss der aktuelle.",
		"Each turn is fetched and read into VPA64, the oldest first; at the end the current one."))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x = 560
	v.add_child(info)
	if g["status"] in ["geaendert", "geaendert-fertig"]:
		var w := _label(L.t("ACHTUNG: Was in VPA64 seit dem letzten Hochladen geändert wurde, geht dabei verloren – erst hochladen.",
			"CAUTION: What was changed in VPA64 since the last upload is lost – upload first."), 0, C_RED)
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.custom_minimum_size.x = 560
		v.add_child(w)
	var h := HBoxContainer.new()
	v.add_child(h)
	h.add_child(_label(L.t("Erster fehlender Zug:", "First missing turn:")))
	var sa := SpinBox.new()
	sa.min_value = 1
	sa.max_value = maxi(cur, 1)
	sa.value = maxi(t - 1, 1)
	h.add_child(sa)
	h.add_child(_label(L.t("  bis Zug:", "  up to turn:")))
	var sb := SpinBox.new()
	sb.min_value = 1
	sb.max_value = maxi(cur, 1)
	sb.value = maxi(cur, 1)
	h.add_child(sb)
	d.ok_button_text = L.t("Nachholen", "Catch up")
	d.confirmed.connect(func(): d.queue_free(); _do_catchup(g, int(sa.value), int(sb.value), cur))
	d.canceled.connect(d.queue_free)
	d.popup_centered()


func _ask_yes(title: String, text: String, ok_text: String = "", cancel_text: String = "") -> bool:
	var d := ConfirmationDialog.new()
	d.title = title
	d.theme = theme
	d.dialog_text = text
	if ok_text != "":					# 0.56
		d.ok_button_text = ok_text
	if cancel_text != "":
		d.cancel_button_text = cancel_text
	add_child(d)
	var res := [false, false]                     # [yes, answered]
	d.confirmed.connect(func(): res[0] = true; res[1] = true)
	d.canceled.connect(func(): res[1] = true)
	d.close_requested.connect(func(): res[1] = true)
	d.popup_centered()
	while not res[1]:
		await get_tree().process_frame
	d.queue_free()
	return res[0]


func _do_catchup(g: Dictionary, a: int, b: int, cur: int) -> void:
	if b < a:
		log_add(L.t("Ungültiger Bereich.", "Invalid range."), C_RED)
		return
	_set_busy(true, L.t("Hole fehlende Züge …", "Catching up …"))
	var gd := Suite.game_path(g)
	var perl := Suite.exe_path(Suite.perl)
	var c2 := Suite.abs_path(Suite.c2nu)
	var vpa := Suite.abs_path(Suite.vpa64)
	var vdir := vpa.get_base_dir()
	log_add(Suite.backup(g, "-vor-nachholen"), C_DIM)
	var rc := 0
	var aborted := false
	for t in range(a, b + 1):
		log_add(L.t("--- Zug %d ---", "--- Turn %d ---") % t, C_GOLD)
		var args := [c2, "--dropmines=0", "unpack", g["hostid"]]
		if t != b:                               # as the console suite: the last one is the current turn
			args.append(str(t))
		rc = await run(gd, perl, args, L.t("Hole Zug %d …", "Fetching turn %d …") % t)
		if rc == 3:
			if not await _ask_yes(L.t("Anderer Zug", "Another turn"), L.t("planets.nu liefert Zug %d nicht, sondern einen anderen (meist den aktuellen).\nTrotzdem überschreiben und einlesen?", "planets.nu does not deliver turn %d but another one (usually the current one).\nOverwrite and read it in anyway?") % t):
				log_add(L.t("Abgebrochen, nichts überschrieben.", "Aborted, nothing overwritten."), C_GOLD)
				aborted = true
				break
			rc = await run(gd, perl, [c2, "--dropmines=0", "--anyturn", "unpack", g["hostid"], str(t)], L.t("Hole Zug %d …", "Fetching turn %d …") % t)
		log_add(Suite.backup(g, "-nachgeholt-" + str(t)), C_DIM)
		if rc != 0:
			log_add(L.t("Holen von Zug %d fehlgeschlagen (Code %d) – abgebrochen.", "Fetching turn %d failed (code %d) – aborted.") % [t, rc], C_RED)
			break
		rc = await run(vdir, vpa, [str(g["player"]), rel_path(vdir, gd)] + _split_opts(Suite.vpa_options) + ["/B"], L.t("VPA64 liest Zug %d ein …", "VPA64 reads turn %d …") % t)
		if rc != 0:
			log_add(L.t("VPA64 hat Zug %d nicht eingelesen (Code %d) – abgebrochen.", "VPA64 did not read turn %d (code %d) – aborted.") % [t, rc], C_RED)
			break
	if not aborted:
		if rc != 0:
			log_add(L.t("Den aktuellen Zug jetzt mit „1 · Zug holen“ holen, damit das Spielverzeichnis wieder stimmt.", "Now fetch the current turn with “1 · Fetch turn” so that the game folder is right again."), C_GOLD)
		else:
			Suite.set_status(g, "geholt")
			Suite.note_next_host(g)
			log_add(L.t("Fertig: Züge %d bis %d sind in VPA64.", "Done: turns %d to %d are in VPA64.") % [a, b], C_OK)
	_set_busy(false)
	_fill_list()
	_show_game()


## 0.48: VPA64CHAT.TXT is code page 437 (like everything VPA64 reads), not UTF-8
const CP437_HI := "ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■ "

func _cp437(b: PackedByteArray) -> String:
	var parts := PackedStringArray()
	for c in b:
		if c < 128:
			parts.append(char(c))
		else:
			parts.append(CP437_HI[c - 128])
	return "".join(parts)


## 0.49: new lines of VPA64CON.LOG into the report
func _con_tail(path: String, tail: Dictionary) -> void:
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var n := f.get_length()
	if n < int(tail["pos"]):
		tail["pos"] = 0
	if n > int(tail["pos"]):
		f.seek(int(tail["pos"]))
		var b := f.get_buffer(n - int(tail["pos"]))
		tail["pos"] = n
		var txt: String = str(tail["rest"]) + _cp437(b)
		var lines := txt.split("\n")
		tail["rest"] = lines[lines.size() - 1]
		for i in lines.size() - 1:
			var l := lines[i].strip_edges(false, true)
			if l.strip_edges() != "":
				log_add(l, C_DIM)
	f.close()


## 0.49: the player profiles are older than about a month - a hint (once per game and session)
var _prof_hint := {}

# 0.50: planets.nu says the game is over (VPA64NU.INI Status = 3, c2nu 0.4.39)
func _over_tag(g: Dictionary) -> String:
	var fn := Suite.game_path(g).path_join("VPA64NU.INI")
	if g.get("host", "") != "NU" or not FileAccess.file_exists(fn):
		return ""
	var st := 0
	var race := 0
	var winners := ""
	for line in FileAccess.get_file_as_string(fn).split("\n"):
		var l := line.strip_edges()
		if l.begins_with("Status ") or l.begins_with("Status="):
			st = int(l.get_slice("=", 1).strip_edges())
		elif l.begins_with("Race ") or l.begins_with("Race="):
			race = int(l.get_slice("=", 1).strip_edges())
		elif l.begins_with("Winners"):
			winners = "," + l.get_slice("=", 1).strip_edges().replace(" ", "") + ","
	if st != 3:
		return ""
	if race > 0 and winners.find("," + str(race) + ",") >= 0:
		return L.t("gewonnen!", "won!")
	return L.t("beendet", "finished")

const RACE_SHORT := ["", "FED", "LIZ", "BIRD", "KLIN", "PRIV", "BORG", "CRYS", "EMP", "ROBO", "REB", "COLO", "HORW"]

# 0.50: the race you play, at most 4 letters - NU: Race in VPA64NU.INI, else the player number
func _race_tag(g: Dictionary) -> String:
	var r := int(g.get("player", 0))
	var fn := Suite.game_path(g).path_join("VPA64NU.INI")
	if g.get("host", "") == "NU" and FileAccess.file_exists(fn):
		for line in FileAccess.get_file_as_string(fn).split("\n"):
			var l := line.strip_edges()
			if l.begins_with("Race ") or l.begins_with("Race="):
				r = int(l.get_slice("=", 1).strip_edges())
				break
	if r <= 0 or r >= RACE_SHORT.size():
		return ""
	return " (%s)" % RACE_SHORT[r]

func _profiles_hint(g: Dictionary) -> void:
	if g.is_empty() or g["host"] != "NU" or _prof_hint.has(g["n"]):
		return
	var fn := Suite.game_path(g).path_join("VPA64PLAYERS.INI")
	if not FileAccess.file_exists(fn):
		return
	var date := ""
	for line in FileAccess.get_file_as_string(fn).split("\n"):
		var l := line.strip_edges()
		if l.begins_with("Date"):
			date = l.get_slice("=", 1).strip_edges()
			break
	if date.length() < 10:
		return
	var then := Time.get_unix_time_from_datetime_string(date.substr(0, 10) + "T00:00:00")
	var days := int((Time.get_unix_time_from_system() - then) / 86400.0)
	_prof_hint[g["n"]] = true
	if days >= 30:
		log_add(L.t("Die Spielerprofile von %s sind %d Tage alt (Stand %s) – „Spielerprofile holen“ frischt sie auf.",
			"The player profiles of %s are %d days old (as of %s) – “Fetch player profiles” refreshes them.") % [g["title"], days, date.substr(0, 10)], C_GOLD)
