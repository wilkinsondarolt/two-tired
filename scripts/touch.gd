class_name Touch
extends Control
## A thumb stick and buttons for phones and tablets. The stick appears under
## whichever finger lands on the left half.

const STICK := 64.0
const DEAD := 0.18
## Fingers are wider than they look.
const SLACK := 1.25

## Whether to show it. Phones start with it; elsewhere the first touch turns it
## on, unless somebody switched it off.
static var on := false
static var _chosen := false

static var _move := Vector2.ZERO
static var _taps := {}

var main: Node

var _stick_finger := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
## Which finger holds which button.
var _held := {}
var _font: Font


static func detect() -> void:
	on = OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")


static func choose(to: bool) -> void:
	on = to
	_chosen = true


## What the thumbs are doing, in the same form as a gamepad. Taps count once.
static func read() -> Dictionary:
	var hands := {"move": _move, "use": _taps.has("use"), "dash": _taps.has("dash"), "swap": _taps.has("swap")}
	_taps.clear()
	return hands


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = Hud.bolder(get_theme_default_font(), 600)


func playing() -> bool:
	return on and main.game.running and not main._paused


## A phone held upright shows the house too small to play.
func upright() -> bool:
	return on and size.y > size.x


func _process(_delta: float) -> void:
	if not playing() and (_stick_finger >= 0 or not _held.is_empty() or _move):
		_let_go()
	if upright() and main.game.running and not main._paused:
		main._pause()
	queue_redraw()


func _let_go() -> void:
	_stick_finger = -1
	_held.clear()
	_taps.clear()
	_move = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not on and not _chosen:
		on = true
		main.touch_changed()
	if not playing():
		return
	if event is InputEventScreenTouch:
		var spot: Vector2 = make_input_local(event).position
		if event.pressed:
			_press(event.index, spot)
		elif event.index == _stick_finger:
			_stick_finger = -1
			_move = Vector2.ZERO
		else:
			_held.erase(event.index)
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_push(make_input_local(event).position)


func _press(finger: int, spot: Vector2) -> void:
	for entry: Dictionary in _buttons():
		if spot.distance_to(entry.at) < entry.size * SLACK:
			_held[finger] = entry.name
			if entry.name == "pause":
				main._pause()
			else:
				_taps[entry.name] = true
			return
	if spot.x < size.x * 0.5 and _stick_finger < 0:
		_stick_finger = finger
		_center = Vector2(clampf(spot.x, STICK, size.x), clampf(spot.y, STICK, size.y - STICK))
		_push(spot)


func _push(spot: Vector2) -> void:
	var pull := ((spot - _center) / STICK).limit_length(1.0)
	_knob = pull * STICK
	_move = pull if pull.length() > DEAD else Vector2.ZERO


func _buttons() -> Array[Dictionary]:
	var found: Array[Dictionary] = [
		{"name": "use", "text": "Use", "at": size - Vector2(78, 88), "size": 54.0},
		{"name": "dash", "text": "Dash", "at": size - Vector2(184, 128), "size": 37.0},
		{"name": "pause", "text": "", "at": Vector2(size.x - 42, 106), "size": 22.0},
	]
	if main.game.solo:
		found.append({"name": "swap", "text": "Switch", "at": size - Vector2(70, 204), "size": 37.0})
	return found


func _draw() -> void:
	if upright():
		draw_rect(Rect2(Vector2.ZERO, size), Hud.INK)
		_word(size * 0.5, tr("Turn your phone sideways"), 56, Hud.PAPER)
		return
	if not playing():
		return
	var resting := _stick_finger < 0
	var center := Vector2(112, size.y - 116) if resting else _center
	draw_circle(center, STICK, Color(Hud.INK, 0.35 if resting else 0.5))
	draw_arc(center, STICK, 0, TAU, 48, Color(Hud.PAPER, 0.55), 3.0, true)
	draw_circle(center + (Vector2.ZERO if resting else _knob), 27, Color(Hud.PAPER, 0.6 if resting else 0.9))
	var me: Parent = main.game.mine()
	for entry: Dictionary in _buttons():
		var down: bool = _held.values().has(entry.name)
		var color := Color(me.color if entry.name == "use" else Hud.INK, 0.95 if down else 0.72)
		draw_circle(entry.at, entry.size, color)
		draw_arc(entry.at, entry.size, 0, TAU, 48, Color(Hud.PAPER, 0.9 if down else 0.6), 3.0, true)
		if entry.name == "pause":
			for x: float in [-9.0, 3.0]:
				draw_rect(Rect2(entry.at + Vector2(x, -9), Vector2(6, 18)), Hud.PAPER)
		else:
			_word(entry.at, tr(entry.text), 24 if entry.name == "use" else 17, Color.WHITE)


func _word(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(_font, at + Vector2(-wide * 0.5, font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
