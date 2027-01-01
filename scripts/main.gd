extends Node
## Title screen, pause and results around one Game.
##
## `-- --autoplay` and `-- --controls_test` run the scripts in tests/.

## Everything is drawn this much bigger when played with thumbs.
const TOUCH_SCALE := 1.35
## Seconds without news before the screen says who we are waiting for.
const SILENCE := 2.5

var game: Game
var sfx: Sfx
var online: Online
var choice := NightSetup.new()

var _layer: CanvasLayer
var _screen: Control
var _paused := false
var _hint: Label
var _pads_label: Label
var _players: Array[Button] = []
var _feeding: Array[Button] = []
var _name_fields: Array[LineEdit] = []
## The names in the controls table, which follow what is being typed.
var _key_owners: Array[Label] = []
var _looks_button: Button
var _looks: LooksScreen
var _start: Button
## Which online screen is up: "room", "join", "wait" or none.
var _lobby := ""
var _typed := ""
var _code_label: Label
var _mirror: Mirror
var _beat := 0
var _silence := 0.0
var _testing := false
var _asked_fullscreen := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Controls.register()
	Input.joy_connection_changed.connect(_on_pad_changed)
	sfx = Sfx.new()
	add_child(sfx)
	_layer = CanvasLayer.new()
	_layer.layer = 10
	add_child(_layer)
	online = Online.new()
	add_child(online)
	online.room_opened.connect(func(_code: String) -> void: _show_room())
	online.partner_joined.connect(_on_partner_joined)
	online.partner_left.connect(_on_partner_left)
	online.failed.connect(_on_line_failed)
	online.told.connect(_on_told)
	var thumbs := CanvasLayer.new()
	thumbs.layer = 20
	add_child(thumbs)
	var touch := Touch.new()
	touch.main = self
	thumbs.add_child(touch)
	Touch.detect()
	# Two people can't share a phone.
	choice.one_player = Touch.on
	var tests := ["autoplay", "controls_test"].filter(func(test: String) -> bool:
		return OS.get_cmdline_user_args().has("--" + test))
	_testing = not tests.is_empty()
	if not _testing:
		choice.load_family()
	_new_game()
	_show_title()
	for test: String in tests:
		if ResourceLoader.exists("res://tests/%s.gd" % test):
			var node: Node = load("res://tests/%s.gd" % test).new()
			node.main = self
			add_child(node)


func _physics_process(delta: float) -> void:
	if not game.running or _paused:
		return
	if not has_node("Autoplay"):
		Controls.read(game)
	if game.seat >= 0:
		_talk(delta)


## Losing a gamepad mid-night pauses, so nobody burns out over a flat battery.
func _on_pad_changed(pad: int, connected: bool) -> void:
	_refresh_pads()
	if connected:
		Controls.plugged(pad)
	elif Controls.unplugged(pad) and game.running and not _paused:
		_pause("Gamepad disconnected")


func _refresh_pads() -> void:
	if not _pads_label:
		return
	var count := Controls.pads().size()
	if count == 0:
		_pads_label.text = "Plug in or pair a gamepad any time."
	elif choice.is_lone() or choice.one_player or choice.online:
		_pads_label.text = "Gamepad ready."
	elif count == 1:
		var names := [choice.parent_name(0), choice.parent_name(1)]
		var now := Controls.parent_of(Controls.pads()[0])
		_pads_label.text = "The gamepad plays %s. Press Y to give it to %s." % [names[now], names[1 - now]]
	else:
		var first := Controls.parent_of(Controls.pads()[0])
		_pads_label.text = "Gamepad 1 plays %s, gamepad 2 plays %s. Press Y to swap." % [choice.parent_name(first), choice.parent_name(1 - first)]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		Controls.pad_in_use = false
		if _lobby == "join" and event.pressed and not event.echo:
			# Where the key is, as French keyboards need Shift for digits.
			var key: int = event.physical_keycode
			if key == KEY_BACKSPACE:
				_type("")
			elif key >= KEY_0 and key <= KEY_9:
				_type(str(key - KEY_0))
			elif key >= KEY_KP_0 and key <= KEY_KP_9:
				_type(str(key - KEY_KP_0))
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_Y and _pads_label and not choice.is_lone() and not choice.one_player and not choice.online:
			Controls.flipped = not Controls.flipped
			_refresh_pads()
		elif event.button_index == JOY_BUTTON_B and _looks:
			_leave_looks()
			return
		elif event.button_index == JOY_BUTTON_B and _lobby:
			_show_online()
			return
		elif event.button_index == JOY_BUTTON_B and _paused:
			_keep_going()
			return
	if event.is_action_pressed("mute"):
		sfx.toggle_mute()
	elif event.is_action_pressed("fullscreen"):
		_set_fullscreen(not _is_fullscreen())
	elif event.is_action_pressed("pause") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		if _looks:
			_leave_looks()
		elif _lobby:
			_show_online()
		elif _paused:
			_keep_going()
		elif game.running:
			_pause()


func _new_game(night := choice) -> void:
	if game:
		game.free()
	game = Game.new()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.setup(night, sfx)
	game.finished.connect(_show_results)
	add_child(game)


func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


func _set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func play() -> void:
	# A browser only goes full screen after a click or key press. Ask once, so
	# someone who left full screen isn't pulled back in.
	if OS.has_feature("web") and not _asked_fullscreen:
		_asked_fullscreen = true
		_set_fullscreen(true)
	if not _testing:
		choice.save_family()
	_resume()
	_new_game()
	Controls.start_night()
	if choice.plays_online() and online.together:
		_host_night()
	game.start()


## Start on the title: straight into the night, or first find each other.
func _begin() -> void:
	if choice.plays_online():
		_show_online()
	else:
		play()


func _host_night() -> void:
	game.seat_online(0, false)
	_mirror = Mirror.new(game)
	_mirror.listen()
	game.finished.connect(func(result: Dictionary) -> void:
		online.tell("over", [result, game.parents.map(func(p: Parent) -> Dictionary: return p.stats)]))
	_silence = 0.0
	online.tell("start", choice.packed())


func _join_night(night: NightSetup) -> void:
	_resume()
	_new_game(night)
	Controls.start_night()
	game.seat_online(1, true)
	_mirror = Mirror.new(game)
	_silence = 0.0
	game.start()


## Every few frames: the host sends how the night looks, the guest what they do.
func _talk(delta: float) -> void:
	_silence += delta
	game.hud.notice = "Waiting for %s" % _far_name() if _silence > SILENCE else ""
	_beat += 1
	if game.puppet:
		var me := game.mine()
		if me.tap_interact or _beat % 2 == 0:
			online.tell("hands", [me.moves, me.position, me.facing_angle(), me.move, me.tap_interact])
		return
	if _silence > SILENCE:
		game.far_hands = {}
	if _beat % 3 == 0:
		online.tell("moment", _mirror.pack())


func _far_name() -> String:
	return game.night_setup.parent_name(1 - game.seat) if game.seat >= 0 else game.night_setup.parent_name(1)


func _on_told(kind: String, data: Variant) -> void:
	_silence = 0.0
	match kind:
		"start" when not online.hosting and data is Dictionary:
			_join_night(NightSetup.unpacked(data))
		"moment" when game.puppet and game.running and data is Array:
			_mirror.apply(data)
		"hands" when game.seat == 0 and data is Array:
			_take_hands(data)
		"pause" when game.running and not _paused:
			_pause("%s paused" % _far_name(), false)
		"resume" when _paused:
			_resume()
		"over" when game.puppet and data is Array:
			_resume()
			game.stop()
			for i in game.parents.size():
				game.parents[i].stats = data[1][i]
			_show_results(data[0])


func _take_hands(data: Array) -> void:
	if data.size() != 5 or not (data[0] is int and data[1] is Vector3 and data[2] is float and data[3] is Vector2 and data[4] is bool):
		return
	if not (data[1].is_finite() and is_finite(data[2]) and data[3].is_finite()):
		return
	var p := game.parents[1]
	# Sent before the game moved them (out of bed, say): where they were is old.
	if data[0] == p.moves:
		p.far_spot = Vector3(data[1].x, 0, data[1].z)
		p.far_angle = data[2]
		if data[4] and p.state == Parent.State.FREE:
			p.jump_to_far()
	game.far_hands = {"move": data[3].limit_length(1.0), "use": data[4] or game.far_hands.get("use", false)}


## Also when a guest who dropped out comes back in the middle of a night.
func _on_partner_joined() -> void:
	if not online.hosting:
		_show_wait()
	elif game.running and _mirror:
		game.seat_online(0, false)
		game.parents[1].moves += 1
		_mirror.forget()
		online.tell("start", choice.packed())
		if _paused:
			online.tell("pause")
			_pause("%s is back" % _far_name(), false)
	elif _lobby:
		_show_room()


func _on_partner_left() -> void:
	if game.running and game.seat >= 0:
		var who := _far_name()
		game.play_alone()
		game.hud.notice = ""
		_pause("%s left" % who, false, "They can come back with code %s.\nUntil then you have both parents." % online.code)
	elif _lobby:
		_show_room()


func _on_line_failed(why: String) -> void:
	if game.running and game.seat == 0:
		game.play_alone()
		game.hud.notice = ""
		_pause("Connection lost", false, "You can finish the night with both parents.")
	elif game.puppet or _lobby:
		_resume()
		_new_game()
		_show_online(why)


func _pause(title := "Paused", tell := true, line := "The baby isn't.") -> void:
	if tell:
		online.tell("pause")
	_paused = true
	get_tree().paused = true
	sfx.crying(false)
	sfx.fighting(false)
	var box := _open(title, 480)
	_label(box, line, 18, Hud.MUTED)
	_button(box, "Keep going", _keep_going).grab_focus()
	if not game.puppet:
		_button(box, "Start the night over", play)
	_button(box, "Back to title", _to_title)
	_controls(box)


func _keep_going() -> void:
	online.tell("resume")
	_resume()


func _resume() -> void:
	_paused = false
	get_tree().paused = false
	Controls.hush()
	_close()


func _to_title() -> void:
	online.leave()
	_resume()
	_new_game()
	_show_title()


func _show_title() -> void:
	Controls.end_night()
	var box := _open("Two Tired", 700)
	_label(box, "One newborn. Two cats. Eight hours until morning.", 18, Hud.MUTED)
	var families := NightSetup.FAMILIES.map(func(family: Dictionary) -> String: return family.label)
	_choice(box, "Family", families, choice.family, func(i: int) -> void: choice.family = i)
	_name_row(box)
	_players = _choice(box, "Players", ["Two players", "One, switching", "Online"], 2 if choice.online else int(choice.one_player),
		func(i: int) -> void:
			choice.one_player = i == 1
			choice.online = i == 2)
	_feeding = _choice(box, "Feeding", ["Formula", "Both", "Breastfeeding"], choice.feeding,
		func(i: int) -> void: choice.feeding = i as NightSetup.Feeding)
	_hint = _label(box, "", 16, Hud.INK)
	_hint.custom_minimum_size.y = 44
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var start := _button(row, "Start the night", _begin)
	_start = start
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.grab_focus()
	# The nearest button below some of these would be Quit.
	for button in _feeding:
		button.focus_neighbor_bottom = button.get_path_to(start)
	if OS.has_feature("web") or DisplayServer.is_touchscreen_available():
		_button(row, "Touch: %s" % ("on" if Touch.on else "off"), func() -> void:
			Touch.choose(not Touch.on)
			_show_title()).custom_minimum_size.x = 120
	if not OS.has_feature("web"):
		_button(row, "Quit", get_tree().quit).custom_minimum_size.x = 100
	_controls(box)
	if not Touch.on:
		_pads_label = _label(box, "", 15, Hud.INK)
	_refresh_title()


func _show_online(problem := "") -> void:
	online.leave()
	var box := _open("Play online", 560)
	_label(box, "One of you makes a room, the other joins it with the code. The one with the room picks the family.", 17, Hud.MUTED)
	if problem:
		_label(box, problem, 17, Hud.RED)
	_button(box, "Make a room", func() -> void:
		online.host()
		_show_room()).grab_focus()
	_button(box, "Join a room", _show_join)
	_button(box, "Back", _to_title)


func _show_room() -> void:
	var box := _open("Your room", 560)
	_lobby = "room"
	if not online.code:
		_label(box, "Opening a room...", 18, Hud.MUTED)
	else:
		_label(box, " ".join(online.code.split("")), 64, Hud.INK)
		_label(box, "%s is here." % choice.parent_name(1) if online.together else "Give this code to the other player. They pick Online, then Join a room.", 17, Hud.MUTED)
	if online.together:
		_button(box, "Start the night", play).grab_focus()
	var back := _button(box, "Close the room", _show_online)
	if not online.together:
		back.grab_focus()


func _show_join() -> void:
	var box := _open("Join a room", 420)
	_lobby = "join"
	_typed = ""
	_code_label = _label(box, "", 50, Hud.INK)
	_type("")
	var pad := GridContainer.new()
	pad.columns = 3
	pad.add_theme_constant_override("h_separation", 6)
	pad.add_theme_constant_override("v_separation", 6)
	box.add_child(pad)
	for key: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Back", "0", "Delete"]:
		var press := func() -> void: _type(key)
		if key == "Back":
			press = _show_online
		elif key == "Delete":
			press = func() -> void: _type("")
		_button(pad, key, press).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(pad.get_child(4) as Button).grab_focus()


## Adds a digit to the room code, or takes one off. The last one joins.
func _type(digit: String) -> void:
	_typed = _typed + digit if digit else _typed.left(-1)
	_code_label.text = " ".join((_typed + "-----").left(Online.CODE_LENGTH).split(""))
	if _typed.length() == Online.CODE_LENGTH:
		online.join(_typed)
		_show_wait()


func _show_wait() -> void:
	var box := _open("You're in" if online.together else "Joining...", 560)
	_lobby = "wait"
	if online.together:
		_label(box, "The night starts when the other player is ready.", 18, Hud.MUTED)
	_button(box, "Leave", _show_online).grab_focus()


func _show_looks() -> void:
	var box := _open("Who's who", 980)
	_label(box, "Press a button to change it. The baby takes after the parents.", 17, Hud.MUTED)
	var looks := LooksScreen.new()
	box.add_child(looks)
	looks.setup(self, choice)
	_looks = looks
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for entry: Array in [["Done", _leave_looks], ["Surprise me", looks.surprise], ["The usual looks", looks.usual]]:
		_button(row, entry[0], entry[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	looks.focus_first()


## The house behind the title shows the new looks straight away.
func _leave_looks() -> void:
	if not _testing:
		choice.save_family()
	_new_game()
	_show_title()
	_looks_button.grab_focus()


## Greys out what the chosen family can't do and explains the choice.
func _refresh_title() -> void:
	for button in _players:
		button.disabled = choice.is_lone()
	_name_fields[1].visible = not choice.is_lone()
	_players[0].set_pressed_no_signal(not choice.is_lone() and not choice.one_player and not choice.online)
	_players[1].set_pressed_no_signal(choice.switches())
	_players[2].set_pressed_no_signal(choice.plays_online())
	_start.text = "Play online" if choice.plays_online() else "Start the night"
	var feeding := choice.feeding if choice.can_breastfeed() else NightSetup.Feeding.FORMULA
	for i in _feeding.size():
		_feeding[i].set_pressed_no_signal(i == feeding)
		_feeding[i].disabled = i != NightSetup.Feeding.FORMULA and not choice.can_breastfeed()
	var hint := "Formula: a few steps in the kitchen, and anyone can do it."
	if choice.breastfeeds():
		var who := range(choice.parents().size()).filter(choice.nurses).map(choice.parent_name)
		hint = "Breastfeeding: no bottles, but %s has to sit down with the baby."
		if choice.uses_bottles():
			hint = "Both: anyone can make a bottle, or %s can sit down and breastfeed."
		hint = hint % " or ".join(who)
	elif not choice.can_breastfeed():
		hint += " For breastfeeding, pick who can under Customize."
	var family := "Rest, hug, and don't both burn out at once."
	if choice.is_lone():
		family = "Extra hard: nobody to hug or take over, and a second burnout ends the night."
	elif choice.plays_online():
		family = "You are %s, and whoever joins your room is %s." % [choice.parent_name(0), choice.parent_name(1)]
	elif Touch.on and not choice.one_player and Controls.pads().is_empty():
		family = "Two players on one screen need a gamepad or keyboard. Or play online."
	_hint.text = hint + "\n" + family
	_refresh_key_owners()
	_refresh_pads()


## One field per parent and cat, framed in their own colour.
func _name_row(box: Container) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	_row_title(row, "Names")
	_name_fields.clear()
	for i in 2:
		_name_field(row, choice.parent_names, i, NightSetup.PARENT_NAMES[i], Looks.SHIRTS[choice.parent_look(i).shirt])
	for i in 2:
		_name_field(row, choice.cat_names, i, NightSetup.CAT_NAMES[i], Looks.FURS[choice.cat_look(i).fur])
	# Left and right stay in the row instead of jumping to a button below.
	_name_fields[0].focus_neighbor_left = ^"."
	_looks_button = _button(row, "Customize", _show_looks)
	_looks_button.custom_minimum_size = Vector2(100, 40)
	_looks_button.add_theme_font_size_override("font_size", 16)
	_looks_button.add_theme_stylebox_override("focus", _outline())


func _name_field(row: Container, names: Array[String], i: int, usual: String, color: Color) -> void:
	var field := LineEdit.new()
	field.text = names[i]
	field.placeholder_text = usual
	field.max_length = NightSetup.NAME_LENGTH
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.select_all_on_focus = true
	field.custom_minimum_size.y = 40
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_override("font", Hud.bolder(row.get_theme_default_font(), 550))
	field.add_theme_font_size_override("font_size", 16)
	field.add_theme_color_override("font_color", Hud.INK)
	field.add_theme_color_override("font_placeholder_color", Color("c9bfae"))
	field.add_theme_color_override("caret_color", Hud.INK)
	field.add_theme_color_override("font_selected_color", Hud.INK)
	field.add_theme_color_override("selection_color", Color("f7cf5e"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(14)
	style.set_border_width_all(3)
	style.border_color = color
	field.add_theme_stylebox_override("normal", style)
	field.add_theme_stylebox_override("focus", _outline())
	field.text_changed.connect(func(text: String) -> void:
		names[i] = text
		_refresh_title())
	row.add_child(field)
	_name_fields.append(field)


func _refresh_key_owners() -> void:
	if _key_owners.is_empty():
		return
	_key_owners[0].text = choice.parent_name(0)
	# A solo parent answers to both sets of keys.
	_key_owners[1].text = "or" if choice.is_lone() else choice.parent_name(1)


func _row_title(row: Container, title: String) -> void:
	var label := _label(row, title, 17, Hud.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x = 76


func _choice(box: Container, title: String, options: Array, chosen: int, picked: Callable) -> Array[Button]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	_row_title(row, title)
	var group := ButtonGroup.new()
	var buttons: Array[Button] = []
	for i in options.size():
		var button := _button(row, options[i], func() -> void:
			picked.call(i)
			_refresh_title())
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == chosen
		button.custom_minimum_size.y = 40
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_stylebox_override("focus", _outline())
		buttons.append(button)
	return buttons


func _outline() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.set_corner_radius_all(14)
	style.set_border_width_all(3)
	style.border_color = Hud.INK
	return style


func _show_results(result: Dictionary) -> void:
	var title := "You made it to morning"
	if result.collapsed:
		title = "You burned out" if choice.is_lone() else "You both burned out"
	var box := _open(title, 600)
	var row := StarRow.new()
	row.count = result.stars
	box.add_child(row)
	_label(box, "%d points" % result.score, 30, Hud.INK)
	if result.collapsed:
		_label(box, "Nap early, while the house is quiet." if choice.is_lone() else "Take turns resting, and hug when you pass each other.", 17, Hud.MUTED)
	elif result.stars < 3:
		_label(box, "%d points for the next star" % game.star_goals()[result.stars], 17, Hud.MUTED)
	for p in game.parents:
		_label(box, "%s: %d chores, %d cat fights stopped, %d burnouts" % [p.pname, p.stats.chores, p.stats.fights, p.stats.burnouts], 17, p.color.darkened(0.25))
	sfx.play("star" if result.stars > 0 else "burnout")
	# A player mashing the use key must not skip the results.
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(box) and not box.is_queued_for_deletion() and not game.running:
		if game.puppet:
			_label(box, "%s can start another night." % _far_name(), 17, Hud.MUTED)
		else:
			_button(box, "Play again", play).grab_focus()
		_button(box, "Back to title", _to_title)
		_fit()


## Bigger for thumbs, but never so big that a screen doesn't fit.
func _fit() -> void:
	var scaled := TOUCH_SCALE if Touch.on else 1.0
	if Touch.on and _screen:
		# Wrapped text only knows its height after a layout pass.
		await get_tree().process_frame
		await get_tree().process_frame
		if not _screen:
			return
		var need := (_screen.get_child(0).get_child(0) as Control).get_combined_minimum_size() + Vector2(20, 20)
		scaled = clampf(minf(720.0 / need.y, 1280.0 / need.x), 0.6, TOUCH_SCALE)
	get_window().content_scale_factor = scaled


## The first touch on a device we took for a computer.
func touch_changed() -> void:
	if game.running and not _paused:
		_fit()


func _open(title: String, width: float) -> VBoxContainer:
	_close()
	_screen = ColorRect.new()
	_screen.color = Color(0.09, 0.08, 0.17, 0.55)
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_screen)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	var style := StyleBoxFlat.new()
	style.bg_color = Hud.PAPER
	style.set_corner_radius_all(24)
	style.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	_label(box, title, 44, Hud.INK).add_theme_font_override("font", Hud.bolder(box.get_theme_default_font(), 650))
	_fit.call_deferred()
	return box


func _close() -> void:
	_looks = null
	_lobby = ""
	_pads_label = null
	_key_owners.clear()
	if _screen:
		_screen.queue_free()
		_screen = null
	_fit()


func _label(box: Container, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", Hud.bolder(box.get_theme_default_font(), 450))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	box.add_child(label)
	return label


func _button(box: Container, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", Hud.bolder(box.get_theme_default_font(), 550))
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 20)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = {"normal": Color("f0e4d0"), "hover": Color("f7cf5e"), "pressed": Color("e8b93c"), "focus": Color("f7cf5e"), "disabled": Color("f5eee2")}[state]
		style.set_corner_radius_all(14)
		button.add_theme_stylebox_override(state, style)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Hud.INK)
	button.add_theme_color_override("font_disabled_color", Color("c9bfae"))
	button.pressed.connect(action)
	box.add_child(button)
	return button


func _controls(box: Container) -> void:
	if Touch.on:
		_label(box, "Your left thumb walks. Tap Use once to start a job: it carries on until you move.", 15, Hud.MUTED)
		return
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	var rows := [
		["", "Move", "Use", "Dash"],
		["", "W A S D", "E or Space", "Q"],
		["", "Arrows", "Enter", "Shift"],
		["Gamepad", "Stick", "A", "B, X or RB"],
	]
	_key_owners.clear()
	for row: Array in rows:
		for i in row.size():
			var label := _label(grid, row[i], 16, Hud.MUTED if row == rows[0] else Hud.INK)
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			if i == 0 and row in [rows[1], rows[2]]:
				_key_owners.append(label)
	_refresh_key_owners()
	_label(box, "Tab, Y or LB switches parent.  Esc or Start pauses.  M mutes.  F11 full screen.", 15, Hud.MUTED)


class StarRow:
	extends Control

	var count := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 84)

	func _draw() -> void:
		for i in 3:
			Hud.star(self, Vector2(size.x * 0.5 + (i - 1) * 92, 44), 40 if i == 1 else 34, Color("f7cf5e") if i < count else Color("e3d6c1"))
