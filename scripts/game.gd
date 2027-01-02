class_name Game
extends Node3D
## One night, or one day, with the baby. Owns the level and the rules the pieces share.

signal finished(result: Dictionary)

const NIGHT := 240.0
## One person doing two jobs gets slower chores and cats, and lower goals.
const SOLO_EASE := 1.35
## A solo parent gets a smaller break, the goals of a couple, and more stress.
const LONE_EASE := 1.2
const LONE_STRESS := 1.25
## A solo parent has nobody to take over, so a second burnout ends the night.
const LONE_BURNOUTS := 2
const HUG_WAIT := 30.0
const BURNOUT_PENALTY := 40
const MAX_STRESS_RATE := 2.4
## The view that shows the whole house on a 16:9 screen.
const FOV := 34.6
const ASPECT := 16.0 / 9.0

var night_setup: NightSetup
## One player switching between two parents.
var solo := false
var active := 0
## Online: the parent played on this screen. -1 when everybody is right here.
var seat := -1
## Online guests only show the night; the rules run in the host's game.
var puppet := false
## On the title, before any night.
var posing := false
## Online hosts: what the other player is pressing.
var far_hands := {}
var running := false
var clock := 0.0
var elapsed := 0.0
var score := 0
var hug_wait := 0.0

var world: Node3D
var sfx: Sfx
var hud: Hud
var chores: Chores
var cats: Cats
var baby: Baby
var nav: AStarGrid2D
var camera: Camera3D
var parents: Array[Parent] = []
var stations: Array[Station] = []
var messes: Array[Mess] = []
## Things the cats knocked down, falling or on the floor.
var dropped: Array[Dropped] = []
var open_cells: Array[Vector2i] = []

var _windows: Array[MeshInstance3D] = []
var _sun: DirectionalLight3D
var _env: Environment
var _lamps: Array[OmniLight3D] = []


func setup(p_night: NightSetup, p_sfx: Sfx) -> void:
	night_setup = p_night
	solo = p_night.switches()
	sfx = p_sfx


func _ready() -> void:
	world = Node3D.new()
	add_child(world)
	Items.baby_skin = Looks.baby_skin(range(night_setup.parents().size()).map(night_setup.parent_look))
	nav = House.build_nav()
	open_cells = House.floor_cells()
	_windows = House.build_shell(world)
	_build_light()
	_build_stations()
	chores = Chores.new()
	chores.game = self
	add_child(chores)
	for role: String in night_setup.parents():
		_add_parent(role)
	baby = Baby.new()
	world.add_child(baby)
	baby.setup(self, station("crib"))
	cats = Cats.new()
	add_child(cats)
	cats.setup(self)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	layer.add_child(hud)
	_set_daylight(0.0)
	sfx.by_day(night_setup.by_day())


func start() -> void:
	running = true
	hud.visible = true


## For the title: everybody asleep on the sofa, seen up close. It is turned to
## the camera for the picture, with the kitchen behind it.
func pose_family() -> void:
	posing = true
	var sofa := stations.filter(func(s: Station) -> bool: return s.kind == "sofa")
	# The far seat in the room is the left one in the picture.
	sofa.reverse()
	for i in sofa.size():
		sofa[i].pose(Vector2i(9 + i, 6))
	for p in parents:
		p.rest_at(sofa[p.index])
	baby.move_to(parents[0])
	# These stand where the sofa goes.
	station("plant").visible = false
	station("desk").visible = false
	var front: Vector3 = sofa[0].position
	cats.pose([front + Vector3(-0.75, 0, 1.25), front + Vector3(1.9, 0, 0.9)])
	camera.look_at_from_position(front + Vector3(-0.55, 2.9, 5.7), front + Vector3(-0.55, 0.55, 0))


func _process(delta: float) -> void:
	if posing and not running:
		for p in parents:
			p._animate(delta)


## Seats the two players of an online night.
func seat_online(p_seat: int, is_guest: bool) -> void:
	solo = false
	seat = p_seat
	puppet = is_guest
	far_hands = {}
	for p in parents:
		p.driven = p.index != seat
		p.far_spot = p.position
		p.far_angle = p.facing_angle()
	# They can't push each other along over the line, so let them pass.
	parents[0].add_collision_exception_with(parents[1])
	parents[1].add_collision_exception_with(parents[0])


## The other player is gone: carry on with both parents.
func play_alone() -> void:
	solo = true
	active = seat
	seat = -1
	far_hands = {}
	for p in parents:
		p.driven = false
		p.remove_collision_exception_with(partner(p))


## The parent this screen's player has in hand; the first one if it has both.
func mine() -> Parent:
	return parents[seat if seat >= 0 else (active if solo else 0)]


func plays(p: Parent) -> bool:
	return p == mine() if solo or seat >= 0 else true


func _add_parent(role: String) -> void:
	var i := parents.size()
	var p := Parent.new()
	world.add_child(p)
	p.setup(self, i, role, night_setup.parent_name(i), night_setup.parent_look(i), House.PARENT_STARTS[i])
	parents.append(p)


func _build_stations() -> void:
	for y in House.height():
		for x in House.width():
			var cell := Vector2i(x, y)
			var letter := House.at(cell)
			if not House.KINDS.has(letter):
				continue
			var cells: Array[Vector2i] = [cell]
			if letter in ["Z", "w", "V"]:
				if House.at(cell + Vector2i.UP) == letter:
					continue
				cells.append(cell + Vector2i.DOWN)
			elif letter == "N":
				if House.at(cell + Vector2i.LEFT) == letter:
					continue
				cells.append(cell + Vector2i.RIGHT)
			var s := Station.new()
			world.add_child(s)
			s.setup(self, House.KINDS[letter], cells)
			stations.append(s)
	# The front door is in a wall, so it isn't on the map.
	var door := Station.new()
	world.add_child(door)
	door.setup(self, "door", [House.FRONT_DOOR])
	stations.append(door)


func _build_light() -> void:
	camera = Camera3D.new()
	add_child(camera)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	camera.look_at_from_position(Vector3(0, 15.6, 11.2), Vector3(0, 0, -0.1))
	camera.make_current()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.ssao_enabled = true
	_env.ssao_intensity = 1.6
	var holder := WorldEnvironment.new()
	holder.environment = _env
	add_child(holder)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-58, -32, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 40.0
	add_child(_sun)
	for spot: Vector3 in [Vector3(-7, 2.2, -3), Vector3(-2, 2.2, -3), Vector3(5, 2.4, -2.6), Vector3(-6.5, 2.0, 2.6), Vector3(0.5, 2.2, 2.6), Vector3(6.5, 2.2, 2.6)]:
		var lamp := OmniLight3D.new()
		lamp.position = spot
		lamp.omni_range = 5.5
		lamp.light_color = Color("ffc27a")
		add_child(lamp)
		_lamps.append(lamp)


## Screens narrower than 16:9 keep the full width of the house and show more
## above and below it.
func _fit_camera() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x / view.y < ASPECT:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) * 0.5) * ASPECT))
	else:
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = FOV


## What the clock says, such as 13.5 for half past one.
func hour() -> float:
	return fmod(Level.STARTS[night_setup.level] + night() * Level.HOURS, 24.0)


## From 0 at the start to 1 at the end.
func _set_daylight(t: float) -> void:
	House.set_clock(world, hour())
	if night_setup.by_day():
		_set_sunlight(t)
		return
	var dawn := smoothstep(0.62, 1.0, t)
	var sky := Color("1d1f45").lerp(Color("e88f7a"), smoothstep(0.6, 0.85, t)).lerp(Color("bfe3f5"), smoothstep(0.85, 1.0, t))
	_env.background_color = Color("17152b").lerp(Color("6d7fa8"), dawn)
	_env.ambient_light_color = Color("8d8fd6").lerp(Color("fff0dc"), dawn)
	_env.ambient_light_energy = lerpf(0.5, 0.62, dawn)
	_sun.light_color = Color("9db4ff").lerp(Color("ffd9a8"), dawn)
	_sun.light_energy = lerpf(0.4, 1.0, dawn)
	for lamp in _lamps:
		lamp.light_energy = lerpf(1.5, 0.1, dawn)
	for pane in _windows:
		pane.material_override.albedo_color = sky
		pane.material_override.emission = sky
		pane.material_override.emission_energy_multiplier = lerpf(0.5, 1.1, dawn)


## The sun crosses the house from one side to the other, low and warm at
## both ends.
func _set_sunlight(t: float) -> void:
	var late := smoothstep(0.7, 1.0, t)
	var low := maxf(1.0 - smoothstep(0.0, 0.25, t), late)
	var sky := Color("a9dcf7").lerp(Color("ffd9a0"), late)
	_env.background_color = Color("86a9c4").lerp(Color("a58f9c"), late)
	_env.ambient_light_color = Color("fdf8f0").lerp(Color("ffe9d2"), low)
	_env.ambient_light_energy = 0.44
	_sun.rotation_degrees = Vector3(lerpf(-66, -46, low), lerpf(-58, 48, t), 0)
	_sun.light_color = Color("fff8ea").lerp(Color("ffcf94"), low)
	_sun.light_energy = lerpf(0.72, 0.66, low)
	for lamp in _lamps:
		lamp.light_energy = 0.0
	for pane in _windows:
		pane.material_override.albedo_color = sky
		pane.material_override.emission = sky
		pane.material_override.emission_energy_multiplier = 0.35


func _physics_process(delta: float) -> void:
	clock += delta
	if not running:
		return
	elapsed += delta
	hug_wait = maxf(0.0, hug_wait - delta)
	_set_daylight(night())
	sfx.crying(baby.crying)
	sfx.fighting(cats.fight != null)
	if elapsed >= NIGHT and not puppet:
		_finish(false)


func ease_off() -> float:
	if night_setup.is_lone():
		return LONE_EASE
	return SOLO_EASE if solo else 1.0


## The other parent, or null for a solo parent.
func partner(p: Parent) -> Parent:
	return parents[1 - p.index] if parents.size() > 1 else null


func star_goals() -> Array[int]:
	var goals: Array[int] = []
	goals.assign(Level.STARS[night_setup.level])
	if solo:
		goals.assign(goals.map(func(goal: int) -> int: return roundi(goal / SOLO_EASE / 5.0) * 5))
	return goals


func night() -> float:
	return clampf(elapsed / NIGHT, 0.0, 1.0)


func station(kind: String) -> Station:
	for s in stations:
		if s.kind == kind:
			return s
	return null


## Whether an item is in someone's hands, on a counter, in a machine or on the floor.
func around(item: int) -> bool:
	return (stations.any(func(s: Station) -> bool: return s.item == item)
		or parents.any(func(p: Parent) -> bool: return p.held == item)
		or dropped.any(func(thing: Dropped) -> bool: return thing.item == item))


## Whether there is still litter to scoop, or a bag of it lying around.
func litter_left() -> bool:
	return litter_soiled() or around(Items.LITTER)


func litter_soiled() -> bool:
	return stations.any(func(s: Station) -> bool: return s.kind == "litter" and s.stock > 0)


func targets(p: Parent) -> Array[Node3D]:
	var found: Array[Node3D] = []
	found.append_array(stations)
	found.append_array(messes)
	found.append_array(dropped)
	if cats.fight:
		found.append(cats.fight)
	if partner(p):
		found.append(partner(p))
	return found


## The bed, the bathtub and the wardrobe are two cells long, so reach them from
## anywhere along their side.
func nearest_point(thing: Node3D, from: Vector3) -> Vector3:
	var spot := thing.global_position
	if thing is Station and thing.kind in ["bed", "tub"]:
		spot.z = clampf(from.z, spot.z - 0.5, spot.z + 0.5)
	elif thing is Station and thing.kind == "door":
		spot.z += 0.5
	elif thing is Station and thing.kind == "wardrobe":
		spot.x = clampf(from.x, spot.x - 0.5, spot.x + 0.5)
	spot.y = from.y
	return spot


func noisy() -> bool:
	return baby.crying or cats.fight != null


func stress_rate(p: Parent) -> float:
	var rate := 0.95 + chores.late_count() * 0.3
	if baby.crying:
		rate += 1.0
	if cats.fight:
		rate += 0.9
	if p.held == Items.DIRTY_DIAPER:
		rate += 0.6
	rate = minf(rate, MAX_STRESS_RATE)
	if p.fresh > 0.0:
		rate *= Parent.FRESH_RATE
	return rate * LONE_STRESS if night_setup.is_lone() else rate


func in_mess(pos: Vector3) -> bool:
	return messes.any(func(mess: Mess) -> bool: return mess.position.distance_to(pos) < 0.55)


func break_something(pos: Vector3) -> void:
	sfx.play("crash")
	Controls.rumble(self, null, 0.4, 0.25)
	hud.popup(pos, "Crash!", Hud.RED)
	chores.add("cuddle")
	if messes.size() >= Cats.MAX_MESSES:
		return
	var free := open_cells.filter(func(cell: Vector2i) -> bool:
		var at := House.to_world(cell)
		return at.distance_to(pos) > 0.7 and at.distance_to(pos) < 2.3 and not in_mess(at))
	if free.is_empty():
		return
	add_mess(House.to_world(free.pick_random()))


func add_mess(pos: Vector3, of := Items.NONE) -> void:
	var mess := Mess.new()
	mess.game = self
	mess.of = of
	mess.position = pos
	world.add_child(mess)
	messes.append(mess)


## Lands next to the station, on a clear cell if there is one.
func drop(item: int, from: Vector3, station_below: Station) -> void:
	var front := station_below.front_cell()
	var across := Vector2i(station_below.edge().y, station_below.edge().x)
	var landing := front
	for cell: Vector2i in [front, front + across, front - across]:
		if House.is_floor(cell) and not _littered(House.to_world(cell)):
			landing = cell
			break
	var thing := Dropped.new()
	world.add_child(thing)
	thing.setup(self, item, from, House.to_world(landing))
	dropped.append(thing)


func _littered(pos: Vector3) -> bool:
	return in_mess(pos) or dropped.any(func(thing: Dropped) -> bool: return thing.lands_at(pos))


func hug(a: Parent, b: Parent) -> void:
	hug_wait = HUG_WAIT
	for p: Parent in [a, b]:
		p.stress = maxf(0.0, p.stress - Parent.HUG_RELIEF)
	var between := b.global_position - a.global_position
	a.face(between.normalized())
	b.face(-between.normalized())
	sfx.play("hug")
	hud.popup((a.global_position + b.global_position) * 0.5, "We've got this", Hud.PINK)


func parent_burned_out(p: Parent) -> void:
	sfx.play("burnout")
	Controls.rumble(self, p, 0.8, 0.6)
	add_score(-BURNOUT_PENALTY, p.global_position, "Burned out!")
	var over := parents.all(func(each: Parent) -> bool: return each.state == Parent.State.BURNED_OUT)
	if night_setup.is_lone():
		over = p.stats.burnouts >= LONE_BURNOUTS
	if over:
		_finish(true)
	elif solo and parents[active] == p:
		active = 1 - active


func add_score(points: int, pos: Vector3, text: String) -> void:
	score = maxi(0, score + points)
	hud.popup(pos, text, Hud.GREEN if points > 0 else Hud.RED, "", points)
	if points > 0:
		sfx.play("done")


func _finish(collapsed: bool) -> void:
	running = false
	sfx.crying(false)
	sfx.fighting(false)
	var stars := 0
	if not collapsed:
		stars = star_goals().filter(func(goal: int) -> bool: return score >= goal).size()
	finished.emit({"score": score, "stars": stars, "collapsed": collapsed, "elapsed": elapsed})


## Online guests: the host's night is over.
func stop() -> void:
	running = false
	sfx.crying(false)
	sfx.fighting(false)
