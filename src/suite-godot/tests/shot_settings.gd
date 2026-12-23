# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
extends SceneTree
## Screenshot of the settings editor:
##   Xvfb :92 -screen 0 1400x900x24 &
##   DISPLAY=:92 godot --path <project> --rendering-driver opengl3 --script res://tests/shot_settings.gd [-- file cat out.png index]

const PKG := "/home/claude/suite/pkg/VPA64-Suite-0.3/"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	OS.low_processor_usage_mode = false		# 0.56: the project saves energy; a screenshot needs frames
	var args := OS.get_cmdline_user_args()
	var fn := args[0] if args.size() > 0 else "/tmp/vpa_settings_test/VPA64.INI"
	var cat := args[1] if args.size() > 1 else PKG + "help/VPA64.INI.cat"
	var out := args[2] if args.size() > 2 else "/tmp/settings_shot.png"
	var pick := int(args[3]) if args.size() > 3 else 3
	root.size = Vector2i(1280, 800)
	var ed = load("res://scripts/settings_editor.gd").new()
	ed.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(ed)
	ed.open(fn, cat)
	if args.size() > 4:
		ed.font_size = int(args[4])
	var n := 0
	for i in ed.items.size():
		if ed.items[i].kind != 0:
			if n == pick:
				ed._select(i)
				if args.size() > 5 and args[5] == "change":
					ed.toggle(i)
					ed._show_control()
				break
			n += 1
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
