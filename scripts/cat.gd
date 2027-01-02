class_name Cat
extends Node3D
## Wanders, naps on the sofa or the bed, eats, uses its litter box, climbs the counters to push things off,
## and now and then picks a fight with the other cat.

enum Mood { ROAM, SNEAK, JUMP_UP, PAW, JUMP_DOWN, ERRAND, EAT, DIG, NAP, ZOOM }
## The parts a coat is painted on, in the order coat.gdshader counts them.
enum CoatPart { BODY, HEAD, TAIL, BACK_LEG, FRONT_LEG, MUZZLE }

const COAT := preload("res://scripts/coat.gdshader")
## The white of a sialata, whose markings color goes to its dark points.
const WHITE := Color("f6f0e8")
const WALK := 1.5
const RUN := 4.5
const SNEAK_SPEED := 2.6
const ZOOM_SPEED := 6.0
## Corners of the house to race to before it's over.
const ZOOM_LEGS := 4
## What a cat racing between your feet does to your nerves.
const STARTLE := 5.0
const JUMP_TIME := 0.35
const PAW_TIME := 3.5
const EAT_TIME := 3.0
const DIG_TIME := 3.0
const COUNTER_TOP := 0.81
const SOFA_TOP := 0.5
const BED_TOP := 0.55
const NAP_TIME := Vector2(8.0, 14.0)
const SHOO_POINTS := 5

var game: Game
var cname := ""
## Which dish and which box are its own.
var index := 0
## The chores it still has to cause, and the one it is on: "cats", "litter" or "nap".
var needs: Array[String] = []
var errand := ""
var fighting := false
var mood := Mood.ROAM
## The station this cat is after or standing on.
var perch: Station

## Online guests: where the host last saw it.
var far_spot := Vector3.ZERO
var far_angle := 0.0
var walking := false

var _path: Array[Vector3] = []
var _speed := WALK
var _pause := 1.0
var _steps := 0.0
var _mood_time := 0.0
var _jump_from := Vector3.ZERO
var _jump_to := Vector3.ZERO
var _model: Node3D
var _legs: Array[MeshInstance3D] = []
var _tail: Node3D
var _head: Node3D
var _eyes: Array[MeshInstance3D] = []
## The colored part of the eyes, for cats that show any.
var _irises: Array[MeshInstance3D] = []
var _nap_left := 0.0
## The parents this race already went past.
var _startled: Array[Parent] = []


func setup(p_game: Game, p_name: String, look: Dictionary, cell: Vector2i) -> void:
	game = p_game
	cname = p_name
	position = House.to_world(cell)
	build_model(look)


func build_model(look: Dictionary) -> void:
	var fur: Color = Looks.FURS[look.fur]
	var marks: Color = Looks.MARKINGS[look.marks]
	var pattern: String = Looks.PATTERNS[look.pattern]
	var sialata := pattern == "Sialata"
	var belly := marks if pattern in ["Light belly", "Tuxedo"] else (WHITE if sialata else fur)
	var paws := marks if pattern in ["Light belly", "Points"] else fur
	var points := marks if pattern in ["Points", "Sialata"] else fur
	var tabby := pattern == "Tabby"
	var tuxedo := pattern == "Tuxedo"
	var muzzle := paws if paws != fur else fur.lightened(0.3)
	if tabby:
		belly = fur.lerp(Color("e8c590"), 0.3)
		muzzle = fur.lerp(Color("f0d2a4"), 0.6)
	if tuxedo:
		muzzle = marks
	elif sialata:
		muzzle = WHITE
	var iris: Color = Looks.EYES[look.eyes]
	var has_iris: bool = look.eyes > 0
	_model = Node3D.new()
	add_child(_model)
	var body := Props.pill(_model, 0.15, 0.56, Vector3(0, 0.27, 0), fur)
	body.rotation.x = PI / 2
	Props.ball(_model, 0.12, Vector3(0, 0.21, 0.05), belly, Vector3(0.9, 0.8, 1.5))
	_head = Node3D.new()
	_model.add_child(_head)
	var face := Props.ball(_head, 0.17, Vector3(0, 0.42, 0.31), fur)
	# Lighter than the fur when nothing else marks it, so the face still reads.
	var snout := Props.ball(_head, 0.08, Vector3(0, 0.37, 0.44), muzzle, Vector3(1, 0.7, 0.7))
	Props.ball(_head, 0.022, Vector3(0, 0.4, 0.495), Color("a4594a") if tabby else (points.darkened(0.3) if tuxedo or sialata else Color("f2758a")))
	for x: float in [-0.09, 0.09]:
		var ear := marks if pattern == "Patches" and x > 0.0 else points
		Props.tube(_head, 0.065, 0.14, Vector3(x * 1.1, 0.59, 0.3), ear, 0.005)
		if has_iris:
			_irises.append(Props.ball(_head, 0.042, Vector3(x * 0.8, 0.46, 0.434), iris))
		_eyes.append(Props.ball(_head, 0.029 if has_iris else 0.03, Vector3(x * 0.8, 0.46, 0.455), Color("2c2433")))
		for z: float in [-0.17, 0.17]:
			_legs.append(Props.ball(_model, 0.06, Vector3(x, 0.07, z), paws, Vector3(1, 1.3, 1)))
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.34, -0.26)
	_model.add_child(_tail)
	var tail := Props.pill(_tail, 0.045, 0.45, Vector3(0, 0.18, -0.05), points)
	tail.rotation.x = -0.3
	if pattern in ["Stripes", "Patches", "Tabby", "Tuxedo", "Sialata"]:
		_paint(body, CoatPart.BODY, look.pattern, fur, marks, muzzle)
		_paint(face, CoatPart.HEAD, look.pattern, fur, marks, muzzle)
		if pattern in ["Stripes", "Tabby", "Sialata"]:
			_paint(tail, CoatPart.TAIL, look.pattern, fur, marks, muzzle)
	if tabby or tuxedo or sialata:
		for leg in _legs:
			_paint(leg, CoatPart.FRONT_LEG if leg.position.z > 0.0 else CoatPart.BACK_LEG, look.pattern, fur, marks, muzzle)
	if sialata:
		_paint(snout, CoatPart.MUZZLE, look.pattern, fur, marks, muzzle)
		# The left front leg is all white.
		_legs[3].material_override = Props.mat(WHITE)
	if tabby or sialata:
		for x: float in [-0.099, 0.099]:
			Props.tube(_head, 0.036, 0.09, Vector3(x, 0.58, 0.332), points.lerp(Color("d9a596"), 0.6 if tabby else 0.4), 0.004)
	var collar: Color = Looks.COLLARS[look.collar]
	if collar.a > 0.0:
		Props.tube(_model, 0.15, 0.045, Vector3(0, 0.345, 0.2), collar).rotation.x = 0.95
		Props.ball(_model, 0.035, Vector3(0, 0.235, 0.3), Color("f7cf5e"))


## Paints the markings of this look on one part of the cat.
func _paint(node: MeshInstance3D, part: CoatPart, pattern: int, fur: Color, marks: Color, pale: Color) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = COAT
	paint.set_shader_parameter("part", part)
	paint.set_shader_parameter("pattern", pattern)
	paint.set_shader_parameter("fur", fur)
	paint.set_shader_parameter("marks", marks)
	paint.set_shader_parameter("pale", pale)
	node.material_override = paint



func go_to(cell: Vector2i, running := false) -> void:
	_speed = RUN if running else WALK
	_path.clear()
	for step in game.nav.get_id_path(House.to_cell(position), cell):
		_path.append(House.to_world(step))
	if _path.size() > 1:
		_path.pop_front()


func arrived() -> bool:
	return not walking if game.puppet else _path.is_empty()


func _physics_process(delta: float) -> void:
	visible = not fighting
	if fighting or not game.running:
		return
	_mood_time += delta
	if game.puppet:
		_mirror(delta)
		return
	match mood:
		Mood.ROAM, Mood.SNEAK, Mood.ERRAND:
			_wander(delta)
		Mood.ZOOM:
			_wander(delta)
			_startle()
		Mood.JUMP_UP, Mood.JUMP_DOWN:
			_jump()
		Mood.PAW:
			_paw()
		Mood.EAT:
			_eat()
		Mood.NAP:
			_nap_left -= delta
			if _nap_left <= 0.0:
				_jump_off()
		Mood.DIG:
			if _mood_time >= DIG_TIME:
				_finish_errand()
	_animate()


func _mirror(delta: float) -> void:
	position = far_spot if position.distance_to(far_spot) > 2.0 else position.lerp(far_spot, 1.0 - exp(-delta * 14.0))
	_model.rotation.y = lerp_angle(_model.rotation.y, far_angle, minf(1.0, delta * 14.0))
	if walking:
		_steps += delta * _speed * 5.0
	if mood == Mood.PAW and perch:
		perch.push(paw_progress())
	elif mood == Mood.EAT and perch:
		perch.graze(index, minf(1.0, _mood_time / EAT_TIME))
	_animate()


func _wander(delta: float) -> void:
	if _path.is_empty():
		if mood == Mood.SNEAK:
			_climb()
			return
		if mood == Mood.ERRAND:
			if perch:
				_begin_errand()
			else:
				_become(Mood.ROAM)
			return
		if mood == Mood.ZOOM:
			# All that energy has to end somewhere.
			_become(Mood.ROAM)
			game.cats.tempt(self)
			return
		_pause -= delta
		if _pause <= 0.0 and not game.cats.hunting():
			_pause = randf_range(1.5, 5.0)
			go_to(game.open_cells.pick_random())
	else:
		var step := _path[0] - position
		if step.length() < 0.08:
			_path.pop_front()
		else:
			position = position.move_toward(_path[0], _speed * delta)
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(step.x, step.z), minf(1.0, delta * 10.0))
			_steps += delta * _speed * 5.0


func run_errand(what: String) -> void:
	errand = what
	if what == "cats":
		perch = game.station("bowl")
	else:
		perch = game.stations.filter(func(s: Station) -> bool: return s.kind == "litter")[index]
	_become(Mood.ERRAND)
	go_to(_below_perch())
	_path.append(perch.cat_spot(index))
	_speed = SNEAK_SPEED


## Heads for a soft spot to sleep a while.
func nap_on(station: Station) -> void:
	errand = "nap"
	perch = station
	_become(Mood.ERRAND)
	go_to(_below_perch())


func napping() -> bool:
	return mood == Mood.NAP


func wake() -> void:
	game.sfx.play("meow")
	_jump_off()


func _begin_errand() -> void:
	if errand == "nap":
		# Somebody may have sat down there first.
		if perch.user or perch.cat:
			perch = null
			errand = ""
			_become(Mood.ROAM)
			return
		perch.cat = self
		_jump_from = position
		_jump_to = perch.to_global(Vector3(0, SOFA_TOP, 0.08) if perch.kind == "sofa" else Vector3(0, BED_TOP, 0.5))
		_become(Mood.JUMP_UP)
		return
	if perch.kind == "bowl":
		var out := perch.edge()
		_model.rotation.y = atan2(-out.x, -out.y)
		_become(Mood.EAT)
	else:
		_become(Mood.DIG)


func _eat() -> void:
	perch.graze(index, minf(1.0, _mood_time / EAT_TIME))
	if _mood_time >= EAT_TIME:
		_finish_errand()


## The chore appears once the last cat is done.
func _finish_errand() -> void:
	var done := errand
	errand = ""
	if done == "cats":
		perch.fill_bowl(perch.stock & ~(1 << index))
	else:
		perch.soil()
	if not game.cats.busy_with(done):
		game.chores.add(done)
	# Back onto open floor first; the box itself is no place to plan a walk from.
	_path.assign([House.to_world(_below_perch())])
	perch = null
	_become(Mood.ERRAND)


## Races around the house for no reason at all.
func zoom() -> void:
	_become(Mood.ZOOM)
	_startled.clear()
	_path.clear()
	_speed = ZOOM_SPEED
	var from := House.to_cell(position)
	for i in ZOOM_LEGS:
		var far := game.open_cells.filter(func(cell: Vector2i) -> bool: return Vector2(cell - from).length() > 5.0)
		var next: Vector2i = far.pick_random()
		for step in game.nav.get_id_path(from, next):
			_path.append(House.to_world(step))
		from = next
	game.sfx.play("meow")


func _startle() -> void:
	for p in game.parents:
		if p in _startled or p.state in [Parent.State.RESTING, Parent.State.BURNED_OUT] or p.position.distance_to(position) > 0.7:
			continue
		_startled.append(p)
		p.stress = minf(99.0, p.stress + STARTLE)
		game.hud.popup(p.position, "Whoa, %s!", Hud.AMBER, cname)


## Heads for a station to push something off it.
func sneak_to(station: Station) -> void:
	errand = ""
	perch = station
	_become(Mood.SNEAK)
	go_to(_below_perch())
	_speed = SNEAK_SPEED


func _below_perch() -> Vector2i:
	return perch.front_cell()


func _become(next: Mood) -> void:
	mood = next
	_mood_time = 0.0


## Someone may have emptied the spot, or be working there, by the time it arrives.
func _climb() -> void:
	if perch.user or perch.cat or not perch.tempting():
		perch = null
		_become(Mood.ROAM)
		return
	perch.cat = self
	var out := Vector3(perch.edge().x, 0, perch.edge().y)
	# Beside the item, half turned towards it.
	var side := Vector3(absf(out.z), 0, absf(out.x))
	_jump_from = position
	_jump_to = perch.position + side * 0.34 - out * 0.08 + Vector3(0, COUNTER_TOP, 0)
	_model.rotation.y = atan2(-out.x, -out.z)
	_become(Mood.JUMP_UP)
	game.sfx.play("meow")


func _jump() -> void:
	var t := minf(1.0, _mood_time / JUMP_TIME)
	position = _jump_from.lerp(_jump_to, t)
	position.y += sin(t * PI) * 0.35
	if t < 1.0:
		return
	if mood == Mood.JUMP_UP:
		var out := Vector3(perch.edge().x, 0, perch.edge().y)
		var look := out - Vector3(absf(out.z), 0, absf(out.x)) * 0.6
		_model.rotation.y = atan2(look.x, look.z)
		if errand == "nap":
			# Across the seat, one side to the room.
			_model.rotation.y = atan2(out.x, out.z) + PI / 2
			_nap_left = randf_range(NAP_TIME.x, NAP_TIME.y)
			_become(Mood.NAP)
		else:
			_become(Mood.PAW)
		return
	perch = null
	_become(Mood.ROAM)
	var far := game.open_cells.filter(func(cell: Vector2i) -> bool:
		return House.to_world(cell).distance_to(position) > 4.0)
	go_to(far.pick_random(), true)


func _paw() -> void:
	perch.push(paw_progress())
	if _mood_time >= PAW_TIME:
		perch.knock_off()
		game.hud.popup(position, "Bad %s!", Hud.RED, cname)
		_jump_off()


## 0..1 while pushing something towards the edge, or -1.
func paw_progress() -> float:
	return minf(1.0, _mood_time / PAW_TIME) if mood == Mood.PAW else -1.0


func shoo(p: Parent) -> void:
	perch.stop_pushing()
	game.add_score(SHOO_POINTS, p.global_position, "Shoo!")
	_jump_off()


func _jump_off() -> void:
	errand = ""
	perch.cat = null
	_jump_from = position
	_jump_to = House.to_world(_below_perch())
	_model.rotation.y = atan2(perch.edge().x, perch.edge().y)
	_become(Mood.JUMP_DOWN)


func _animate() -> void:
	for i in _legs.size():
		var side := 1.0 if i in [0, 3] else -1.0
		_legs[i].position.y = 0.07 + (maxf(0.0, sin(_steps) * side) * 0.07 if not arrived() else 0.0)
	# Head down in the dish, or bottom down in the box.
	var tilt := 0.0
	if mood == Mood.EAT:
		tilt = 0.3 + sin(game.clock * 9.0) * 0.06
	elif mood == Mood.DIG:
		tilt = -0.28
	_model.rotation.x = tilt
	_curl_up(mood == Mood.NAP)
	if mood == Mood.DIG and _mood_time > DIG_TIME * 0.6:
		# And cover it up after.
		_legs[1].position = Vector3(-0.09, 0.1, 0.22 + sin(game.clock * 16.0) * 0.1)
	elif mood == Mood.PAW:
		# One front paw taps at the item.
		var tap := absf(sin(game.clock * 6.0))
		_legs[1].position = Vector3(-0.12, 0.16 + tap * 0.1, 0.24 + tap * 0.14)
	else:
		_legs[1].position = Vector3(-0.09, _legs[1].position.y, 0.17)
	if mood != Mood.NAP:
		_tail.rotation.z = sin(game.clock * 3.0 + position.x) * 0.35


## Belly down, head on its paws, tail around it, and breathing slowly.
func _curl_up(curled: bool) -> void:
	var breath := sin(game.clock * 2.0) * 0.025
	_model.position.y = -0.11 if curled else 0.0
	_model.scale = Vector3(1.25 + breath, 0.95 + breath, 0.85) if curled else Vector3.ONE
	_head.position = Vector3(0.06, -0.17, 0) if curled else Vector3.ZERO
	_head.rotation = Vector3(0, -0.9, 0) if curled else Vector3.ZERO
	for eye in _eyes:
		eye.scale = Vector3(1.3, 0.25, 1.0) if curled else Vector3.ONE
	for iris in _irises:
		iris.visible = not curled
	_tail.position = Vector3(-0.14, 0.12, -0.26) if curled else Vector3(0, 0.34, -0.26)
	_tail.rotation = Vector3(PI / 2, -0.5, 0) if curled else Vector3(0, 0, _tail.rotation.z)
