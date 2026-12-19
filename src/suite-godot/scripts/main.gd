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

var sel: int = 0                     ## index into Suite.games
var runner := Runner.new()
var checker := Runner.new()
var busy := false
var last_check_ms: int = -1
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


func _ready() -> void:
	theme = _make_theme(Suite.gui_font)
	get_window().title = "VPA64 Suite"
	get_window().min_size = Vector2i(900, 600)
	L.changed.connect(_build)
	_build()
	if Suite.first_start:
		_ask_language()


func _process(_d: float) -> void:
	if runner.running:
		progress.value = fmod(Time.get_ticks_msec() / 12.0, 100.0)
		status_label.text = status_label.get_meta("base", "") + "  " + str(runner.elapsed_s()) + " s"
	if Suite.auto_check_min > 0 and not checker.running and not busy and overlay == null:
		if last_check_ms < 0 or Time.get_ticks_msec() - last_check_ms > Suite.auto_check_min * 60000:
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
		if c != overlay:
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
	row1.add_child(_button(L.t("Jetzt fragen", "Ask now"), _check_all))
	var row2 := HBoxContainer.new()
	sv.add_child(row2)
	var sb := _button(L.t("Einstellungen", "Settings"), _open_settings.bind(Suite.ini_path(), "VPA64SUITE.INI.cat", ""))
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(sb)
	var hb := _button(L.t("Anleitung", "Guide"), _open_guide)
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(hb)
	sv.add_child(_button(L.t("Language: English", "Sprache: Deutsch"), _toggle_lang))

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
	sg.columns = 5
	sg.add_theme_constant_override("h_separation", 10)
	stv.add_child(sg)
	step_buttons.clear()
	for s in [["fetch", L.t("1 · Zug holen", "1 · Fetch turn")], ["opt", L.t("2 · Planeten optimieren", "2 · Optimise planets")],
			["play", L.t("3 · In VPA64 spielen", "3 · Play in VPA64")], ["upload", L.t("4 · Hochladen", "4 · Upload")],
			["ready", L.t("5 · Zug fertig melden", "5 · Mark turn done")]]:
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
	for e in [["login", L.t("Anmelden", "Log in")], ["backup", L.t("Sicherung jetzt", "Backup now")],
			["list", L.t("Spieleliste vom Server", "Server game list")], ["players", L.t("Spielerprofile holen", "Fetch player profiles")],
			["game_settings", L.t("Spiel-Einstellungen", "Game settings")], ["randmax", "randmax.ini"],
			["vpa_settings", L.t("VPA64-Einstellungen", "VPA64 settings")], ["folder", L.t("Ordner öffnen", "Open folder")],
			["remove", L.t("Aus der Liste nehmen", "Remove from list")]]:
		extra_box.add_child(_button(e[1], _act.bind(e[0])))

	var lp := PanelContainer.new()
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(lp)
	log_view = RichTextLabel.new()
	log_view.bbcode_enabled = true
	log_view.scroll_following = true
	log_view.selection_enabled = true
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
		b.text = "%s%s\n%s %s · %s %s · %s" % [g["title"], badge, g["host"], g["hostid"], L.t("Zug", "turn"), Suite.game_turn(g), Suite.status_text(g["status"])]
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
		hint = L.t("In VPA64 wurde seit dem letzten Hochladen etwas geändert – „4 · Hochladen“.", "Something changed in VPA64 since the last upload – “4 · Upload”.")
	elif g["host"] != "FILE" and not FileAccess.file_exists(Suite.game_path(g).path_join("c2nu.ini" if g["host"] == "NU" else "c2connect.ini")):
		hint = L.t("Noch nicht angemeldet – zuerst „Anmelden“.", "Not logged in yet – “Log in” first.")
	hint_label.text = hint


func _update_check_label() -> void:
	if check_label == null:
		return
	if last_check_ms < 0:
		check_label.text = L.t("planets.nu wird gleich gefragt …", "planets.nu will be asked shortly …") if Suite.auto_check_min > 0 else ""
	else:
		var t := Time.get_time_string_from_system().substr(0, 5)
		check_label.text = L.t("planets.nu zuletzt gefragt um ", "planets.nu last asked at ") + str(check_label.get_meta("at", t))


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
	runner.start(win(workdir), win(exe), a, hide_from, interactive)
	log_add(runner.shown_line, C_DIM)
	var res: Array = await runner.finished
	var code: int = res[0]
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
		"randmax":
			Suite.init_randmax_ini(g)
			_open_settings(Suite.game_path(g).path_join("randmax.ini"), "randmax.ini.cat", "")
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
	_set_busy(true, "…")
	match what:
		"fetch":
			await do_fetch(g)
		"opt":
			await do_optimise(g)
		"play":
			if await do_play(g):
				await do_upload(g)
		"upload":
			await do_upload(g)
		"ready":
			await do_ready(g)
		"all":
			if await do_fetch(g):
				if g["randmax"]:
					await do_optimise(g)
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
		if g["hostid"] != "":
			args += [g["hostid"], str(g["player"])]
		rc = await run(gd, Suite.exe_path(Suite.perl), args, label)
	else:
		var src := Suite.abs_path(g["inbox"]).path_join(g["rst_file"])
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


func _has_switch(opts: Array, ch: String) -> bool:
	for o in opts:
		if o.length() >= 2 and (o[0] == "-" or o[0] == "/") and o[1].to_lower() == ch:
			return true
	return false


func do_optimise(g: Dictionary) -> bool:
	if g["randgen"]:
		var rg := Suite.abs_path(Suite.randgen64)
		if not FileAccess.file_exists(rg):
			log_add(L.t("Randgen64 nicht gefunden – Randmax64 läuft ohne.", "Randgen64 not found – Randmax64 runs without it."), C_GOLD)
		else:
			var m := Suite.init_randmax_ini(g)
			if m != "":
				log_add(m)
			var opts := _split_opts(g["randgen_options"])
			if not _has_switch(opts, "s"):
				opts.append("-s5")
			var args := [Suite.game_path(g), "-p%d" % g["player"]] + opts
			var rc := await run(rg.get_base_dir(), rg, args, L.t("Randgen64 rechnet …", "Randgen64 is working …"))
			if rc != 0:
				log_add(L.t("Randgen64 fehlgeschlagen (Code %d) – Randmax64 wird nicht gestartet.", "Randgen64 failed (code %d) – Randmax64 is not started.") % rc, C_RED)
				return false
	var rm := Suite.abs_path(Suite.randmax64)
	var ropts := _split_opts(g["randmax_options"])
	if not _has_switch(ropts, "p"):
		ropts.insert(0, "-p%d" % g["player"])
	var rc2 := await run(rm.get_base_dir(), rm, ropts + [Suite.game_path(g)], L.t("Randmax64 setzt Steuern und Gebäude …", "Randmax64 sets taxes and structures …"))
	if rc2 != 0:
		log_add(L.t("FEHLER: Randmax64 hat abgebrochen (Code %d) – die Planeten wurden NICHT bearbeitet.", "ERROR: Randmax64 stopped (code %d) – the planets were NOT changed.") % rc2, C_RED)
		return false
	log_add(L.t("Planeten optimiert.", "Planets optimised."), C_OK)
	return true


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
	var rc := await run(vdir, vpa, args, L.t("VPA64 läuft – nach dem Beenden wird hochgeladen …", "VPA64 is running – the turn is uploaded when it ends …"), -1, true)
	if rc == Runner.QUICK_END:
		log_add(L.t("VPA64 hat sich gleich wieder beendet – der Grund stand im VPA64-Fenster. Es wird nicht hochgeladen.", "VPA64 ended right away – the reason was shown in the VPA64 window. Nothing is uploaded."), C_GOLD)
		return false
	if rc != 0:
		log_add(L.t("VPA64 wurde mit Code %d beendet.", "VPA64 ended with code %d.") % rc, C_RED)
		return false
	Suite.set_status(g, "geaendert-fertig" if Suite.was_ready(g) else "geaendert")
	return true


func do_upload(g: Dictionary) -> bool:
	var gd := Suite.game_path(g)
	var rc := 0
	var label := L.t("Lade den Zug hoch …", "Uploading the turn …")
	if g["host"] == "NU":
		rc = await run(gd, Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2nu), "maketurn"], label)
	elif g["host"] == "PCC":
		rc = await run(gd, Suite.exe_path(Suite.perl), [Suite.abs_path(Suite.c2connect), "trn", str(g["player"])], label)
	else:
		var trn := gd.path_join("PLAYER%d.TRN" % g["player"])
		var dst := Suite.abs_path(g["outbox"]).path_join("player%d.trn" % g["player"])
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
			log_add(L.t("Hochgeladen, aber das Fertigmelden ging nicht – „5 · Zug fertig melden“.", "Uploaded, but marking done failed – “5 · Mark turn done”."), C_GOLD)
	else:
		Suite.set_status(g, "gespielt")
		log_add(L.t("Hochgeladen. Wenn alles passt: „5 · Zug fertig melden“.", "Uploaded. When all is right: “5 · Mark turn done”."), C_OK)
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

func _check_all() -> void:
	if checker.running:
		return
	last_check_ms = Time.get_ticks_msec()
	var news := false
	for g in Suite.games:
		if g["host"] != "NU" or g["hostid"] == "":
			continue
		var gd := Suite.game_path(g)
		if not FileAccess.file_exists(gd.path_join("c2nu.ini")):
			continue
		check_label.text = L.t("Frage planets.nu nach %s …", "Asking planets.nu about %s …") % g["title"]
		var perl := Suite.exe_path(Suite.perl)
		checker.start(win(gd), win(perl), PackedStringArray([win(Suite.abs_path(Suite.c2nu)), "info", g["hostid"], "--brief"]))
		var r: Array = await checker.finished
		if r[0] == 0:
			for line in str(r[1]).split("\n"):
				line = line.strip_edges()
				if line.begins_with("info.turn="):
					var t := int(line.substr(10))
					if t > Suite.srv_turn.get(g["n"], 0) and t > Suite.local_turn(g):
						news = true
					Suite.srv_turn[g["n"]] = t
				elif line.begins_with("info.timetohost="):
					Suite.srv_text[g["n"]] = line.substr(16)
		checker.start(win(gd), win(perl), PackedStringArray([win(Suite.abs_path(Suite.c2nu)), "activity"]))
		r = await checker.finished
		if r[0] == 0:
			for line in str(r[1]).split("\n"):
				line = line.strip_edges()
				if line.begins_with("activity.maxid="):
					var m := int(line.substr(15))
					if m > Suite.srv_msg.get(g["n"], 0) and m > Suite.seen_msg(g) and Suite.seen_msg(g) > 0:
						news = true
					Suite.srv_msg[g["n"]] = m
			if Suite.srv_msg.get(g["n"], 0) > 0 and not FileAccess.file_exists(Suite.seen_file(g)):
				Suite.mark_seen(g)
	check_label.set_meta("at", Time.get_time_string_from_system().substr(0, 5))
	_update_check_label()
	if news:
		DisplayServer.window_request_attention()
	_fill_list()
	_show_game()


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


func _login_dialog(g: Dictionary) -> void:
	if g["host"] == "FILE":
		log_add(L.t("Dieses Spiel hat keinen Server.", "This game has no server."), C_GOLD)
		return
	var d := _dialog(L.t("Anmelden bei ", "Log in to ") + ("planets.nu" if g["host"] == "NU" else "PlanetsCentral"))
	var v := VBoxContainer.new()
	d.add_child(v)
	var info := _label(L.t("Benutzername und Passwort gehen nur an c2nu.pl; die Suite speichert sie nicht.\nIm Spielordner bleibt nur ein Zugangsschlüssel.",
		"User name and password go to c2nu.pl only; the suite does not store them.\nOnly an access key stays in the game folder."), 0, C_DIM)
	v.add_child(info)
	var user := LineEdit.new()
	user.placeholder_text = L.t("Benutzername", "User name")
	v.add_child(user)
	var pw := LineEdit.new()
	pw.secret = true
	pw.placeholder_text = L.t("Passwort", "Password")
	v.add_child(pw)
	d.ok_button_text = L.t("Anmelden", "Log in")
	d.add_cancel_button(L.t("Abbrechen", "Cancel"))
	d.register_text_enter(pw)
	d.confirmed.connect(func():
		var u := user.text.strip_edges()
		var p := pw.text
		d.queue_free()
		if u == "" or p == "":
			return
		_set_busy(true, "…")
		DirAccess.make_dir_recursive_absolute(Suite.game_path(g))
		var rc := await run(Suite.game_path(g), Suite.exe_path(Suite.perl), [perl_script(g), "login", u, p], L.t("Melde an …", "Logging in …"), 3)
		log_add(L.t("Angemeldet.", "Logged in.") if rc == 0 else L.t("Anmeldung fehlgeschlagen (Code %d).", "Login failed (code %d).") % rc, C_OK if rc == 0 else C_RED)
		_set_busy(false))
	d.popup_centered()
	user.grab_focus()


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
	var rm := CheckBox.new()
	rm.text = L.t("Planeten vor dem Spielen optimieren (Randmax64)", "Optimise planets before playing (Randmax64)")
	add.call("randmax", "", rm)
	var inbox := LineEdit.new()
	add.call("inbox", L.t("Nur Dateien: Eingangsordner", "Files only: inbox folder"), inbox)
	var rst := LineEdit.new()
	rst.placeholder_text = "player1.rst"
	add.call("rst", L.t("Nur Dateien: RST-Datei", "Files only: RST file"), rst)
	var outbox := LineEdit.new()
	add.call("outbox", L.t("Nur Dateien: Ausgangsordner", "Files only: outbox folder"), outbox)
	hid.text_changed.connect(func(t): if dir.text == "" or dir.text.begins_with("NU"): dir.text = "NU" + t.strip_edges())
	d.ok_button_text = L.t("Anlegen", "Create")
	d.add_cancel_button(L.t("Abbrechen", "Cancel"))
	d.confirmed.connect(func():
		if dir.text.strip_edges() == "":
			return
		var hosts := ["NU", "PCC", "FILE"]
		Suite.add_game({"dir": dir.text.strip_edges(), "title": title.text.strip_edges() if title.text.strip_edges() != "" else dir.text.strip_edges(),
			"host": hosts[host.selected], "hostid": hid.text.strip_edges(), "player": int(pl.value), "randmax": rm.button_pressed,
			"inbox": inbox.text.strip_edges(), "rst_file": rst.text.strip_edges(), "outbox": outbox.text.strip_edges()})
		d.queue_free()
		sel = Suite.games.size() - 1
		_build()
		log_add(L.t("Spiel angelegt. Als Nächstes: „Anmelden“, dann „1 · Zug holen“.", "Game created. Next: “Log in”, then “1 · Fetch turn”."), C_OK))
	d.popup_centered()


func _remove_dialog(g: Dictionary) -> void:
	var d := ConfirmationDialog.new()
	d.theme = theme
	d.title = L.t("Aus der Liste nehmen", "Remove from list")
	d.dialog_text = L.t("„%s“ aus der Liste nehmen?\nDer Spielordner und alle Dateien bleiben erhalten.", "Remove “%s” from the list?\nThe game folder and all files stay.") % g["title"]
	add_child(d)
	d.confirmed.connect(func():
		var n: int = g["n"]
		var cnt := Suite.ini.get_int("Global", "Count", 0)
		Suite.ini.remove_section("Game%d" % n)
		for k in range(n + 1, cnt + 1):
			Suite.ini.rename_section("Game%d" % k, "Game%d" % (k - 1))
		Suite.ini.save()
		Suite.ini.put("Global", "Count", str(cnt - 1))
		Suite.reload()
		sel = 0
		d.queue_free()
		_build())
	d.canceled.connect(d.queue_free)
	d.popup_centered()


func _vpa_settings_menu(g: Dictionary) -> void:
	var m := PopupMenu.new()
	m.theme = theme
	var vdir := Suite.abs_path(Suite.vpa64).get_base_dir()
	var files := [[vdir.path_join("VPA64.INI"), "VPA64.INI.cat", L.t("VPA64.INI – für alle Spiele", "VPA64.INI – for all games")],
		[Suite.game_path(g).path_join("VPA64ADDON.INI"), "VPA64ADDON.INI.cat", L.t("VPA64ADDON.INI – Zusätze dieses Spiels", "VPA64ADDON.INI – add-ons of this game")],
		[Suite.game_path(g).path_join("VPA64CM%d.INI" % g["player"]), "VPA64CM.INI.cat", L.t("Liste der häufigen Fehler (Umschalt-F11)", "list of common mistakes (Shift-F11)")]]
	for i in files.size():
		m.add_item(files[i][2], i)
	add_child(m)
	m.id_pressed.connect(func(id):
		var f: Array = files[id]
		if not FileAccess.file_exists(f[0]):
			log_add(L.t("%s gibt es noch nicht – VPA64 legt die Datei beim ersten Start an.", "%s does not exist yet – VPA64 creates it on its first start.") % f[0].get_file(), C_GOLD)
		else:
			_open_settings(f[0], f[1], "")
		m.queue_free())
	m.popup_centered()


# ================================================================ overlays

func _close_overlay() -> void:
	if overlay != null:
		overlay.queue_free()
		overlay = null


func _keep_font(size: int) -> void:
	Suite.gui_font = size
	Suite.ini.put("Global", "GuiFontSize", str(size))


func _open_guide() -> void:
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
	var de := Suite.base_dir + "LIESMICH.md"
	var en := Suite.base_dir + "README.md"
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
