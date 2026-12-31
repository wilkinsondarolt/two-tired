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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Controls.register()
	Input.joy_connection_changed.connect(_on_pad_changed)
	sfx = Sfx.new()
	add_child(sfx)
	_layer = CanvasLayer.new()
	_layer.layer = 10
	add_child(_layer)
	_new_game()
	_show_title()
	for test: String in ["autoplay", "controls_test"]:
		if OS.get_cmdline_user_args().has("--" + test):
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
		var names := ["Sam", "Alex"]
		var now := Controls.parent_of(Controls.pads()[0])
		_pads_label.text = "The gamepad plays %s. Press Y to give it to %s." % [names[now], names[1 - now]]
	else:
		var first := Controls.parent_of(Controls.pads()[0])
		_pads_label.text = "Gamepad 1 plays %s, gamepad 2 plays %s. Press Y to swap." % (["Sam", "Alex"] if first == 0 else ["Alex", "Sam"])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		Controls.pad_in_use = false
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_Y and _pads_label and not choice.is_lone() and not choice.one_player:
			Controls.flipped = not Controls.flipped
			_refresh_pads()
		elif event.button_index == JOY_BUTTON_B and _paused:
			_resume()
			return
	if event.is_action_pressed("mute"):
		sfx.toggle_mute()
	elif event.is_action_pressed("pause") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		if _paused:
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


func play() -> void:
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
	_players = _choice(box, "Players", ["Two players", "One player, switching"], int(choice.one_player),
		func(i: int) -> void: choice.one_player = i == 1)
	_feeding = _choice(box, "Feeding", ["Formula", "Breastfeeding"], int(choice.breastfeeding),
		func(i: int) -> void: choice.breastfeeding = i == 1)
	_hint = _label(box, "", 16, Hud.INK)
	_hint.custom_minimum_size.y = 44
	_button(box, "Start the night", play).grab_focus()
	_controls(box)
	_pads_label = _label(box, "", 15, Hud.INK)
	_refresh_title()


## Greys out what the chosen family can't do and explains the choice.
func _refresh_title() -> void:
	for button in _players:
		button.disabled = choice.is_lone()
	_players[0].set_pressed_no_signal(not choice.is_lone() and not choice.one_player)
	_players[1].set_pressed_no_signal(choice.switches())
	_feeding[0].set_pressed_no_signal(not choice.breastfeeds())
	_feeding[1].set_pressed_no_signal(choice.breastfeeds())
	_feeding[1].disabled = not choice.can_breastfeed()
	var hint := "Formula: a few steps in the kitchen, and anyone can do it."
	if choice.breastfeeds():
		hint = "Breastfeeding: no bottles, but a mom has to sit down with the baby."
	var family := "Rest, hug, and don't both burn out at once."
	if choice.is_lone():
		family = "Extra hard: nobody to hug or take over, and a second burnout ends the night."
	_hint.text = hint + "\n" + family
	_refresh_pads()


func _choice(box: Container, title: String, options: Array, chosen: int, picked: Callable) -> Array[Button]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var label := _label(row, title, 17, Hud.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x = 76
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
		["Sam", "W A S D", "E or Space", "Q"],
		["Alex", "Arrows", "Enter", "Shift"],
		["Gamepad", "Stick", "A", "B, X or RB"],
	]
	for row: Array in rows:
		for i in row.size():
			var label := _label(grid, row[i], 16, Hud.MUTED if row == rows[0] else Hud.INK)
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label(box, "Tab, Y or LB switches parent in one-player mode.  Esc or Start pauses.  M mutes.", 15, Hud.MUTED)


class StarRow:
	extends Control

	var count := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 84)

	func _draw() -> void:
		for i in 3:
			Hud.star(self, Vector2(size.x * 0.5 + (i - 1) * 92, 44), 40 if i == 1 else 34, Color("f7cf5e") if i < count else Color("e3d6c1"))
