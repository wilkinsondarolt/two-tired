class_name Parent
extends CharacterBody3D
## A tired parent. The game (or a test) fills in `move`, `tap_interact` and
## `tap_dash` every physics frame; everything else happens here.

enum State { FREE, WORKING, RESTING, BURNED_OUT }

const SPEED := 4.3
const DASH_SPEED := 10.0
const REACH := 1.45
const BURNOUT_TIME := 7.0
const AFTER_BURNOUT := 55.0
const FRAZZLED := 70.0
const HUG_RELIEF := 12.0
const ROCK_TIME := 5.0
const EAT_TIME := 4.0
const EAT_RELIEF := 9.0
const NURSE_TIME := 10.0
const NURSE_RELIEF := 2.0
## Fresh from the bathroom, stress climbs at this rate for a while.
const FRESH_RATE := 0.5
const FACE_FRESH := 15.0
const BATH_FRESH := 40.0

var game: Game
var index := 0
## "mom" or "dad"; it only picks their usual look.
var role := ""
var pname := ""
var color := Color.WHITE

var move := Vector2.ZERO
var tap_interact := false
var tap_dash := false

## Online: somebody else's feet. `far_spot` and `far_angle` say where they are.
var driven := false
var far_spot := Vector3.ZERO
var far_angle := 0.0
## Counts the times the game itself put this parent somewhere, so older news
## about where they walked can be told apart.
var moves := 0

var state := State.FREE
var held := Items.NONE
var stress := 10.0
## Seconds left of feeling fresh.
var fresh := 0.0
var target: Node3D
var target_offer: Offer
var work_left := 0.0
var work_total := 0.0
var work_text := ""
var seat: Station
## Time spent on what the seat is for: baby care ("feed", "burp" or "cuddle")
## the bathroom ("tub" or "toilet"), or a meal ("eat").
var care := ""
var care_time := 0.0
var stats := {"chores": 0, "fights": 0, "burnouts": 0}

var _facing := Vector3(0, 0, 1)
var _steps := 0.0
var _dash := 0.0
var _dash_wait := 0.0
var _busy_time := 0.0
var _stick_released := false
var _stand_spot := Vector3.ZERO
var _burnout_left := 0.0
var _shape: CollisionShape3D
var _model: Node3D
var _hands: Array[MeshInstance3D] = []
var _feet: Array[MeshInstance3D] = []
var _eyes: Array[MeshInstance3D] = []
var _held_node: Node3D


func setup(p_game: Game, p_index: int, p_role: String, p_name: String, look: Dictionary, cell: Vector2i) -> void:
	game = p_game
	index = p_index
	role = p_role
	pname = p_name
	position = House.to_world(cell)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_shape = CollisionShape3D.new()
	_shape.shape = CapsuleShape3D.new()
	_shape.shape.radius = 0.3
	_shape.shape.height = 1.0
	_shape.position.y = 0.5
	add_child(_shape)
	build_model(look)


func build_model(look: Dictionary) -> void:
	color = Looks.SHIRTS[look.shirt]
	var skin: Color = Looks.SKINS[look.skin]
	var hair: Color = Looks.HAIR_COLORS[look.hair_color]
	_model = Node3D.new()
	add_child(_model)
	Props.pill(_model, 0.29, 0.85, Vector3(0, 0.56, 0), color)
	Props.tube(_model, 0.3, 0.07, Vector3(0, 0.5, 0), color.darkened(0.25))
	Props.ball(_model, 0.3, Vector3(0, 1.15, 0), skin)
	_add_hair(Looks.HAIRS[look.hair], hair)
	_add_face(Looks.FACES[look.face], hair)
	for x: float in [-0.11, 0.11]:
		Props.ball(_model, 0.06, Vector3(x, 1.09, 0.255), skin.lerp(Color("8051ac"), 0.5), Vector3(1, 0.7, 0.5))
		_eyes.append(Props.ball(_model, 0.042, Vector3(x, 1.14, 0.28), Color("2c2433")))
	for x: float in [-0.33, 0.33]:
		_hands.append(Props.ball(_model, 0.09, Vector3(x, 0.62, 0.1), skin))
		_feet.append(Props.ball(_model, 0.12, Vector3(x * 0.45, 0.08, 0.03), color.darkened(0.45), Vector3(1, 0.7, 1.4)))


func _add_hair(style: String, hair: Color) -> void:
	if style == "Bald":
		return
	Props.ball(_model, 0.31, Vector3(0, 1.23, -0.06), hair)
	match style:
		"Bun":
			Props.ball(_model, 0.15, Vector3(0, 1.56, -0.1), hair)
		"Long":
			Props.pill(_model, 0.22, 0.72, Vector3(0, 1.0, -0.2), hair)
			for x: float in [-0.25, 0.25]:
				Props.pill(_model, 0.09, 0.5, Vector3(x, 1.02, -0.02), hair)
		"Short":
			for x: float in [-0.14, 0.0, 0.14]:
				Props.ball(_model, 0.1, Vector3(x, 1.48, 0.05), hair)
		"Curly":
			for i in 9:
				var a := i * TAU / 9.0
				Props.ball(_model, 0.13, Vector3(cos(a) * 0.27, 1.34 - maxf(0.0, -sin(a)) * 0.16, sin(a) * 0.2 - 0.04), hair)
			for x: float in [-0.13, 0.0, 0.13]:
				Props.ball(_model, 0.15, Vector3(x, 1.48, -0.04), hair)


func _add_face(style: String, hair: Color) -> void:
	match style:
		"Beard":
			Props.ball(_model, 0.2, Vector3(0, 0.98, 0.13), hair, Vector3(1.1, 0.65, 0.85))
		"Moustache":
			Props.box(_model, Vector3(0.2, 0.05, 0.06), Vector3(0, 1.04, 0.285), hair, 0.02)
		"Glasses":
			for x: float in [-0.11, 0.11]:
				var rim := TorusMesh.new()
				rim.inner_radius = 0.062
				rim.outer_radius = 0.082
				Props.add(_model, rim, Vector3(x, 1.14, 0.3), Color("2c2433")).rotation.x = PI / 2
			Props.box(_model, Vector3(0.07, 0.018, 0.018), Vector3(0, 1.15, 0.315), Color("2c2433"), 0.008)


func _physics_process(delta: float) -> void:
	if not game.running:
		return
	_dash_wait = maxf(0.0, _dash_wait - delta)
	fresh = maxf(0.0, fresh - delta)
	if game.puppet:
		_mirror(delta)
		return
	if move.length() < 0.2:
		_stick_released = true
	match state:
		State.FREE:
			if driven:
				_follow(delta)
			else:
				_walk(delta)
			_pick_target()
			if tap_interact:
				_interact()
		State.WORKING:
			_work(delta)
		State.RESTING:
			_rest(delta)
		State.BURNED_OUT:
			_burnout_left -= delta
			if _burnout_left <= 0.0:
				_recover()
	if state != State.BURNED_OUT:
		_feel(delta)
	_animate(delta)


## Online guests: the host decides what happens to everybody; only my own
## steps and the prompt in front of me are worked out here.
func _mirror(delta: float) -> void:
	target = null
	target_offer = null
	match state:
		State.FREE:
			if driven:
				_follow(delta)
			else:
				_walk(delta)
				_pick_target()
		State.WORKING:
			work_left = maxf(0.0, work_left - delta)
			if driven:
				_follow(delta)
		State.RESTING:
			_busy_time += delta
			care_time += delta
		State.BURNED_OUT:
			_burnout_left -= delta
	_animate(delta)


func _follow(delta: float) -> void:
	var before := position
	position = far_spot if position.distance_to(far_spot) > 2.0 else position.lerp(far_spot, 1.0 - exp(-delta * 18.0))
	velocity = (position - before) / delta
	_facing = Vector3(sin(far_angle), 0, cos(far_angle))
	_steps += velocity.length() * delta * 2.4


func jump_to_far() -> void:
	position = far_spot
	_facing = Vector3(sin(far_angle), 0, cos(far_angle))
	velocity = Vector3.ZERO


func _walk(delta: float) -> void:
	var dir := Vector3(move.x, 0, move.y).limit_length(1.0)
	if tap_dash and _dash_wait <= 0.0 and dir.length() > 0.2:
		_dash = 0.17
		_dash_wait = 0.6
		game.sfx.play("dash")
	var speed := SPEED
	if stress > FRAZZLED:
		speed *= 0.75
	if game.in_mess(global_position):
		speed *= 0.5
	if _dash > 0.0:
		_dash -= delta
		speed = DASH_SPEED
		dir = _facing if dir.length() < 0.2 else dir.normalized()
	velocity = dir * speed
	move_and_slide()
	position.y = 0.0
	_nudge(dir, delta)
	if dir.length() > 0.2:
		_facing = dir.normalized()
		_steps += delta * speed * 2.4


## Walking into the other parent pushes them along, so nobody gets boxed in.
func _nudge(dir: Vector3, delta: float) -> void:
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider() as Parent
		if other and other.state == State.FREE:
			var away := other.global_position - global_position
			away.y = 0.0
			other.move_and_collide((dir + away.normalized()).limit_length(1.0) * SPEED * 0.6 * delta)
			other.position.y = 0.0


func _pick_target() -> void:
	target = null
	target_offer = null
	var best := INF
	var probe := global_position + _facing * 0.75
	for thing in game.targets(self):
		var flat := game.nearest_point(thing, global_position) - global_position
		flat.y = 0.0
		if flat.length() > REACH or flat.length() > 0.3 and flat.normalized().dot(_facing) < 0.2:
			continue
		var here: Offer = thing.offer(self)
		if not here:
			continue
		var score := game.nearest_point(thing, probe).distance_to(probe)
		if not here.ok:
			score += 0.6
		if score < best:
			best = score
			target = thing
			target_offer = here
	# A full baby comes before putting them down, but not before a cat.
	var burp := game.baby.offer(self)
	if burp and not (target is Fight or target is Station and target.cat and not target.cat.napping()):
		target = game.baby
		target_offer = burp


func _interact() -> void:
	if not target_offer:
		return
	if not target_offer.ok:
		game.sfx.play("no")
		return
	_stick_released = false
	_busy_time = 0.0
	if target_offer.work <= 0.0:
		game.sfx.play("pick" if held == Items.NONE else "place")
		target_offer.act.call()
		return
	state = State.WORKING
	work_text = target_offer.text
	work_total = target_offer.work
	work_left = work_total
	if target is Station and target.kind == "desk":
		work_total = Station.DESK_TIME
	if target is Station:
		target.user = self


func _wants_to_leave() -> bool:
	return move.length() > 0.3 and (_stick_released or _busy_time > 0.45)


func _work(delta: float) -> void:
	_busy_time += delta
	var gone := not is_instance_valid(target) or target.is_queued_for_deletion()
	if gone or _wants_to_leave():
		_stop_work()
		return
	# Things can change mid-task (the other parent takes the baby away).
	target_offer = target.offer(self)
	var near := game.nearest_point(target, global_position).distance_to(global_position) < REACH + 0.5
	if not target_offer or not target_offer.ok or target_offer.text != work_text or not near:
		_stop_work()
		return
	var pace := delta * (0.75 if stress > FRAZZLED else 1.0)
	work_left -= pace
	if target is Station and target.kind == "desk":
		target.timer += pace
	if work_left <= 0.0:
		var act := target_offer.act
		_stop_work()
		act.call()


func _stop_work() -> void:
	if is_instance_valid(target) and target is Station and target.user == self:
		target.user = null
	state = State.FREE
	work_total = 0.0
	target = null
	target_offer = null


func rest_at(station: Station) -> void:
	state = State.RESTING
	seat = station
	seat.user = self
	care = ""
	care_time = 0.0
	_stand_spot = global_position
	moves += 1
	_shape.disabled = true
	global_position = seat.global_position
	_facing = Vector3(seat.edge().x, 0, seat.edge().y)
	velocity = Vector3.ZERO


func _rest(delta: float) -> void:
	_busy_time += delta
	if held == Items.BABY:
		_care_for_baby(delta)
		# Only the rocking chair is a place to sit and hold the baby.
		if not care and seat.kind != "rocker":
			_get_up()
			return
	elif held == Items.MEAL:
		care = "eat"
		care_time += delta
		if care_time >= EAT_TIME:
			care = ""
			hold(Items.NONE)
			game.chores.complete("cook", self, "Yum!")
	elif Station.VISIT.has(seat.kind):
		care = seat.kind
		care_time += delta
		if care_time >= _care_total():
			_finish_visit()
			return
	if _wants_to_leave() or (tap_interact and _busy_time > 0.2):
		_get_up()


func _finish_visit() -> void:
	if care == "tub":
		freshen(BATH_FRESH)
	else:
		seat.timer = Station.REFILL_TIME
		game.sfx.play("place")
		game.hud.popup(global_position, "Much better!", Hud.GREEN)
	_get_up()


func freshen(time: float) -> void:
	fresh = time
	game.sfx.play("hug")
	game.hud.popup(global_position, "Refreshed!", Hud.GREEN)


func _care_for_baby(delta: float) -> void:
	var now := ""
	if can_nurse() and game.chores.active("feed"):
		now = "feed"
	elif game.chores.active("burp"):
		now = "burp"
	elif seat.kind == "rocker" and game.chores.active("cuddle"):
		now = "cuddle"
	if now != care:
		care = now
		care_time = 0.0
	if not care:
		return
	care_time += delta
	if care_time >= _care_total():
		if care == "burp":
			game.baby.burped(self)
		else:
			game.chores.complete(care, self)
		care = ""


func _care_total() -> float:
	return Station.VISIT.get(care, {"feed": NURSE_TIME, "burp": Baby.BURP_TIME, "eat": EAT_TIME}.get(care, ROCK_TIME))


## 0..1 while nursing, burping or rocking the baby, eating or in the bathroom, or -1.
func care_progress() -> float:
	return care_time / _care_total() if state == State.RESTING and care else -1.0


func burping() -> bool:
	return held == Items.BABY and (care == "burp" and state == State.RESTING or state == State.WORKING and game.chores.active("burp"))


## Resting, with nothing else going on in that seat.
func asleep() -> bool:
	return state == State.RESTING and care_progress() < 0.0


## 0..1 while recovering from a burnout, or -1.
func recovery() -> float:
	return 1.0 - _burnout_left / BURNOUT_TIME if state == State.BURNED_OUT else -1.0


func can_nurse() -> bool:
	return game.night_setup.breastfeeds() and game.night_setup.nurses(index)


func _get_up() -> void:
	seat.user = null
	seat = null
	care = ""
	_shape.disabled = false
	global_position = _stand_spot
	far_spot = _stand_spot
	moves += 1
	state = State.FREE


func _feel(delta: float) -> void:
	var rate := game.stress_rate(self)
	if state == State.RESTING:
		var relief: float = NURSE_RELIEF if care == "feed" else EAT_RELIEF if care == "eat" else Station.REST_RATE[seat.kind]
		rate = -relief * (0.5 if game.noisy() and held != Items.BABY and not Station.VISIT.has(seat.kind) else 1.0)
	stress = clampf(stress + rate * delta, 0.0, 100.0)
	if stress >= 100.0:
		_burn_out()


func _burn_out() -> void:
	if state == State.WORKING:
		_stop_work()
	elif state == State.RESTING:
		_get_up()
	moves += 1
	far_spot = position
	state = State.BURNED_OUT
	_shape.disabled = true
	target = null
	target_offer = null
	_burnout_left = BURNOUT_TIME
	velocity = Vector3.ZERO
	stats.burnouts += 1
	game.parent_burned_out(self)


func _recover() -> void:
	state = State.FREE
	_shape.disabled = false
	stress = AFTER_BURNOUT


func hold(item: int) -> void:
	held = item
	if _held_node:
		_held_node.queue_free()
		_held_node = null
	if held != Items.NONE and held != Items.BABY:
		_held_node = Items.build(held)
		_held_node.position = Vector3(0, 0.62, 0.42)
		_model.add_child(_held_node)


## What this parent offers the other one: feed or rescue the baby in my arms,
## or a hug.
func offer(other: Parent) -> Offer:
	if held == Items.BABY and state == State.BURNED_OUT and other.held == Items.NONE:
		return Offer.yes("Take the baby", game.baby.move_to.bind(other))
	if held == Items.BABY and other.held != Items.NONE:
		return game.baby.feeding_offer(other)
	if state == State.FREE and held == Items.NONE and other.held == Items.NONE and game.hug_wait <= 0.0:
		return Offer.yes("Hug", game.hug.bind(self, other))
	return null


func baby_spot() -> Vector3:
	if burping():
		# Up against the shoulder, with a little bounce.
		return _model.to_global(Vector3(0.1, 0.84 + absf(sin(game.clock * 9.0)) * 0.05, 0.34))
	return _model.to_global(Vector3(0, 0.66, 0.36))


func facing_angle() -> float:
	return atan2(_facing.x, _facing.z)


func face(dir: Vector3) -> void:
	_facing = dir


func _animate(delta: float) -> void:
	var moving := state == State.FREE and velocity.length() > 0.5
	var swing := sin(_steps) if moving else 0.0
	_model.rotation.y = lerp_angle(_model.rotation.y, facing_angle(), minf(1.0, delta * 14.0))
	var lift := absf(sin(_steps)) * 0.07 if moving else sin(game.clock * 2.5 + index) * 0.012
	var lean := 0.0
	match state:
		State.BURNED_OUT:
			lean = -PI / 2
			lift = 0.28
		State.RESTING:
			if seat.kind == "bed":
				lean = -PI / 2
				lift = 0.72
			elif seat.kind == "tub":
				lift = -0.25
			else:
				lift = 0.22
				lean = seat.sway()
	_model.rotation.x = lerp_angle(_model.rotation.x, lean, minf(1.0, delta * 12.0))
	var forward := 0.0
	if state == State.RESTING:
		forward = {"bed": 0.85, "tub": -0.4, "dining": -0.16}.get(seat.kind, 0.12)
	_model.position = _facing * forward + Vector3(0, lift, 0)
	var shut := asleep() or state == State.BURNED_OUT
	for eye in _eyes:
		eye.scale = Vector3(1.5, 0.3, 1.0) if shut else Vector3.ONE
	var shake := sin(game.clock * 22.0) * 0.06 if state == State.WORKING else 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		if held != Items.NONE or state == State.WORKING:
			_hands[i].position = Vector3(side * 0.2, 0.68 + shake * side, 0.4)
		else:
			_hands[i].position = Vector3(side * 0.33, 0.62, 0.1 + swing * side * 0.16)
		_feet[i].position.z = 0.03 - swing * side * 0.17
