class_name Cats
extends Node
## Decides when the cats fight, when one climbs up to push things off, and when
## they go to their bowl or litter box.

const FIRST_FIGHT := 32.0
const GAP := Vector2(26.0, 40.0)
const BREAKS_AFTER := 9.0
const MAX_MESSES := 4
const FIRST_NAP := Vector2(35.0, 60.0)
const NAP_GAP := Vector2(40.0, 75.0)
const FIRST_PROWL := 20.0
const PROWL_GAP := Vector2(13.0, 22.0)
## A cat with nothing to push looks again after this long.
const PROWL_RETRY := 4.0
## Enough loose things on the floor for the cats to leave the rest alone.
const MAX_DROPPED := 2

var game: Game
var fight: Fight
var fights := 0

var _list: Array[Cat] = []
var _next := FIRST_FIGHT
var _meeting := false
var _next_prowl := FIRST_PROWL
var _next_nap := randf_range(FIRST_NAP.x, FIRST_NAP.y)


func setup(p_game: Game) -> void:
	game = p_game
	_next *= game.ease_off()
	_next_prowl *= game.ease_off()
	for i in 2:
		_add(i)


func _add(i: int) -> void:
	var cat := Cat.new()
	game.world.add_child(cat)
	cat.index = i
	cat.setup(game, game.night_setup.cat_name(i), game.night_setup.cat_look(i), House.CAT_STARTS[i])
	_list.append(cat)


func pose(spots: Array) -> void:
	for i in _list.size():
		_list[i].position = spots[i]
		_list[i]._model.rotation.y = 0.7 if i == 0 else -0.6


## Each cat empties its own dish ("cats") or uses its own box ("litter").
func send(errand: String) -> void:
	if busy_with(errand):
		return
	for cat in _list:
		cat.needs.append(errand)


func busy_with(errand: String) -> bool:
	return _list.any(func(cat: Cat) -> bool: return cat.errand == errand or cat.needs.has(errand))


func hunting() -> bool:
	return _meeting


func _physics_process(delta: float) -> void:
	if not game.running or game.puppet or fight:
		return
	if _meeting:
		if _list[0].arrived() and _list[1].arrived():
			_start_fight()
		return
	for cat in _list:
		if cat.needs and cat.mood == Cat.Mood.ROAM:
			cat.run_errand(cat.needs.pop_front())
	# Hungry cats are grumpy cats.
	_next -= delta * (2.0 if game.chores.is_late("cats") else 1.0)
	_nap(delta)
	_prowl(delta)
	if _next <= 0.0 and not _prowling():
		_meeting = true
		var cell: Vector2i = game.open_cells.pick_random()
		for cat in _list:
			cat.go_to(cell, true)


func _prowling() -> bool:
	return _list.any(func(cat: Cat) -> bool: return cat.mood != Cat.Mood.ROAM)


func _prowl(delta: float) -> void:
	if _prowling():
		return
	_next_prowl -= delta
	if _next_prowl > 0.0 or _next <= 0.0:
		return
	var spots := game.stations.filter(_tempting)
	if spots.is_empty():
		_next_prowl = PROWL_RETRY
		return
	_next_prowl = randf_range(PROWL_GAP.x, PROWL_GAP.y) * game.ease_off()
	_list.pick_random().sneak_to(spots.pick_random())


## Now and then one of them curls up on the sofa or the bed, and the house is calm.
func _nap(delta: float) -> void:
	_next_nap -= delta
	if _next_nap > 0.0 or _next <= 0.0 or _prowling():
		return
	_next_nap = randf_range(NAP_GAP.x, NAP_GAP.y)
	var seats := game.stations.filter(func(s: Station) -> bool: return s.kind in ["sofa", "bed"] and not s.user)
	if seats:
		_list.pick_random().nap_on(seats.pick_random())


func _tempting(s: Station) -> bool:
	var item := s.loose()
	if item == Items.NONE or s.user:
		return false
	if item in Dropped.SPILLS:
		return game.messes.size() < MAX_MESSES
	return game.dropped.size() < MAX_DROPPED


func _start_fight() -> void:
	_meeting = false
	fights += 1
	for cat in _list:
		cat.fighting = true
	fight = Fight.new()
	fight.game = game
	fight.position = _list[0].position
	game.world.add_child(fight)
	game.sfx.play("hiss")
	game.hud.popup(fight.position, "Cat fight!", Hud.RED)


func break_up(p: Parent) -> void:
	fight.queue_free()
	fight = null
	_next = randf_range(GAP.x, GAP.y) * game.ease_off()
	p.stats.fights += 1
	game.add_score(10, p.global_position, "Peace!")
	for cat in _list:
		cat.fighting = false
		var far: Array = game.open_cells.filter(func(cell: Vector2i) -> bool:
			return House.to_world(cell).distance_to(cat.position) > 5.0)
		cat.go_to(far.pick_random(), true)
