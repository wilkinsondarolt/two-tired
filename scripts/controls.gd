class_name Controls
## Keyboard and gamepad input for both parents.
##
## Two players: the keyboard is split, a single gamepad also drives Alex, and
## with two gamepads each parent gets one. Y on the title swaps them.
## One player or a solo parent: every device drives the active parent, and swap changes who it is.

const KEYS := {
	"p1_left": [KEY_A], "p1_right": [KEY_D], "p1_up": [KEY_W], "p1_down": [KEY_S],
	"p1_use": [KEY_E, KEY_SPACE], "p1_dash": [KEY_Q],
	"p2_left": [KEY_LEFT], "p2_right": [KEY_RIGHT], "p2_up": [KEY_UP], "p2_down": [KEY_DOWN],
	"p2_use": [KEY_ENTER, KEY_KP_ENTER], "p2_dash": [KEY_SHIFT],
	"swap": [KEY_TAB], "pause": [KEY_ESCAPE, KEY_P], "mute": [KEY_M], "fullscreen": [KEY_F11],
}

const ANY_DEVICE := -1
const USE: Array[JoyButton] = [JOY_BUTTON_A]
const DASH: Array[JoyButton] = [JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER]
const SWAP: Array[JoyButton] = [JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER]

## Swaps which parent each gamepad drives (Y on the title screen).
static var flipped := false
## Whether the last input came from a gamepad, to word the hints.
static var pad_in_use := false
static var pretend_pads: Array[int] = []

static var _pad_was := {}
static var _quiet_until := 0
static var _night_on := false
static var _seats := {}
static var _used := {}


static func register() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			event.device = ANY_DEVICE
			InputMap.action_add_event(action, event)
	# Godot's menus answer to the stick and d-pad, but not to A.
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	accept.device = ANY_DEVICE
	if not InputMap.action_has_event("ui_accept", accept):
		InputMap.action_add_event("ui_accept", accept)


## The connected gamepads, in order. Tests add pretend ones.
static func pads() -> Array[int]:
	var found := Input.get_connected_joypads()
	found.append_array(pretend_pads)
	return found


## Which parent (0 or 1) a gamepad drives when two people play, or -1.
static func parent_of(pad: int) -> int:
	if _night_on:
		return _seats.get(pad, -1)
	var all := pads()
	var i := all.find(pad)
	if i < 0 or i > 1:
		return -1
	var parent := i if all.size() > 1 else 1
	return 1 - parent if flipped else parent


## Fixes who drives whom for the night, so plugging in or losing a gamepad
## doesn't hand somebody's parent to the other player.
static func start_night() -> void:
	_night_on = false
	var seats := {}
	for pad in pads():
		if parent_of(pad) >= 0:
			seats[pad] = parent_of(pad)
	_seats = seats
	_used.clear()
	_night_on = true


static func end_night() -> void:
	_night_on = false


## A gamepad that shows up mid-night takes a parent without one, Alex first.
static func plugged(pad: int) -> void:
	if not _night_on or _seats.has(pad):
		return
	for parent: int in [0, 1] if flipped else [1, 0]:
		if not _seats.values().has(parent):
			_seats[pad] = parent
			return


## Returns whether somebody was playing with it.
static func unplugged(pad: int) -> bool:
	_seats.erase(pad)
	return _used.erase(pad)


## Forget presses made in a menu, so the button that closed it isn't also a
## "use" in the game. Each button counts again once it has been let go.
static func hush() -> void:
	_quiet_until = Engine.get_physics_frames() + 2
	for pad in pads():
		for button: JoyButton in USE + DASH + SWAP:
			_pad_was[[pad, button]] = true


static func read(game: Game) -> void:
	# Everything in reach plays one parent, unless two people share the screen.
	var shared := _shared(game)
	var hands: Array[Dictionary] = [_keys("p1"), _keys("p2")]
	for pad in pads():
		var state := _pad(pad)
		var plays := shared or parent_of(pad) >= 0
		if plays and (state.move.length() > 0.5 or state.use or state.dash or state.swap):
			pad_in_use = true
			_used[pad] = true
		if shared:
			_merge(hands[0], state)
		elif parent_of(pad) >= 0:
			_merge(hands[parent_of(pad)], state)
	_merge(hands[0], Touch.read())
	if shared:
		_merge(hands[0], hands[1])
	if game.seat >= 0:
		hands[1] = _idle().merged(game.far_hands, true)
		game.far_hands.merge({"use": false}, true)
		if game.seat == 1:
			hands.reverse()
	if game.solo:
		if Input.is_action_just_pressed("swap") or hands[0].swap:
			game.active = 1 - game.active
			game.sfx.play("swap")
			hands[0].use = false
		hands[1] = _idle()
		if game.active == 1:
			hands.reverse()
	for i in game.parents.size():
		game.parents[i].move = hands[i].move
		game.parents[i].tap_interact = hands[i].use
		game.parents[i].tap_dash = hands[i].dash


## Shakes the gamepads of one parent, or every gamepad when p is null.
static func rumble(game: Game, p: Parent, strength: float, seconds: float) -> void:
	for pad in pads():
		var theirs := not p or (game.plays(p) if _shared(game) else parent_of(pad) == p.index)
		if theirs:
			Input.start_joy_vibration(pad, strength, strength, seconds)


static func _shared(game: Game) -> bool:
	return game.solo or game.seat >= 0 or game.night_setup.is_lone()


static func _idle() -> Dictionary:
	return {"move": Vector2.ZERO, "use": false, "dash": false, "swap": false}


static func _keys(who: String) -> Dictionary:
	var awake := Engine.get_physics_frames() >= _quiet_until
	return {
		"move": Input.get_vector(who + "_left", who + "_right", who + "_up", who + "_down"),
		"use": awake and Input.is_action_just_pressed(who + "_use"),
		"dash": awake and Input.is_action_just_pressed(who + "_dash"),
		"swap": false,
	}


static func _pad(device: int) -> Dictionary:
	var stick := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	if stick.length() < 0.25:
		stick = Vector2(
			float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT)),
			float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP)))
	return {
		"move": stick,
		"use": _pressed(device, USE),
		"dash": _pressed(device, DASH),
		"swap": _pressed(device, SWAP),
	}


static func _pressed(device: int, buttons: Array[JoyButton]) -> bool:
	var fresh := false
	for button in buttons:
		var key := [device, button]
		var down := Input.is_joy_button_pressed(device, button)
		if down and not _pad_was.get(key, false):
			fresh = true
		_pad_was[key] = down
	return fresh


static func _merge(into: Dictionary, other: Dictionary) -> void:
	if other.move.length() > into.move.length():
		into.move = other.move
	for key: String in ["use", "dash", "swap"]:
		into[key] = into[key] or other[key]
