class_name LookScreen
extends HBoxContainer
## Dresses up one parent or cat: the model on the left, every choice for every
## part on the right.

signal changed

var _choice: NightSetup
var _main: Node
var _who := 0
var _is_cat := false
var _portrait: Portrait
## Part name to its buttons, in the order of the choices.
var buttons := {}


func setup(main: Node, choice: NightSetup, who: int, is_cat: bool) -> void:
	_main = main
	_choice = choice
	_who = who
	_is_cat = is_cat
	add_theme_constant_override("separation", 30)
	_portrait = Portrait.new()
	_portrait.custom_minimum_size.x = 250
	add_child(_portrait)
	_portrait.setup(is_cat, 340)
	var rows := GridContainer.new()
	rows.columns = 2
	rows.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rows.add_theme_constant_override("h_separation", 18)
	rows.add_theme_constant_override("v_separation", 14)
	add_child(rows)
	var parts := Looks.parts(is_cat)
	for part: String in parts:
		# That one is about feeding, and lives on the family page.
		if part == "nurses":
			continue
		var title: Label = _main._label(rows, parts[part][0], 17, Hud.INK)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_options(rows, part, parts[part][1])
	refresh()


func focus_first() -> void:
	var first: String = buttons.keys()[0]
	buttons[first][look()[first]].grab_focus()


func look() -> Dictionary:
	return _choice.cat_look(_who) if _is_cat else _choice.parent_look(_who)


func _options(rows: Container, part: String, options: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	rows.add_child(row)
	buttons[part] = []
	for i in options.size():
		var is_color: bool = options[i] is Color
		var button: Button = _main._button(row, "" if is_color else options[i], pick.bind(part, i))
		button.custom_minimum_size = Vector2(44, 44)
		button.add_theme_font_size_override("font_size", 16)
		if is_color and options[i].a == 0.0:
			button.text = "None"
		button.set_meta("words", button.text != "")
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, _style(options[i] if is_color else Color.TRANSPARENT, state, false, button.text != ""))
		buttons[part].append(button)


func _style(color: Color, state: String, picked: bool, has_text: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color if color.a > 0.0 else Color("f0e4d0")
	if has_text and picked:
		style.bg_color = Color("e8b93c")
	elif state == "hover":
		style.bg_color = style.bg_color.lightened(0.15)
	style.set_corner_radius_all(22 if not has_text else 14)
	style.content_margin_left = 14 if has_text else 0
	style.content_margin_right = style.content_margin_left
	if picked and not has_text:
		style.set_border_width_all(4)
		style.border_color = Hud.INK
	if state == "focus":
		style.draw_center = false
		style.set_border_width_all(3)
		style.border_color = Hud.INK
		style.set_expand_margin_all(4)
		style.set_corner_radius_all(26 if not has_text else 18)
	return style


## The shirt is how players tell the parents apart.
func _taken(part: String, i: int) -> bool:
	return part == "shirt" and not _choice.is_lone() and i == _choice.parent_look(1 - _who).shirt


func pick(part: String, i: int) -> void:
	_wear(part, i)
	refresh()


func _wear(part: String, i: int) -> void:
	if not _taken(part, i):
		(_choice.cat_looks if _is_cat else _choice.parent_looks)[_who][part] = i


func surprise() -> void:
	for part: String in buttons:
		_wear(part, randi() % buttons[part].size())
	refresh()


func usual() -> void:
	var mine: Dictionary = (_choice.cat_looks if _is_cat else _choice.parent_looks)[_who]
	for part: String in mine.keys():
		if part != "nurses":
			mine.erase(part)
	# Unless the other parent has put on that shirt since.
	if not _is_cat and _taken("shirt", look().shirt):
		mine.shirt = (look().shirt + 1) % Looks.SHIRTS.size()
	refresh()


func refresh() -> void:
	changed.emit()
	_portrait.wear(look())
	for part: String in buttons:
		var options: Array = Looks.parts(_is_cat)[part][1]
		for i in options.size():
			var button: Button = buttons[part][i]
			var color: Color = options[i] if options[i] is Color else Color.TRANSPARENT
			for state: String in ["normal", "hover", "pressed"]:
				button.add_theme_stylebox_override(state, _style(color, state, look()[part] == i, button.get_meta("words")))
			# The other parent's shirt carries their initial.
			if part == "shirt":
				var taken := _taken(part, i)
				button.text = _choice.parent_name(1 - _who)[0] if taken else ""
				button.disabled = taken
				button.focus_mode = Control.FOCUS_NONE if taken else Control.FOCUS_ALL
				button.add_theme_color_override("font_disabled_color", Color.WHITE)
