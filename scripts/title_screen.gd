class_name TitleScreen
extends Control
## The way in: the family asleep on the sofa, and how to play tonight.

const WAYS := ["together", "alone", "online"]

## One button for each Level.
var shifts: Array[Button] = []
var ways := {}
var family_button: Button
## The column that has to fit the screen.
var column: VBoxContainer
var pads_label: Label
var touch_button: Button
## Named after the language it switches to.
var language_button: Button

var _main: Node
var _font: Font


func setup(main: Node, choice: NightSetup) -> void:
	_main = main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = Hud.bolder(get_theme_default_font(), 600)
	_shade()
	column = VBoxContainer.new()
	column.custom_minimum_size.x = 380
	column.add_theme_constant_override("separation", 12)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = 56
	column.offset_right = 436
	var logo := _say(column, "Two Tired", 84, Hud.PAPER)
	logo.add_theme_font_override("font", Hud.bolder(get_theme_default_font(), 700))
	_say(column, "One newborn. Two cats. One nine to five." if choice.by_day() else "One newborn. Two cats. Eight hours until morning.", 16, Color("cfc4ee"))
	_gap(column, 2)
	_pick_shift(choice)
	_gap(column, 2)
	var lone := choice.is_lone()
	# Two people can't share one phone's buttons.
	var stuck := Touch.on and Controls.pads().is_empty()
	var together := func() -> void:
		var caption := "Share the keyboard or use gamepads"
		if lone:
			caption = "Needs two parents"
		elif stuck:
			caption = "Needs gamepads, or a keyboard with touch off"
		_way("together", "Two on this screen", caption, lone or stuck)
	if not stuck:
		together.call()
	_way("alone", "On my own", "Extra hard: nobody to take over" if lone else "Switch between both parents", false)
	if stuck:
		together.call()
	_way("online", "Online", "Needs two parents" if lone else "Each on your own device", lone)
	pads_label = _say(column, "", 15, Color("cfc4ee"))
	pads_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := GridContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	column.add_child(row)
	_small(row, "How to play", main._show_help)
	if OS.has_feature("web") or DisplayServer.is_touchscreen_available():
		touch_button = _small(row, "Touch: on" if Touch.on else "Touch: off", func() -> void:
			Touch.choose(not Touch.on)
			main._show_title()
			main._title.touch_button.grab_focus())
	if main.offers_fullscreen():
		_small(row, "Full screen", main.toggle_fullscreen)
	language_button = _small(row, "English" if Lang.is_portuguese() else "Português", func() -> void:
		Lang.switch()
		# The letters on the nursery wall change too.
		main.game.posing = false
		main._show_title()
		main._title.language_button.grab_focus())
	if not OS.has_feature("web"):
		_small(row, "Quit", get_tree().quit)
	row.columns = 2 if row.get_child_count() == 4 else row.get_child_count()
	_family(choice)
	var last: Button = ways.alone if ways.online.disabled else ways.online
	last.focus_neighbor_bottom = last.get_path_to(row.get_child(0))
	for button: Button in row.get_children().slice(0, row.columns):
		button.focus_neighbor_top = button.get_path_to(last)


## Night or day. The picture and the line above change with it.
func _pick_shift(choice: NightSetup) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	for level in Level.COUNT:
		var chosen := choice.level == level
		var button := _small(row, ["Night shift", "Day shift"][level], func() -> void:
			choice.level = level
			_main.game.posing = false
			_main._show_title()
			_main._title.shifts[level].grab_focus())
		if chosen:
			button.add_theme_stylebox_override("normal", _plate(Hud.PAPER))
			button.add_theme_stylebox_override("hover", _plate(Hud.PAPER))
			button.add_theme_color_override("font_color", Hud.INK)
		shifts.append(button)


func focus_way(way: String) -> void:
	var button: Button = ways[way]
	(ways.alone if button.disabled else button).grab_focus()


## Dark behind the words, clear over the family.
func _shade() -> void:
	var fade := Gradient.new()
	fade.colors = [Color("17152b"), Color(Color("17152b"), 0.97), Color(Color("17152b"), 0.0)]
	fade.offsets = [0.0, 0.33, 0.6]
	var paint := GradientTexture2D.new()
	paint.gradient = fade
	var shade := TextureRect.new()
	shade.texture = paint
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _way(key: String, title: String, caption: String, off: bool) -> void:
	var button := _card(column, title, caption, _main._go.bind(key))
	button.disabled = off
	if off:
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_stylebox_override("disabled", _plate(Color(Hud.PAPER, 0.16)))
		for label: Label in button.find_children("*", "Label", true, false):
			label.add_theme_color_override("font_color", Color("a79fc4"))
	ways[key] = button


## A button with a line of explanation under its name.
func _card(box: Container, title: String, caption: String, action: Callable) -> Button:
	var button: Button = _main._button(box, "", action)
	button.custom_minimum_size.y = 68
	button.add_theme_stylebox_override("normal", _plate(Hud.PAPER))
	_light_up(button)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -2)
	button.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = 22
	words.offset_right = -22
	_say(words, title, 23, Hud.INK).add_theme_font_override("font", _font)
	_say(words, caption, 15, Color("6b5f76"))
	return button


## Only one button is ever lit: the mouse moves the focus along.
func _light_up(button: Button) -> void:
	button.add_theme_stylebox_override("hover", button.get_theme_stylebox("normal"))
	button.add_theme_stylebox_override("focus", _plate(Color("f7cf5e")))
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())


func _small(row: Container, text: String, action: Callable) -> Button:
	var button: Button = _main._button(row, text, action)
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_stylebox_override("normal", _plate(Color(Hud.PAPER, 0.14)))
	button.add_theme_color_override("font_color", Hud.PAPER)
	_light_up(button)
	return button


func _plate(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(16)
	return style


## Sits under the family it changes.
func _family(choice: NightSetup) -> void:
	var names: Array[String] = []
	for i in choice.parents().size():
		names.append(choice.parent_name(i))
	names.append_array([choice.cat_name(0), choice.cat_name(1)])
	var corner := MarginContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.add_theme_constant_override("margin_right", 40)
	corner.add_theme_constant_override("margin_bottom", 36)
	family_button = _card(corner, "Our family", tr("%s and %s") % [", ".join(names.slice(0, -1)), names[-1]], _main._show_family)
	family_button.custom_minimum_size.x = 340
	for key: String in ways:
		ways[key].focus_neighbor_right = ways[key].get_path_to(family_button)
	for shift in shifts:
		shift.focus_neighbor_bottom = shift.get_path_to(column.get_child(shift.get_parent().get_index() + 2))
	family_button.focus_neighbor_left = family_button.get_path_to(ways.alone)


func _say(box: Container, text: String, font_size: int, color: Color) -> Label:
	var label: Label = _main._label(box, text, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = box != column
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if box != column else TextServer.OVERRUN_NO_TRIMMING
	return label


func _gap(box: Container, height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	box.add_child(gap)


func _process(_delta: float) -> void:
	queue_redraw()


## Everybody on the sofa is asleep.
func _draw() -> void:
	var game: Game = _main.game
	for p in game.parents:
		_snore(game, p.global_position + Vector3(0.1, 1.55, 0), p.index * 0.4)
	_snore(game, game.baby.global_position + Vector3(0, 0.4, 0), 0.7)


func _snore(game: Game, from: Vector3, shift: float) -> void:
	var spot := game.camera.unproject_position(from)
	for i in 3:
		var t := fmod(game.clock * 0.35 + shift + i * 0.33, 1.0)
		draw_string(_font, spot + Vector2(t * 34.0 + sin(t * 7.0) * 5.0, -t * 70.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 + t * 22), Color(1, 1, 1, sin(t * PI)))
