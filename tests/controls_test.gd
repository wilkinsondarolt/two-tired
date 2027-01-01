extends Node
## Sends key and gamepad presses and checks the game answers.
##
##   godot --headless --fixed-fps 60 --path . -- --controls_test
##
## --shots=DIR also saves staged screenshots (needs a window).

var main: Node
var shots := ""
var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	_run()


func _run() -> void:
	await _wait(0.5)
	await _shoot("title")
	await _press(KEY_ENTER)
	_check("Enter on the title starts two players", main.game.running and not main.game.solo)

	# The cats climb only when _counter_cats asks them to.
	main.game.cats._next_prowl = INF
	var sam: Parent = main.game.parents[0]
	var alex: Parent = main.game.parents[1]
	var sam_from := sam.position
	var alex_from := alex.position
	_key(KEY_A, true)
	_key(KEY_RIGHT, true)
	await _wait(0.4)
	_key(KEY_A, false)
	_key(KEY_RIGHT, false)
	_check("A moves Sam left", sam.position.x < sam_from.x - 0.8)
	_check("Right arrow moves Alex right", alex.position.x > alex_from.x + 0.8)
	_check("nobody moves the other parent", is_equal_approx(sam.position.z, sam_from.z) and is_equal_approx(alex.position.z, alex_from.z))

	_key(KEY_LEFT, true)
	await _wait(0.1)
	await _press(KEY_SHIFT)
	_check("Shift dashes Alex", alex._dash_wait > 0.0)
	_key(KEY_LEFT, false)

	var crib: Station = main.game.station("crib")
	_stand(sam, crib, Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	_check("E picks up the baby", sam.held == Items.BABY and main.game.baby.place == sam)
	await _press(KEY_E)
	_check("E lays the baby back", sam.held == Items.NONE and main.game.baby.place == crib)

	_stand(alex, main.game.station("bed"), Vector3(1, 0, 0))
	alex.stress = 60.0
	await _wait(0.1)
	await _press(KEY_ENTER)
	await _wait(1.5)
	_check("Alex naps and calms down", alex.state == Parent.State.RESTING and alex.stress < 50.0)
	_check("with their eyes closed", alex._eyes[0].scale.y < 1.0 and sam._eyes[0].scale == Vector3.ONE)
	await _shoot("nap")
	await _press(KEY_ENTER)
	_check("Enter gets Alex up", alex.state == Parent.State.FREE)

	sam.hold(Items.BOTTLE)
	_stand(sam, main.game.station("formula"), Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(0.5)
	_check("mixing formula takes time", sam.state == Parent.State.WORKING and sam.held == Items.BOTTLE)
	await _wait(1.6)
	_check("then gives a cold bottle", sam.held == Items.COLD_BOTTLE)

	await _press(KEY_ESCAPE)
	var before: float = main.game.elapsed
	await _wait(0.5)
	_check("Esc pauses", main.game.elapsed == before)
	await _shoot("pause")
	await _press(KEY_ESCAPE)
	await _wait(0.2)
	_check("Esc again resumes", main.game.elapsed > before)

	await _counter_cats(sam)
	await _cat_fight(sam)
	await _spoiled_bottle()
	await _burnouts(sam, alex)
	await _litter()
	_facing_the_room()
	await _baby_sleeps()
	await _solo()
	await _breastfeeding()
	await _lone_parent()
	await _title_choices()
	await _names()
	await _gamepads()
	print("CONTROLS ", "FAILED %d" % failures if failures else "ok")
	get_tree().quit(1 if failures else 0)


func _send_cat(station: Station) -> Cat:
	var cat: Cat = main.game.cats._list[0]
	cat.position = House.to_world(House.to_cell(station.position) + station.edge())
	cat.sneak_to(station)
	await _wait(Cat.JUMP_TIME + 0.2)
	return cat


func _counter_cats(sam: Parent) -> void:
	var game: Game = main.game
	var counter: Station = game.stations.filter(func(s: Station) -> bool: return s.kind == "counter")[0]
	sam.hold(Items.NONE)
	counter._set_item(Items.CLEAN_LAUNDRY)
	var cat := await _send_cat(counter)
	_check("a cat jumps on the counter", counter.cat == cat and cat.position.y > 0.7)
	await _wait(2.0)
	await _shoot("cat_on_counter")
	_stand(sam, counter, Vector3(0, 0, 1))
	await _wait(0.1)
	await _shoot("shoo_prompt")
	await _press(KEY_E)
	_check("E shoos the cat and saves the laundry", counter.cat == null and counter.item == Items.CLEAN_LAUNDRY and sam.held == Items.NONE)
	_check("the saved item slides back", counter._item_node.position.is_equal_approx(counter.item_spot()))
	await _wait(1.0)
	_check("the cat is back on the floor", is_zero_approx(cat.position.y) and cat.mood == Cat.Mood.ROAM)

	await _send_cat(counter)
	await _wait(Cat.PAW_TIME + Dropped.FALL_TIME + 0.2)
	_check("left alone, it knocks the laundry down dirty", counter.item == Items.NONE and game.dropped.size() == 1 and game.dropped[0].item == Items.DIRTY_LAUNDRY)
	await _shoot("laundry_on_floor")
	sam.position = game.dropped[0].position
	await _wait(0.1)
	await _press(KEY_E)
	_check("E picks it up", sam.held == Items.DIRTY_LAUNDRY and game.dropped.is_empty())
	sam.hold(Items.NONE)
	sam.position = House.to_world(Vector2i(3, 3))

	var rack := game.station("rack")
	await _send_cat(rack)
	await _wait(Cat.PAW_TIME + Dropped.FALL_TIME + 0.2)
	_check("a bottle off the rack needs a wash", rack.stock == 1 and game.dropped[0].item == Items.DIRTY_BOTTLE)
	for kind: String in ["cat_food", "formula"]:
		var before := game.messes.size()
		await _send_cat(game.station(kind))
		await _wait(1.5)
		await _shoot("cat_on_" + kind)
		await _wait(Cat.PAW_TIME - 1.5 + Dropped.FALL_TIME + 0.2)
		_check("%s spills on the floor" % kind, game.messes.size() == before + 1 and game.dropped.size() == 1)
	await _shoot("spills")

	game.dropped[0]._pick_up(sam)
	sam.hold(Items.NONE)
	rack.stock = Station.BOTTLES
	rack._refresh()
	for mess: Mess in game.messes.duplicate():
		mess._clean(sam)
	var empty_cat: Cat = await _send_cat(counter)
	_check("a cat ignores an empty counter", counter.cat == null and empty_cat.mood == Cat.Mood.ROAM)


func _cat_fight(sam: Parent) -> void:
	var game: Game = main.game
	game.cats._next = 0.0
	for type: String in ["feed", "diaper", "cuddle", "laundry", "cats"]:
		game.chores.add(type)
	game.chores.find("diaper").left = 5.0
	for i in 200:
		if game.cats.fight:
			break
		await _wait(0.1)
	_check("the cats meet and fight", game.cats.fight != null)
	await _wait(Cats.BREAKS_AFTER + 0.5)
	_check("a long fight breaks something", game.messes.size() == 1)
	await _shoot("fight")
	sam.hold(Items.NONE)
	_stand(sam, game.cats.fight, Vector3(0, 0, 0.8))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.3)
	_check("Sam breaks up the fight", game.cats.fight == null and sam.stats.fights == 1)


func _spoiled_bottle() -> void:
	var warmer: Station = main.game.station("warmer")
	warmer._set_item(Items.COLD_BOTTLE)
	warmer.timer = Station.WARM_TIME - 0.1
	await _wait(0.3)
	_check("the warmer warms a bottle", warmer.item == Items.WARM_BOTTLE)
	warmer.timer = Station.WARM_TIME + Station.SPOIL_TIME - 0.1
	await _wait(0.3)
	_check("a forgotten bottle spoils", warmer.item == Items.SPOILED_BOTTLE)


func _burnouts(sam: Parent, alex: Parent) -> void:
	sam.stress = 99.9
	alex.stress = 10.0
	await _wait(0.5)
	_check("full stress burns Sam out", sam.state == Parent.State.BURNED_OUT and main.game.running)
	await _shoot("burnout")
	main.game.baby.move_to(sam)
	_stand(alex, sam, Vector3(0.8, 0, 0))
	await _wait(0.1)
	await _press(KEY_ENTER)
	_check("Alex can take the baby from a burned out Sam", alex.held == Items.BABY and sam.held == Items.NONE)
	await _wait(Parent.BURNOUT_TIME)
	_check("Sam recovers", sam.state == Parent.State.FREE)
	sam.stress = 99.9
	alex.stress = 99.9
	await _wait(1.6)
	_check("both burned out ends the night", not main.game.running)
	await _shoot("collapsed")


func _litter() -> void:
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	var sam: Parent = game.parents[0]
	var boxes := game.stations.filter(func(s: Station) -> bool: return s.kind == "litter")
	_check("one litter box per cat", boxes.size() == 2)
	_check("clean boxes need nothing", boxes[0].offer(sam) == null)
	game.chores.add("litter")
	await _wait(0.2)
	await _shoot("litter")
	_stand(sam, boxes[0], Vector3(0, 0, -1))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.5)
	_check("E scoops a box into a bag", sam.held == Items.LITTER and boxes[0].stock == 0)
	_stand(sam, game.station("bin"), Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	_check("one box isn't enough", sam.held == Items.NONE and game.chores.active("litter"))
	_stand(sam, boxes[1], Vector3(0, 0, -1))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.5)
	_stand(sam, game.station("bin"), Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	_check("both boxes in the bin finish the chore", not game.chores.active("litter") and game.score > 0)


func _baby_sleeps() -> void:
	main.play()
	var game: Game = main.game
	await _wait(0.3)
	_check("the baby sleeps while nothing is needed", game.baby.asleep and game.baby._eyes.size() == 2 and game.baby._eyes[0].scale.x < 1.0)
	await _shoot("baby_asleep")
	game.chores.add("diaper")
	await _wait(0.1)
	_check("and wakes up for a diaper", not game.baby.asleep and game.baby._eyes[0].scale == Vector3.ONE)


func _facing_the_room() -> void:
	var stuck: Array = main.game.stations.filter(func(s: Station) -> bool:
		return s.kind != "bed" and not House.is_floor(House.to_cell(s.position) + s.edge()))
	_check("no furniture faces a wall", stuck.is_empty())


func _names() -> void:
	main.choice = NightSetup.new()
	main._to_title()
	await _wait(0.2)
	# Up to the names row, then left to the first parent.
	for i in 3:
		await _press(KEY_UP)
	for i in 3:
		await _press(KEY_LEFT)
	var field := get_viewport().gui_get_focus_owner() as LineEdit
	_check("the name fields are reachable by keyboard", field == main._name_fields[0])
	await _press(KEY_ENTER)
	field.select_all()
	for letter in "Mimi":
		var event := InputEventKey.new()
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		event.physical_keycode = event.keycode
		event.unicode = letter.unicode_at(0)
		event.pressed = true
		Input.parse_input_event(event)
		await _wait(0.05)
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
	_check("typing renames a parent", main.choice.parent_name(0) == "Mimi" and main._key_owners[0].text == "Mimi")
	_check("typing M doesn't mute", not AudioServer.is_bus_mute(0))
	await _press(KEY_ENTER)
	main._name_fields[2].text = "Wwwwwwwwww"
	main._name_fields[2].text_changed.emit("Wwwwwwwwww")
	main._name_fields[1].text = ""
	main._name_fields[1].text_changed.emit("")
	await _shoot("names")
	main.play()
	_check("the night uses the names", main.game.parents[0].pname == "Mimi" and main.game.cats._list[0].cname == "Wwwwwwwwww")
	_check("a blank one keeps the usual name", main.game.parents[1].pname == "Alex")
	main.game.parents[1].pname = "Wwwwwwwwww"
	main.game.parents[1].stress = 50.0
	await _wait(0.1)
	await _shoot("names_hud")
	main.choice = NightSetup.new()


func _solo() -> void:
	main.choice.one_player = true
	main.play()
	var sam: Parent = main.game.parents[0]
	var alex: Parent = main.game.parents[1]
	await _press(KEY_TAB)
	_check("Tab switches to Alex", main.game.active == 1)
	var sam_from := sam.position
	var alex_from := alex.position
	_key(KEY_D, true)
	await _wait(0.4)
	_key(KEY_D, false)
	_check("WASD now moves only Alex", alex.position.x > alex_from.x + 0.8 and sam.position == sam_from)
	await _shoot("solo")
	alex.stress = 99.9
	await _wait(0.5)
	_check("a burnout hands control to Sam", main.game.active == 0)


func _breastfeeding() -> void:
	main.choice.one_player = false
	main.choice.breastfeeding = true
	main.play()
	var game: Game = main.game
	var mom: Parent = game.parents[0]
	var dad: Parent = game.parents[1]
	game.chores.add("feed")
	_check("no bottles when breastfeeding", game.station("rack").offer(dad) == null)
	game.baby.move_to(dad)
	_check("dad can't nurse", not game.station("sofa").offer(dad).ok)
	game.baby.move_to(mom)
	_stand(mom, game.station("rocker"), Vector3(1, 0, 0))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.0)
	_check("mom sits down to nurse", mom.state == Parent.State.RESTING and mom.care == "feed")
	var chair := game.station("rocker")
	var most := 0.0
	for i in 20:
		await _wait(0.1)
		most = maxf(most, absf(chair.rotation.x))
	_check("the chair rocks with her", most > 0.08 and absf(chair.rotation.x - mom._model.rotation.x) < 0.03)
	_check("and stays awake for it", mom._eyes[0].scale == Vector3.ONE)
	await _shoot("nursing")
	await _wait(Parent.NURSE_TIME)
	_check("and the baby is fed", not game.chores.active("feed") and game.score > 0)


func _lone_parent() -> void:
	main.choice.family = 4
	main.play()
	var game: Game = main.game
	var dad: Parent = game.parents[0]
	_check("a solo dad is alone and uses formula", game.parents.size() == 1 and not game.night_setup.breastfeeds())
	var from := dad.position
	_key(KEY_LEFT, true)
	await _wait(0.4)
	_key(KEY_LEFT, false)
	_check("the arrows drive him too", dad.position.x < from.x - 0.8)
	dad.stress = 99.9
	await _wait(0.5)
	_check("he survives one burnout", game.running and dad.state == Parent.State.BURNED_OUT)
	await _shoot("solo_dad")
	await _wait(Parent.BURNOUT_TIME)
	dad.stress = 99.9
	await _wait(1.5)
	_check("the second one ends the night", not game.running)
	main.choice = NightSetup.new()


func _title_choices() -> void:
	main._to_title()
	await _wait(0.2)
	# Up from Start: feeding, players, names, family.
	await _press(KEY_UP)
	await _press(KEY_UP)
	await _press(KEY_UP)
	await _press(KEY_UP)
	var focused := get_viewport().gui_get_focus_owner() as Button
	_check("the family row is reachable by keyboard", focused and focused.text in NightSetup.FAMILIES.map(func(f: Dictionary) -> String: return f.label))
	for i in 5:
		await _press(KEY_RIGHT)
	await _press(KEY_ENTER)
	_check("and Enter picks from it", main.choice.family == 4 and main._feeding[1].disabled)
	await _shoot("title_solo")
	main.choice = NightSetup.new()
	main.choice.family = 1
	main.choice.breastfeeding = true
	main._show_title()
	await _wait(0.2)
	await _shoot("title_moms")


func _gamepads() -> void:
	main.choice = NightSetup.new()
	Controls.pretend_pads = [7]
	main._to_title()
	await _wait(0.2)
	_check("the title says who the gamepad plays", "plays Alex" in main._pads_label.text)
	await _shoot("title_gamepad")
	await _button(7, JOY_BUTTON_Y)
	_check("Y gives it to Sam", "plays Sam" in main._pads_label.text)
	await _button(7, JOY_BUTTON_Y)
	await _button(7, JOY_BUTTON_DPAD_UP)
	var focused := get_viewport().gui_get_focus_owner() as Button
	_check("the d-pad moves through the menu", focused and focused.text != "Start the night")
	await _button(7, JOY_BUTTON_DPAD_DOWN)

	await _button(7, JOY_BUTTON_A)
	var game: Game = main.game
	_check("A starts the night", game.running)
	var sam: Parent = game.parents[0]
	var alex: Parent = game.parents[1]
	_stand(alex, game.station("diapers"), Vector3(0, 0, 1))
	await _wait(0.1)
	_check("that A isn't also a use", alex.held == Items.NONE)
	await _button(7, JOY_BUTTON_A)
	_check("A uses things, for Alex only", alex.held == Items.DIAPER and sam.held == Items.NONE)

	var alex_from := alex.position
	var sam_from := sam.position
	_stick(7, JOY_AXIS_LEFT_Y, 1.0)
	await _wait(0.3)
	await _button(7, JOY_BUTTON_B)
	_check("B dashes", alex._dash_wait > 0.0)
	_stick(7, JOY_AXIS_LEFT_Y, 0.0)
	_check("the stick moves only Alex", alex.position.z > alex_from.z + 0.8 and sam.position == sam_from)
	await _wait(0.3)
	_stick(7, JOY_AXIS_LEFT_X, 0.15)
	alex_from = alex.position
	await _wait(0.3)
	_check("stick drift is ignored", alex.position.distance_to(alex_from) < 0.05)
	_stick(7, JOY_AXIS_LEFT_X, 0.0)

	await _button(7, JOY_BUTTON_START)
	_check("Start pauses", main._paused)
	alex._dash_wait = 0.0
	_stick(7, JOY_AXIS_LEFT_Y, -1.0)
	_pad_button(7, JOY_BUTTON_B, true)
	await _wait(0.2)
	_check("B resumes", not main._paused)
	_check("without dashing", alex._dash_wait == 0.0)
	_pad_button(7, JOY_BUTTON_B, false)
	_stick(7, JOY_AXIS_LEFT_Y, 0.0)
	await _wait(0.1)
	Controls.pretend_pads = []
	Input.joy_connection_changed.emit(7, false)
	await _wait(0.1)
	_check("unplugging pauses", main._paused)
	await _shoot("unplugged")
	main._resume()
	Controls.pretend_pads = [9]
	Input.joy_connection_changed.emit(9, true)
	_check("a replacement gamepad gets Alex back", Controls.parent_of(9) == 1)
	Controls.pretend_pads = [3, 9]
	Input.joy_connection_changed.emit(3, true)
	_check("a second one gets Sam, and Alex's stays", Controls.parent_of(3) == 0 and Controls.parent_of(9) == 1)
	Controls.pretend_pads = [3]
	Input.joy_connection_changed.emit(9, false)
	await _wait(0.1)
	_check("losing an idle gamepad neither pauses nor moves Sam's", not main._paused and Controls.parent_of(3) == 0)

	Controls.pretend_pads = [7, 8]
	main.play()
	await _wait(0.1)
	sam = main.game.parents[0]
	alex = main.game.parents[1]
	sam_from = sam.position
	alex_from = alex.position
	_stick(7, JOY_AXIS_LEFT_X, -1.0)
	_stick(8, JOY_AXIS_LEFT_X, 1.0)
	await _wait(0.4)
	_stick(7, JOY_AXIS_LEFT_X, 0.0)
	_stick(8, JOY_AXIS_LEFT_X, 0.0)
	_check("two gamepads drive one parent each", sam.position.x < sam_from.x - 0.8 and alex.position.x > alex_from.x + 0.8)

	main.choice.one_player = true
	main.play()
	await _wait(0.1)
	await _button(8, JOY_BUTTON_Y)
	_check("Y switches parent in one-player mode", main.game.active == 1)
	_check("hints name gamepad buttons", Controls.pad_in_use)
	await _press(KEY_W)
	_check("until a key is pressed", not Controls.pad_in_use)
	Controls.pretend_pads = []
	main.choice = NightSetup.new()


func _pad_button(pad: int, button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = pad
	event.button_index = button
	event.pressed = down
	event.pressure = 1.0 if down else 0.0
	Input.parse_input_event(event)


func _button(pad: int, button: JoyButton) -> void:
	_pad_button(pad, button, true)
	await _wait(0.08)
	_pad_button(pad, button, false)
	await _wait(0.08)


func _stick(pad: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = pad
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _stand(p: Parent, thing: Node3D, offset: Vector3) -> void:
	p.global_position = thing.global_position + offset
	p.global_position.y = 0.0
	p.face(-offset.normalized())


func _check(what: String, passed: bool) -> void:
	print("  ok    " if passed else "  FAIL  ", what)
	failures += 0 if passed else 1


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.device = 16 # what a real keyboard sends
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _press(code: Key) -> void:
	_key(code, true)
	await _wait(0.08)
	_key(code, false)
	await _wait(0.08)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func _shoot(label: String) -> void:
	if shots:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, label])
