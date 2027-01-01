class_name FamilyScreen
extends VBoxContainer
## Who lives here: the kind of family, everybody's name and look, and how the
## baby is fed.

var families: Array[Button] = []
var name_fields: Array[LineEdit] = []
var look_buttons: Array[Button] = []
var feeding: Array[Button] = []
var hint: Label
## Who can breastfeed, one switch per parent.
var nurses: Array[Button] = []

var _main: Node
var _choice: NightSetup
var _people: HBoxContainer
var _nurse_row: HBoxContainer


func setup(main: Node, choice: NightSetup) -> void:
	_main = main
	_choice = choice
	add_theme_constant_override("separation", 20)
	var kind := _block(self, "Who's raising this baby?")
	families = _pick_row(NightSetup.FAMILIES.map(func(f: Dictionary) -> String: return f.label), func(i: int) -> void:
		_choice.family = i
		_build_people(), kind)
	_people = HBoxContainer.new()
	_people.add_theme_constant_override("separation", 20)
	add_child(_people)
	# What the baby eats depends on who can breastfeed, so they sit together.
	var table := HBoxContainer.new()
	table.add_theme_constant_override("separation", 32)
	var meal := VBoxContainer.new()
	meal.add_theme_constant_override("separation", 8)
	add_child(meal)
	meal.add_child(table)
	var ways := _block(table, "How does the baby eat?")
	ways.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feeding = _pick_row(["Formula", "Both", "Breastfeeding"], func(i: int) -> void: _choice.feeding = i as NightSetup.Feeding, ways)
	var who := _block(table, "Who can breastfeed?")
	_nurse_row = HBoxContainer.new()
	_nurse_row.add_theme_constant_override("separation", 8)
	who.add_child(_nurse_row)
	hint = _main._label(meal, "", 16, Hud.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_build_people()
	refresh()


func _block(into: Container, title: String) -> VBoxContainer:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 8)
	into.add_child(block)
	var label: Label = _main._label(block, title, 17, Hud.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return block


func _pick_row(options: Array, picked: Callable, into: Container) -> Array[Button]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	into.add_child(row)
	var group := ButtonGroup.new()
	var buttons: Array[Button] = []
	for i in options.size():
		var button: Button = _main._button(row, options[i], func() -> void:
			picked.call(i)
			refresh())
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size.y = 44
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 17)
		buttons.append(button)
	return buttons


## One card per parent and cat. A solo parent's card stands alone.
func _build_people() -> void:
	for box: Container in [_people, _nurse_row]:
		for old in box.get_children():
			box.remove_child(old)
			old.queue_free()
	nurses.clear()
	name_fields.clear()
	look_buttons.clear()
	for i in _choice.parents().size():
		_card(i, false)
	for i in 2:
		_card(i, true)
	for i in _choice.parents().size():
		var button: Button = _main._button(_nurse_row, "", func() -> void:
			_choice.parent_looks[i].nurses = 1 - _choice.parent_look(i).nurses
			refresh())
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(120, 44)
		button.add_theme_font_size_override("font_size", 17)
		nurses.append(button)


func _card(i: int, is_cat: bool) -> void:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 8)
	_people.add_child(card)
	var button: Button = _main._button(card, "", _main._show_look.bind(i, is_cat))
	button.custom_minimum_size.y = 136 if Touch.on else 190
	var inside := VBoxContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", 0)
	button.add_child(inside)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var portrait := Portrait.new()
	inside.add_child(portrait)
	portrait.setup(is_cat, 90)
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.wear(_choice.cat_look(i) if is_cat else _choice.parent_look(i))
	_main._label(inside, "Change look", 15, Color("6b5f76")).mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_buttons.append(button)
	var color: Color = Looks.FURS[_choice.cat_look(i).fur] if is_cat else Looks.SHIRTS[_choice.parent_look(i).shirt]
	_name_field(card, _choice.cat_names if is_cat else _choice.parent_names, i, (NightSetup.CAT_NAMES if is_cat else NightSetup.PARENT_NAMES)[i], color)


func _name_field(card: Container, names: Array[String], i: int, usual: String, color: Color) -> void:
	var field := LineEdit.new()
	field.text = names[i]
	field.placeholder_text = usual
	field.max_length = NightSetup.NAME_LENGTH
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.select_all_on_focus = true
	field.custom_minimum_size.y = 44
	field.add_theme_font_override("font", Hud.bolder(get_theme_default_font(), 550))
	field.add_theme_font_size_override("font_size", 19)
	field.add_theme_color_override("font_color", Hud.INK)
	field.add_theme_color_override("font_placeholder_color", Color("c9bfae"))
	field.add_theme_color_override("caret_color", Hud.INK)
	field.add_theme_color_override("font_selected_color", Hud.INK)
	field.add_theme_color_override("selection_color", Color("f7cf5e"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(14)
	style.set_border_width_all(3)
	# Cream fur would vanish on the cream panel.
	style.border_color = color.darkened(0.25) if color.get_luminance() > 0.6 else color
	field.add_theme_stylebox_override("normal", style)
	field.add_theme_stylebox_override("focus", _main._outline())
	field.text_changed.connect(func(text: String) -> void:
		names[i] = text
		refresh())
	card.add_child(field)
	name_fields.append(field)


## A gamepad can't type, so A flips through some names.
func next_name(field: LineEdit) -> void:
	var n := name_fields.find(field)
	if n < 0:
		return
	var ideas := NightSetup.PARENT_IDEAS if n < _choice.parents().size() else NightSetup.CAT_IDEAS
	var taken := name_fields.map(func(other: LineEdit) -> String: return other.text)
	var at := ideas.find(field.text)
	for step in ideas.size():
		at = (at + 1) % ideas.size()
		if not taken.has(ideas[at]):
			break
	field.text = ideas[at]
	field.text_changed.emit(field.text)


## Greys out what this family can't do and explains the choice.
func refresh() -> void:
	for i in families.size():
		families[i].set_pressed_no_signal(i == _choice.family)
	var picked := _choice.feeding if _choice.can_breastfeed() else NightSetup.Feeding.FORMULA
	for i in feeding.size():
		feeding[i].set_pressed_no_signal(i == picked)
		feeding[i].disabled = i != NightSetup.Feeding.FORMULA and not _choice.can_breastfeed()
		feeding[i].focus_mode = Control.FOCUS_NONE if feeding[i].disabled else Control.FOCUS_ALL
	for i in nurses.size():
		nurses[i].text = _choice.parent_name(i)
		nurses[i].set_pressed_no_signal(_choice.nurses(i))
	hint.text = _choice.feeding_hint()
