extends Node
## Title screen, pause and results around one Game.
##
## `-- --autoplay` and `-- --controls_test` run the scripts in tests/.

var game: Game
var sfx: Sfx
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


func _physics_process(_delta: float) -> void:
	if game.running and not _paused and not has_node("Autoplay"):
		Controls.read(game)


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
	elif choice.is_lone() or choice.one_player:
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
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_Y and _pads_label and not choice.is_lone() and not choice.one_player:
			Controls.flipped = not Controls.flipped
			_refresh_pads()
		elif event.button_index == JOY_BUTTON_B and _looks:
			_leave_looks()
			return
		elif event.button_index == JOY_BUTTON_B and _paused:
			_resume()
			return
	if event.is_action_pressed("mute"):
		sfx.toggle_mute()
	elif event.is_action_pressed("fullscreen"):
		_set_fullscreen(not _is_fullscreen())
	elif event.is_action_pressed("pause") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		if _looks:
			_leave_looks()
		elif _paused:
			_resume()
		elif game.running:
			_pause()


func _new_game() -> void:
	if game:
		game.free()
	game = Game.new()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.setup(choice, sfx)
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
	game.start()


func _pause(title := "Paused") -> void:
	_paused = true
	get_tree().paused = true
	sfx.crying(false)
	sfx.fighting(false)
	var box := _open(title, 480)
	_label(box, "The baby isn't.", 18, Hud.MUTED)
	_button(box, "Keep going", _resume).grab_focus()
	_button(box, "Start the night over", play)
	_button(box, "Back to title", _to_title)
	_controls(box)


func _resume() -> void:
	_paused = false
	get_tree().paused = false
	Controls.hush()
	_close()


func _to_title() -> void:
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
	_players = _choice(box, "Players", ["Two players", "One player, switching"], int(choice.one_player),
		func(i: int) -> void: choice.one_player = i == 1)
	_feeding = _choice(box, "Feeding", ["Formula", "Both", "Breastfeeding"], choice.feeding,
		func(i: int) -> void: choice.feeding = i as NightSetup.Feeding)
	_hint = _label(box, "", 16, Hud.INK)
	_hint.custom_minimum_size.y = 44
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var start := _button(row, "Start the night", play)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.grab_focus()
	# The nearest button below some of these would be Quit.
	for button in _feeding:
		button.focus_neighbor_bottom = button.get_path_to(start)
	if not OS.has_feature("web"):
		_button(row, "Quit", get_tree().quit).custom_minimum_size.x = 100
	_controls(box)
	_pads_label = _label(box, "", 15, Hud.INK)
	_refresh_title()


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
	_players[0].set_pressed_no_signal(not choice.is_lone() and not choice.one_player)
	_players[1].set_pressed_no_signal(choice.switches())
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
	if is_instance_valid(box) and not game.running:
		_button(box, "Play again", play).grab_focus()
		_button(box, "Back to title", _to_title)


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
	return box


func _close() -> void:
	_looks = null
	_pads_label = null
	if _screen:
		_screen.queue_free()
		_screen = null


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
