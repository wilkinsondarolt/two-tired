extends Node
## Two bots that play the night through the same inputs as a person.
##
##   godot --headless --fixed-fps 60 --path . -- --autoplay
##
## Options: --seed=N, --solo (one bot switching parents),
## --online=host prints a room code, and --online=CODE joins it: one bot on each side (see tests/online.sh).
## --day (the day shift), --family=N (index in NightSetup.FAMILIES), --breastfeed, --both (bottles too), --lazy (bots never rest), --idle (bots do nothing),
## --shots=DIR (save a PNG every 20 s of play; needs a window).

var main: Node
var lazy := false
var idle := false
var shots := ""

var _goals: Array[Node3D] = [null, null]
var _think: Array[float] = [0.0, 0.0]
var _stuck: Array[float] = [0.0, 0.0]
var _next_shot := 1.0
var _log := {"offers": {}, "knocked": 0}
var _seen := {}


func _enter_tree() -> void:
	name = "Autoplay"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -10
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed(int(arg.trim_prefix("--seed=")))
		elif arg.begins_with("--family="):
			main.choice.family = int(arg.trim_prefix("--family="))
		elif arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	if OS.get_cmdline_user_args().has("--day"):
		main.choice.level = Level.DAY
	lazy = OS.get_cmdline_user_args().has("--lazy")
	idle = OS.get_cmdline_user_args().has("--idle")
	main.choice.one_player = OS.get_cmdline_user_args().has("--solo")
	if OS.get_cmdline_user_args().has("--breastfeed"):
		main.choice.feeding = NightSetup.Feeding.BREAST
	elif OS.get_cmdline_user_args().has("--both"):
		main.choice.feeding = NightSetup.Feeding.BOTH
	for arg in OS.get_cmdline_user_args():
		if arg == "--online=host":
			main.choice.online = true
			main.online.room_opened.connect(func(code: String) -> void: print("ROOM ", code))
			main.online.partner_joined.connect(_start)
			main.online.host()
			return
		elif arg.begins_with("--online="):
			main.online.failed.connect(func(why: String) -> void:
				print("FAILED ", why)
				get_tree().quit(1))
			main.online.told.connect(_overhear)
			main.online.join(arg.trim_prefix("--online="))
			return
	_start()


func _start() -> void:
	# An online night runs on the real clock, so it is sped up instead.
	if main.choice.online:
		Engine.time_scale = 4.0
		Engine.physics_ticks_per_second = 240
	main.play()
	main.game.finished.connect(_report)


## Online guests: play along, and report when the host says it's over.
func _overhear(kind: String, data: Variant) -> void:
	if kind == "start":
		Engine.time_scale = 4.0
		Engine.physics_ticks_per_second = 240
	elif kind == "over":
		_report(data[0])


func _report(result: Dictionary) -> void:
	var game: Game = main.game
	print("RESULT ", JSON.stringify({
		"score": result.score, "stars": result.stars, "collapsed": result.collapsed, "seconds": roundi(result.elapsed),
		"chores": game.chores.done, "fights": game.cats.fights,
		"burnouts": game.parents.map(func(p: Parent) -> int: return p.stats.burnouts),
	}))
	print("CATS ", JSON.stringify({"knocked": _log.knocked, "messes_left": game.messes.size(), "on_floor": game.dropped.size()}))
	print("USED ", JSON.stringify(_log.offers))
	if shots:
		await get_tree().create_timer(1.2).timeout
		_shoot("results")
	get_tree().quit()


func _physics_process(delta: float) -> void:
	var game: Game = main.game
	if not game.running:
		return
	_watch(game)
	if shots and game.elapsed > _next_shot:
		_shoot("%03d" % int(game.elapsed))
		_next_shot += 20.0
	for p in game.parents:
		p.move = Vector2.ZERO
		p.tap_interact = false
		if p.driven:
			p.move = game.far_hands.get("move", Vector2.ZERO)
			p.tap_interact = game.far_hands.get("use", false)
			game.far_hands.merge({"use": false}, true)
		elif not idle and game.plays(p):
			_drive(game, p, delta)


	# A busy or waiting parent can be left alone, like a person would.
	if game.solo and not idle:
		var p := game.parents[game.active]
		var other := game.parents[1 - game.active]
		var waiting := p.state != Parent.State.FREE or not _goals[p.index]
		var other_useful := other.state == Parent.State.FREE or other.state == Parent.State.RESTING and other.stress < 12.0
		if waiting and other_useful:
			game.active = other.index


## No bottle may ever appear or vanish, whatever the cats do.
func _watch(game: Game) -> void:
	var bottles := game.station("rack").stock
	for s in game.stations:
		bottles += int(Items.is_bottle(s.item))
	for p in game.parents:
		bottles += int(Items.is_bottle(p.held))
	for thing in game.dropped:
		bottles += int(Items.is_bottle(thing.item))
		if not _seen.has(thing.get_instance_id()):
			_seen[thing.get_instance_id()] = true
			_log.knocked += 1
	# A guest hears about hands and counters a moment apart.
	if bottles != Station.BOTTLES and not game.puppet:
		push_error("%d bottles at %.1f s" % [bottles, game.elapsed])


func _shoot(label: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, label])


func _drive(game: Game, p: Parent, delta: float) -> void:
	_think[p.index] -= delta
	if p.state == Parent.State.RESTING:
		if p.care_progress() < 0.0 and (p.stress < 12.0 or p.held == Items.BABY) and p._busy_time > 0.3:
			p.tap_interact = true
		return
	if p.state != Parent.State.FREE or _think[p.index] > 0.0:
		return
	var goal := _goal(game, p)
	_goals[p.index] = goal
	if not goal:
		return
	if p.target and p.target_offer.ok and (p.target == goal or p.target is Fight):
		_log.offers[p.target_offer.text] = _log.offers.get(p.target_offer.text, 0) + 1
		p.tap_interact = true
		_think[p.index] = 0.25
		return
	_walk_to(game, p, goal, delta)


func _walk_to(game: Game, p: Parent, goal: Node3D, delta: float) -> void:
	var here := House.to_cell(p.position)
	if not House.is_floor(here):
		# Squeezed up against a wall.
		for cell in game.open_cells:
			if House.to_world(cell).distance_to(p.position) < 0.8:
				here = cell
				break
	var spot := game.nearest_point(goal, p.global_position)
	var best: Array[Vector2i] = []
	var goal_cell := House.to_cell(spot)
	for step: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		var cell := goal_cell + step
		if House.is_floor(cell) and House.is_floor(here):
			var path := game.nav.get_id_path(here, cell)
			if not path.is_empty() and (best.is_empty() or path.size() < best.size()):
				best = path
	var way := spot - p.position
	if best.size() > 1:
		way = House.to_world(best[1]) - p.position
	elif best.size() == 1 and (House.to_world(best[0]) - p.position).length() > 0.25:
		way = House.to_world(best[0]) - p.position
	p.move = Vector2(way.x, way.z).normalized()
	# Two parents in one doorway: sidestep.
	_stuck[p.index] = _stuck[p.index] + delta if p.velocity.length() < 1.0 or p.get_slide_collision_count() > 0 else 0.0
	if _stuck[p.index] > 0.5:
		p.move = p.move.rotated(1.2 if p.index == 0 else 1.9)
		if _stuck[p.index] > 0.8:
			_stuck[p.index] = 0.0


func _counter(game: Game, full: bool) -> Station:
	for s in game.stations:
		if s.kind == "counter" and (Items.is_bottle(s.item) if full else s.item == Items.NONE):
			return s
	return null


func _with(game: Game, kind: String, item: int) -> Station:
	for s in game.stations:
		if s.kind == kind and s.item == item:
			return s
	return null


func _free_chair(game: Game) -> Station:
	for s in game.stations:
		if s.kind == "dining" and not s.user:
			return s
	return game.station("dining")


func _dirty_box(game: Game) -> Station:
	for s in game.stations:
		if s.kind == "litter" and s.stock > 0:
			return s
	return null


func _goal(game: Game, p: Parent) -> Node3D:
	var chores := game.chores
	var baby := game.baby
	match p.held:
		Items.BABY:
			if p.can_nurse() and chores.active("feed"):
				return game.station("rocker")
			if chores.active("burp"):
				return baby
			if chores.active("diaper"):
				return game.station("table")
			if chores.active("tummy"):
				return game.station("mat")
			return game.station("rocker") if chores.active("cuddle") else game.station("crib")
		Items.DIAPER:
			return game.station("table") if chores.active("diaper") else game.station("diapers")
		Items.DIRTY_DIAPER, Items.DUSTPAN, Items.BURNT_MEAL:
			return game.station("bin")
		Items.PARCEL:
			return _counter(game, false) if _counter(game, false) else game.station("door")
		Items.DIAPER_PACK:
			return game.station("diapers")
		Items.GROCERIES:
			return game.station("stove") if game.station("stove").item == Items.NONE else game.station("fridge")
		Items.MEAL:
			return _free_chair(game)
		Items.BOTTLE:
			return game.station("formula") if chores.active("feed") else game.station("rack")
		Items.COLD_BOTTLE:
			return game.station("warmer") if game.station("warmer").item == Items.NONE else _counter(game, false)
		Items.WARM_BOTTLE:
			return baby.place if chores.active("feed") else game.station("sink")
		Items.DIRTY_BOTTLE, Items.SPOILED_BOTTLE:
			return game.station("sink")
		Items.CAT_FOOD:
			return game.station("bowl") if chores.active("cats") else game.station("cat_food")
		Items.DIRTY_LAUNDRY:
			return game.station("washer")
		Items.LITTER:
			return _dirty_box(game) if _dirty_box(game) else game.station("bin")
		Items.WET_LAUNDRY:
			return game.station("dryer")
		Items.CLEAN_LAUNDRY:
			return game.station("wardrobe")
	var other := game.partner(p)
	var alone := other == null
	var options: Array[Node3D] = []
	if p.stress > 62.0 and not lazy and (alone or other.state != Parent.State.RESTING and other.state != Parent.State.BURNED_OUT):
		options.append(game.station("bed"))
	if game.cats.fight:
		options.append(game.cats.fight)
	for s in game.stations:
		if s.cat and not s.cat.napping():
			options.append(s)
	options.append_array(game.dropped.filter(func(thing: Dropped) -> bool: return thing.landed))
	# With both ways open, a bottle is for when nobody is about to breastfeed.
	var nursing: bool = not game.night_setup.uses_bottles() or p.can_nurse() or not alone and other.can_nurse() and other.held == Items.BABY
	if chores.active("feed") and p.can_nurse() and baby.place is Station:
		options.append(baby.place)
	var warmer := game.station("warmer")
	if warmer.item == Items.SPOILED_BOTTLE or chores.active("feed") and warmer.item == Items.WARM_BOTTLE:
		options.append(warmer)
	elif warmer.item == Items.NONE and chores.active("feed") and not nursing and (alone or not other.held in [Items.BOTTLE, Items.COLD_BOTTLE, Items.WARM_BOTTLE]):
		options.append(_counter(game, true) if _counter(game, true) else game.station("rack"))
	if chores.active("diaper") and baby.place == game.station("table"):
		options.append(game.station("diapers"))
	elif chores.active("tummy") and baby.place == game.station("mat"):
		options.append(baby.place)
	elif (chores.active("burp") or chores.active("tummy") or chores.active("diaper") or chores.active("cuddle")) and baby.place is Station:
		options.append(baby.place)
	var stove := game.station("stove")
	if stove.item in [Items.MEAL, Items.BURNT_MEAL]:
		options.append(stove)
	if _with(game, "counter", Items.PARCEL):
		options.append(_with(game, "counter", Items.PARCEL))
	if game.station("door").stock > 0:
		options.append(game.station("door"))
	if chores.active("cook") and not game.around(Items.GROCERIES) and not game.around(Items.MEAL) and stove.item == Items.NONE:
		options.append(game.station("fridge"))
	if game.station("dryer").item == Items.CLEAN_LAUNDRY:
		options.append(game.station("dryer"))
	if game.station("washer").item == Items.WET_LAUNDRY:
		options.append(game.station("washer"))
	if chores.active("cats") and (alone or other.held != Items.CAT_FOOD):
		options.append(game.station("cat_food"))
	if game.station("hamper").stock > 0:
		options.append(game.station("hamper"))
	if _dirty_box(game):
		options.append(_dirty_box(game))
	if chores.active("work"):
		options.append(game.station("desk"))
	options.append_array(game.messes)
	if not alone and not game.cats.fight and p.stress > 30.0 and game.hug_wait <= 0.0 and other.held == Items.NONE and other.state == Parent.State.FREE and p.global_position.distance_to(other.global_position) < 3.0:
		options.push_front(other)
	for option in options:
		if alone or option != _goals[other.index] or option == other:
			return option
	return null
