class_name LooksScreen
extends HBoxContainer
## One card per parent and cat: a live model and a button for each part.
## Pressing a button moves on to the next choice.

var choice: NightSetup

var _holders: Array[Node3D] = []
var _buttons: Array[Dictionary] = []


func setup(main: Node, p_choice: NightSetup) -> void:
	choice = p_choice
	add_theme_constant_override("separation", 14)
	for i in choice.parents().size():
		_card(main, i, false)
	for i in 2:
		_card(main, i, true)
	refresh()


func focus_first() -> void:
	_buttons[0].button.grab_focus()


func _card(main: Node, i: int, is_cat: bool) -> void:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 6)
	add_child(card)
	card.add_child(_preview(is_cat))
	main._label(card, choice.cat_name(i) if is_cat else choice.parent_name(i), 20, Hud.INK)
	for part: String in Looks.parts(is_cat):
		var button: Button = main._button(card, "", _next.bind(i, is_cat, part))
		button.custom_minimum_size.y = 38
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_stylebox_override("focus", main._outline())
		_buttons.append({"button": button, "i": i, "cat": is_cat, "part": part})


func _preview(is_cat: bool) -> Control:
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.custom_minimum_size.y = 164
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	frame.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color(0, 0, 0, 0)
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_energy = 0.5
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.15 if is_cat else 1.95
	view.add_child(camera)
	var middle := 0.36 if is_cat else 0.86
	camera.look_at_from_position(Vector3(0, middle + 1.0, 4), Vector3(0, middle, 0))
	var holder := Node3D.new()
	# The models only pose here; nothing in them may run without a game.
	holder.process_mode = Node.PROCESS_MODE_DISABLED
	holder.rotation.y = 0.75 if is_cat else 0.3
	view.add_child(holder)
	_holders.append(holder)
	return frame


func _look(i: int, is_cat: bool) -> Dictionary:
	return choice.cat_look(i) if is_cat else choice.parent_look(i)


func _next(i: int, is_cat: bool, part: String) -> void:
	var total: int = Looks.parts(is_cat)[part][1].size()
	var picked: int = (_look(i, is_cat)[part] + 1) % total
	# The shirt is how players tell the parents apart.
	if part == "shirt" and not choice.is_lone() and picked == choice.parent_look(1 - i).shirt:
		picked = (picked + 1) % total
	(choice.cat_looks if is_cat else choice.parent_looks)[i][part] = picked
	refresh()


func surprise() -> void:
	for entry in _buttons:
		# Who can breastfeed is no matter for chance.
		if entry.part == "nurses":
			continue
		for step in randi_range(1, Looks.parts(entry.cat)[entry.part][1].size()):
			_next(entry.i, entry.cat, entry.part)


func usual() -> void:
	for i in 2:
		for part: String in choice.parent_looks[i].keys():
			if part != "nurses":
				choice.parent_looks[i].erase(part)
	choice.cat_looks = [{}, {}]
	refresh()


func refresh() -> void:
	var lone := choice.parents().size()
	for n in _holders.size():
		for old in _holders[n].get_children():
			old.queue_free()
		if n < lone:
			var parent := Parent.new()
			_holders[n].add_child(parent)
			parent.build_model(choice.parent_look(n))
		else:
			var cat := Cat.new()
			_holders[n].add_child(cat)
			cat.build_model(choice.cat_look(n - lone))
	for entry in _buttons:
		var info: Array = Looks.parts(entry.cat)[entry.part]
		var picked: Variant = info[1][_look(entry.i, entry.cat)[entry.part]]
		var button: Button = entry.button
		if picked is String:
			button.text = "%s: %s" % [info[0], picked]
		else:
			button.text = info[0] if picked.a > 0.0 else "No " + info[0].to_lower()
			_paint(button, picked if picked.a > 0.0 else Color("f0e4d0"))


## Color choices fill their button with the color.
func _paint(button: Button, color: Color) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = color.lightened(0.12) if state == "hover" else color
		style.set_corner_radius_all(14)
		button.add_theme_stylebox_override(state, style)
	var ink := Hud.INK if color.get_luminance() > 0.5 else Color.WHITE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
