class_name Cats
extends Node
## Decides when the cats fight, when one climbs up to push things off, and when
## they go to their bowl or litter box.

const FIRST_FIGHT := 32.0
const GAP := Vector2(24.0, 36.0)
const BREAKS_AFTER := 9.0
const MAX_MESSES := 4
const FIRST_NAP := Vector2(55.0, 85.0)
const NAP_GAP := Vector2(60.0, 100.0)
const FIRST_PROWL := 14.0
const PROWL_GAP := Vector2(8.0, 14.0)
## How often a cat races around the house first.
const ZOOMIES := 0.3
## A cat with nothing to push looks again after this long.
const PROWL_RETRY := 4.0
## Enough loose things on the floor for the cats to leave the rest alone.
const MAX_DROPPED := 3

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
	if _next <= 0.0 and _idle().size() == _list.size():
		_meeting = true
		var cell: Vector2i = game.open_cells.pick_random()
		for cat in _list:
			cat.go_to(cell, true)


## The cats with nothing on their mind. Each finds its own trouble, so both can
## be up to something at once.
func _idle() -> Array:
	return _list.filter(func(cat: Cat) -> bool: return cat.mood == Cat.Mood.ROAM)


## Once a fight is due the cats finish what they're at and start nothing new.
func _prowl(delta: float) -> void:
	_next_prowl -= delta
	if _next_prowl > 0.0 or _next <= 0.0:
		return
	var idle := _idle()
	if idle.is_empty():
		return
	_next_prowl = randf_range(PROWL_GAP.x, PROWL_GAP.y) * game.ease_off()
	var cat: Cat = idle.pick_random()
	if randf() < ZOOMIES:
		cat.zoom()
	elif not tempt(cat):
		_next_prowl = PROWL_RETRY


## Sends a cat after something to push, if there is anything.
func tempt(cat: Cat) -> bool:
	var spots := game.stations.filter(_tempting)
	if spots.is_empty():
		return false
	# Nothing beats a keyboard somebody needs.
	var desk := game.station("desk")
	cat.sneak_to(desk if desk in spots and randf() < 0.4 else spots.pick_random())
	return true


## Now and then one of them curls up on the sofa or the bed.
func _nap(delta: float) -> void:
	_next_nap -= delta
	var idle := _idle()
	if _next_nap > 0.0 or _next <= 0.0 or idle.is_empty():
		return
	_next_nap = randf_range(NAP_GAP.x, NAP_GAP.y)
	var seats := game.stations.filter(func(s: Station) -> bool: return s.kind in ["sofa", "bed"] and not s.user and not s.cat)
	if seats:
		idle.pick_random().nap_on(seats.pick_random())


func _tempting(s: Station) -> bool:
	var item := s.loose()
	if not s.tempting() or s.user or _list.any(func(cat: Cat) -> bool: return cat.perch == s):
		return false
	if item == Items.NONE:
		return true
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
