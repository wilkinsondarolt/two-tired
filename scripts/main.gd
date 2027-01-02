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
var _pads_label: Label
## The names in the controls table.
var _key_owners: Array[Label] = []
var _title: TitleScreen
var _family: FamilyScreen
var _look: LookScreen
## What has to fit the screen: the open panel, or the title's column.
var _panel: Control
## Where Esc and B lead from this screen, if anywhere.
var _back := Callable()
## The last way somebody played, to start from next time.
var _way := "together"
## Which online screen is up: "room", "join", "wait" or none.
var _lobby := ""
var _typed := ""
var _code_label: Label
var _mirror: Mirror
var _beat := 0
var _silence := 0.0
var _testing := false
var _asked_fullscreen := false
## How the guest dressed the second parent, when they did.
var _guest_look := {}
## On the guest's side: the family they are playing in.
var _host_family: NightSetup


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
	_way = "alone" if Touch.on else "together"
	var tests := ["autoplay", "controls_test"].filter(func(test: String) -> bool:
		return OS.get_cmdline_user_args().has("--" + test))
	_testing = not tests.is_empty()
	Lang.start(_testing)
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
	# A gamepad makes playing together possible on a phone.
	if _title and Touch.on:
		_show_title()
	if connected:
		Controls.plugged(pad)
	elif Controls.unplugged(pad) and game.running and not _paused:
		_pause("Gamepad disconnected")


func _refresh_pads() -> void:
	if not _pads_label:
		return
	var count := Controls.pads().size()
	if count == 0:
		_pads_label.text = ""
	elif choice.is_lone():
		_pads_label.text = "Gamepad ready."
	elif count == 1:
		var names := [choice.parent_name(0), choice.parent_name(1)]
		var now := Controls.parent_of(Controls.pads()[0])
		_pads_label.text = tr("Gamepad: %s. Press Y for %s.") % [names[now], names[1 - now]]
	else:
		var first := Controls.parent_of(Controls.pads()[0])
		_pads_label.text = tr("Gamepads: %s and %s. Press Y to swap.") % [choice.parent_name(first), choice.parent_name(1 - first)]


## A drifting stick must not walk away from a name being typed.
func _input(event: InputEvent) -> void:
	var field := get_viewport().gui_get_focus_owner() as LineEdit
	if event is InputEventJoypadMotion and field and field.is_editing():
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var field := get_viewport().gui_get_focus_owner() as LineEdit
	if field and _family and _name_keys(field, event):
		get_viewport().set_input_as_handled()
		return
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
		if event.button_index == JOY_BUTTON_Y and _pads_label and not choice.is_lone():
			Controls.flipped = not Controls.flipped
			_refresh_pads()
		elif event.button_index == JOY_BUTTON_B and _back:
			_back.call()
			return
		elif event.button_index == JOY_BUTTON_B and _paused:
			_keep_going()
			return
	if event.is_action_pressed("mute"):
		sfx.toggle_mute()
	elif event.is_action_pressed("fullscreen"):
		toggle_fullscreen()
	elif event.is_action_pressed("pause") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		if _back:
			# P pauses a night, but on a page it is only a letter.
			if not (event is InputEventKey and event.physical_keycode == KEY_P):
				_back.call()
		elif _paused:
			_keep_going()
		elif game.running:
			_pause()


## A name that is picked but not being edited: typing starts over on it, or
## carries on if Enter was only just pressed.
func _name_keys(field: LineEdit, event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
		_family.next_name(field)
		return true
	if event is InputEventKey and event.pressed and (event.unicode > 32 or event.keycode == KEY_BACKSPACE or event.unicode == 32 and field.has_meta("typed")):
		var kept := field.text if field.has_meta("typed") else ""
		field.edit()
		field.text = (kept.left(-1) if event.keycode == KEY_BACKSPACE else kept + char(event.unicode)).left(field.max_length)
		field.caret_column = field.text.length()
		field.text_changed.emit(field.text)
		return true
	return false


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


## In a browser there is no window button for it, and phones do it by themselves.
func offers_fullscreen() -> bool:
	return OS.has_feature("web") and not Touch.on


func toggle_fullscreen() -> void:
	_asked_fullscreen = true
	_set_fullscreen(not _is_fullscreen())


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
	_new_game(_tonight())
	Controls.start_night()
	if choice.plays_online() and online.together:
		_host_night()
	game.start()


## The family, with the second parent as the guest dressed them.
func _tonight() -> NightSetup:
	if not (choice.plays_online() and online.together and _guest_look):
		return choice
	var night := NightSetup.unpacked(choice.packed())
	night.parent_looks[1] = _guest_look.duplicate()
	# Who can breastfeed stays with the family.
	night.parent_looks[1].nurses = choice.parent_look(1).nurses
	return night


func _take_look(look: Dictionary) -> void:
	_guest_look = Looks.cleaned(look, false)
	var mine: int = choice.parent_look(0).shirt
	if _guest_look.get("shirt", choice.parent_look(1).shirt) == mine:
		_guest_look.shirt = (mine + 1) % Looks.SHIRTS.size()


func _host_night() -> void:
	game.seat_online(0, false)
	_mirror = Mirror.new(game)
	_mirror.listen()
	game.finished.connect(func(result: Dictionary) -> void:
		online.tell("over", [result, game.parents.map(func(p: Parent) -> Dictionary: return p.stats)]))
	_silence = 0.0
	online.tell("start", game.night_setup.packed())


func _join_night(night: NightSetup) -> void:
	_host_family = night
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
	game.hud.notice = tr("Waiting for %s") % _far_name() if _silence > SILENCE else ""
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
		"family" when not online.hosting and data is Dictionary:
			_host_family = NightSetup.unpacked(data)
			if _lobby == "wait":
				_show_wait()
		"look" when online.hosting and data is Dictionary:
			_take_look(data)
		"start" when not online.hosting and data is Dictionary:
			_join_night(NightSetup.unpacked(data))
		"moment" when game.puppet and game.running and data is Array:
			_mirror.apply(data)
		"hands" when game.seat == 0 and data is Array:
			_take_hands(data)
		"pause" when game.running and not _paused:
			_pause(tr("%s paused") % _far_name(), false)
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
		online.tell("start", game.night_setup.packed())
		if _paused:
			online.tell("pause")
			_pause(tr("%s is back") % _far_name(), false)
	elif _lobby:
		online.tell("family", choice.packed())
		_show_room()


func _on_partner_left() -> void:
	if game.running and game.seat >= 0:
		var who := _far_name()
		game.play_alone()
		game.hud.notice = ""
		_pause(tr("%s left") % who, false, tr("They can come back with code %s.\nUntil then you have both parents.") % online.code)
	elif _lobby:
		_guest_look = {}
		_show_room()


func _on_line_failed(why: String) -> void:
	if game.running and game.seat == 0:
		game.play_alone()
		game.hud.notice = ""
		_pause("Connection lost", false, "You can carry on with both parents.")
	elif game.puppet or _lobby:
		_resume()
		_show_online(why)


func _pause(title := "Paused", tell := true, line := "The baby isn't.") -> void:
	if tell:
		online.tell("pause")
	_paused = true
	get_tree().paused = true
	sfx.crying(false)
	sfx.fighting(false)
	var box := _open(title, 480)
	_say(box, line, 18, Hud.MUTED)
	_button(box, "Keep going", _keep_going, true).grab_focus()
	if not game.puppet:
		_button(box, "Start over", play)
	if offers_fullscreen():
		_button(box, "Full screen", toggle_fullscreen)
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
	_show_title()


func _show_title() -> void:
	Controls.end_night()
	_close()
	_pose()
	_title = TitleScreen.new()
	_screen = _title
	_layer.add_child(_title)
	_title.setup(self, choice)
	_panel = _title.column
	_pads_label = _title.pads_label
	_title.focus_way(_way)
	_refresh_pads()
	_fit.call_deferred()


func _pose() -> void:
	if not game.posing:
		_new_game()
		game.pose_family()


## Picks how tonight is played, and plays it.
func _go(way: String) -> void:
	_way = way
	choice.one_player = way == "alone"
	choice.online = way == "online"
	if choice.plays_online():
		_show_online()
	else:
		play()


func _show_family() -> void:
	var box := _open("Our family", 960, 18)
	_family = FamilyScreen.new()
	box.add_child(_family)
	_family.setup(self, choice)
	_button(box, "Done", _leave_family, true)
	_family.families[choice.family].grab_focus()
	_back = _leave_family


## The family on the sofa shows the changes straight away.
func _leave_family() -> void:
	if not _testing:
		choice.save_family()
	game.posing = false
	_show_title()
	_title.family_button.grab_focus()


func _show_look(who: int, is_cat: bool) -> void:
	_dress(choice, who, is_cat, func() -> void:
		_show_family()
		_family.look_buttons[who + (choice.parents().size() if is_cat else 0)].grab_focus())


## The guest dresses the parent they play. The host hears about every change,
## so the night can start at any time.
func _show_my_look() -> void:
	_dress(_host_family, 1, false, _show_wait)
	_lobby = "wait"
	_look.changed.connect(func() -> void: online.tell("look", _host_family.parent_look(1)))


func _dress(night: NightSetup, who: int, is_cat: bool, done: Callable) -> void:
	var box := _open(night.cat_name(who) if is_cat else night.parent_name(who), 900, 18)
	box.get_child(0).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_look = LookScreen.new()
	box.add_child(_look)
	_look.setup(self, night, who, is_cat)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for entry: Array in [["Done", done], ["Surprise me", _look.surprise], ["Usual look", _look.usual]]:
		_button(row, entry[0], entry[1], entry[0] == "Done").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_look.focus_first()
	_back = done


## Somebody's portrait, to press for another look.
func _look_button(box: Container, night: NightSetup, who: int, is_cat: bool, action: Callable) -> Button:
	var button := _button(box, "", action)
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
	portrait.wear(night.cat_look(who) if is_cat else night.parent_look(who))
	_label(inside, "Change look", 15, Color("6b5f76")).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


func _show_help() -> void:
	var box := _open("How to play", 760, 18)
	var end := "A second burnout and it's over." if choice.is_lone() else "If you both burn out at once, it's over."
	_say(box, "Clear the to-do list and stop the cat fights before they break something.", 18)
	var stress := "Stress always climbs. Nap or sit down before it gets you." if choice.is_lone() else "Stress always climbs. Nap, sit down or hug each other before it gets you."
	_say(box, tr(stress) + " " + tr(end), 18)
	_say(box, "Tap Use once to start a longer job. It carries on until you move." if Touch.on else "Press Use once to start a longer job. It carries on until you move.", 18)
	_controls(box)
	_button(box, "Got it", _show_title, true).grab_focus()
	_back = _show_title


func _show_online(problem := "") -> void:
	online.leave()
	_pose()
	var box := _open("Play online", 560)
	_say(box, "One of you makes a room, the other joins it with the code. The one with the room picks the family.", 17, Hud.MUTED)
	if problem:
		_say(box, problem, 17, Hud.RED)
	_button(box, "Make a room", func() -> void:
		_guest_look = {}
		online.host()
		_show_room(), true).grab_focus()
	_button(box, "Join a room", _show_join)
	_button(box, "Back", _to_title)
	_back = _to_title


func _show_room() -> void:
	var box := _open("Your room", 560)
	_lobby = "room"
	_back = _show_online
	if not online.code:
		_label(box, "Opening a room...", 18, Hud.MUTED)
	else:
		_label(box, " ".join(online.code.split("")), 64, Hud.INK)
		_label(box, tr("%s is here. You are %s.") % [choice.parent_name(1), choice.parent_name(0)] if online.together else "Give this code to the other player. They pick Online, then Join a room.", 17, Hud.MUTED)
	if online.together:
		_button(box, "Start the day" if choice.by_day() else "Start the night", play, true).grab_focus()
	var back := _button(box, "Close the room", _show_online)
	if not online.together:
		back.grab_focus()


func _show_join() -> void:
	var box := _open("Join a room", 420)
	_lobby = "join"
	_back = _show_online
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
		_host_family = null
		online.join(_typed)
		_show_wait()


func _show_wait() -> void:
	var box := _open("You're in" if online.together else "Joining...", 560)
	_lobby = "wait"
	_back = _show_online
	if online.together:
		var who := tr("the second parent") if not _host_family else _host_family.parent_name(1)
		_say(box, tr("You play %s. It starts when the other player is ready.") % who, 18, Hud.MUTED)
	var first: Button
	# An older game on the other side doesn't say who the family is.
	if online.together and _host_family:
		first = _look_button(box, _host_family, 1, false, _show_my_look)
	var leave := _button(box, "Leave", _show_online)
	(first if first else leave).grab_focus()


func _refresh_key_owners() -> void:
	if _key_owners.is_empty():
		return
	_key_owners[0].text = choice.parent_name(0)
	# A solo parent answers to both sets of keys.
	_key_owners[1].text = tr("or") if choice.is_lone() else choice.parent_name(1)


func _outline() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	# A little clear of the button, so it shows around dark ones too.
	style.set_expand_margin_all(5)
	style.set_corner_radius_all(18)
	style.set_border_width_all(3)
	style.border_color = Hud.INK
	return style


func _show_results(result: Dictionary) -> void:
	var title := "You made it to five o'clock" if game.night_setup.by_day() else "You made it to morning"
	if result.collapsed:
		title = "You burned out" if choice.is_lone() else "You both burned out"
	var box := _open(title, 600)
	(box.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := StarRow.new()
	row.count = result.stars
	box.add_child(row)
	_label(box, tr("%d points") % result.score, 30, Hud.INK)
	if result.collapsed:
		_label(box, "Nap early, while the house is quiet." if choice.is_lone() else "Take turns resting, and hug when you pass each other.", 17, Hud.MUTED)
	elif result.stars < 3:
		_label(box, tr("%d points for the next star") % game.star_goals()[result.stars], 17, Hud.MUTED)
	for p in game.parents:
		_label(box, tr("%s: %d chores, %d cat fights stopped, %d burnouts") % [p.pname, p.stats.chores, p.stats.fights, p.stats.burnouts], 17, p.color.darkened(0.25))
	sfx.play("star" if result.stars > 0 else "burnout")
	# A player mashing the use key must not skip the results.
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(box) and not box.is_queued_for_deletion() and not game.running:
		if game.puppet:
			_label(box, tr("%s can start another round.") % _far_name(), 17, Hud.MUTED)
			_button(box, "Change look", _show_my_look)
		else:
			_button(box, "Play again", play, true).grab_focus()
		_button(box, "Back to title", _to_title)
		_fit()


## Bigger for thumbs, but never so big that a screen doesn't fit.
func _fit() -> void:
	var scaled := TOUCH_SCALE if Touch.on else 1.0
	if Touch.on and _panel:
		# Wrapped text only knows its height after a layout pass.
		await get_tree().process_frame
		await get_tree().process_frame
		if not _panel:
			return
		var need := _panel.get_combined_minimum_size() + Vector2(20, 20)
		var room := get_viewport().get_visible_rect().size * get_window().content_scale_factor
		scaled = clampf(minf(room.y / need.y, room.x / need.x), 0.6, TOUCH_SCALE)
		_screen.modulate.a = 1.0
	get_window().content_scale_factor = scaled


## The first touch on a device we took for a computer.
func touch_changed() -> void:
	if game.running and not _paused:
		_fit()


func _open(title: String, width: float, gap := 12) -> VBoxContainer:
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
	box.add_theme_constant_override("separation", gap)
	panel.add_child(box)
	_panel = panel
	_say(box, title, 44).add_theme_font_override("font", Hud.bolder(box.get_theme_default_font(), 650))
	# Out of sight until it has its size.
	_screen.modulate.a = 0.0 if Touch.on else 1.0
	_fit.call_deferred()
	return box


func _close() -> void:
	_title = null
	_family = null
	_look = null
	_panel = null
	_back = Callable()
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


func _say(box: Container, text: String, font_size: int, color := Hud.INK) -> Label:
	var label := _label(box, text, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


## Gold means chosen and an outline means focus; the main action is dark.
func _button(box: Container, text: String, action: Callable, main_action := false) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", Hud.bolder(box.get_theme_default_font(), 550))
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 20)
	var fills := {"normal": Color("f0e4d0"), "hover": Color("f8edcf"), "pressed": Color("e8b93c"), "hover_pressed": Color("e8b93c"), "disabled": Color("f5eee2")}
	if main_action:
		fills = {"normal": Hud.INK, "hover": Color("463a52"), "pressed": Color("463a52"), "disabled": Hud.INK}
	for state: String in fills:
		var style := StyleBoxFlat.new()
		style.bg_color = fills[state]
		style.set_corner_radius_all(14)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("focus", _outline())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Hud.PAPER if main_action else Hud.INK)
	button.add_theme_color_override("font_disabled_color", Color("c9bfae"))
	button.pressed.connect(action)
	box.add_child(button)
	return button


func _controls(box: Container) -> void:
	if Touch.on:
		_say(box, "Your left thumb walks. The buttons on the right use things, dash and pause." if choice.is_lone() else "Your left thumb walks. The buttons on the right use things, dash, switch parent and pause.", 17, Hud.MUTED)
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
				label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				_key_owners.append(label)
	_refresh_key_owners()
	var keys := tr("Esc or Start pauses.  M mutes.  F11 full screen.")
	_label(box, keys if choice.is_lone() else tr("Tab, Y or LB switches parent.") + "  " + keys, 15, Hud.MUTED)
	if Controls.pads().is_empty():
		_label(box, "Plug in or pair a gamepad any time.", 15, Hud.MUTED)


class StarRow:
	extends Control

	var count := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 84)

	func _draw() -> void:
		for i in 3:
			Hud.star(self, Vector2(size.x * 0.5 + (i - 1) * 92, 44), 40 if i == 1 else 34, Color("f7cf5e") if i < count else Color("e3d6c1"))
