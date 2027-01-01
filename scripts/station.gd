class_name Station
extends Node3D
## A piece of furniture you can use. What it does depends on `kind`, and
## offer() is the single place that says what a parent can do with it.

const WARM_TIME := 6.0
const SPOIL_TIME := 12.0
const WASH_TIME := 10.0
const DRY_TIME := 10.0
const BOTTLES := 2
## One dish per cat, one bit each.
const FULL_BOWL := 3
const FOOD_SHAPE := Vector3(1, 0.4, 1)
const REST_RATE := {"bed": 13.0, "sofa": 8.0, "rocker": 5.0, "tub": 8.0, "toilet": 10.0}
## The bathroom: you get up once you're done, and no noise gets in there.
const VISIT := {"tub": 6.0, "toilet": 2.5}
## Until the toilet can be used again.
const REFILL_TIME := 40.0

var kind := ""
var game: Game
## The parent working here or sitting here; nobody else can use it meanwhile.
var user: Parent
## The cat standing on top. It has to go before anyone can use the station.
var cat: Cat
var item := Items.NONE
var stock := 0
var timer := 0.0

var _item_node: Node3D
var _props: Array[Node3D] = []
var _cell := Vector2i.ZERO
var _front := Vector2i.DOWN
var _drum: Node3D
var _light: MeshInstance3D
var _pushed: Node3D
var _pushed_from := Vector3.ZERO


func setup(p_game: Game, p_kind: String, cells: Array[Vector2i]) -> void:
	game = p_game
	kind = p_kind
	var middle := Vector3.ZERO
	for cell in cells:
		middle += House.to_world(cell)
	position = middle / cells.size()
	if kind == "rack":
		stock = BOTTLES
	elif kind == "bowl":
		stock = FULL_BOWL
	_cell = cells[0]
	# The bed has its head and the tub its taps at a wall; everything else turns
	# to face the room.
	if kind == "bed":
		_front = Vector2i.UP
	elif kind != "tub":
		_front = House.front(cells[0])
	rotation.y = atan2(_front.x, _front.y)
	StationLook.build(self)
	_refresh()


## Puts it somewhere else for a picture, turned to the camera.
func pose(cell: Vector2i) -> void:
	position = House.to_world(cell)
	_cell = cell
	_front = Vector2i.DOWN
	rotation.y = 0.0


func _physics_process(delta: float) -> void:
	if not game.running:
		return
	if kind == "toilet":
		timer = maxf(0.0, timer - delta)
	elif kind == "tv":
		_flicker()
	elif kind == "rocker":
		rotation.x = lerp_angle(rotation.x, sway(), minf(1.0, delta * 12.0))
	elif kind == "warmer" and item != Items.NONE:
		_run_warmer(delta)
	elif kind == "washer" and item == Items.DIRTY_LAUNDRY:
		timer += delta
		if _drum:
			_drum.rotation.z += delta * 9.0
		if timer >= WASH_TIME and not game.puppet:
			_set_item(Items.WET_LAUNDRY)
			game.sfx.play("ding")
	elif kind == "dryer" and item == Items.WET_LAUNDRY:
		timer += delta
		if _drum:
			_drum.rotation.z -= delta * 7.0
		if timer >= DRY_TIME and not game.puppet:
			_set_item(Items.CLEAN_LAUNDRY)
			game.sfx.play("ding")


## The TV is on while somebody sits on the sofa.
func _flicker() -> void:
	var on := game.stations.any(func(s: Station) -> bool: return s.kind == "sofa" and s.user)
	var hue := 0.58 + sin(floorf(game.clock * 1.4) * 2.3) * 0.14
	var tint := Color.from_hsv(hue, 0.65, 0.75)
	var screen: StandardMaterial3D = _light.material_override
	screen.albedo_color = tint if on else Color("2c2433")
	screen.emission = tint
	screen.emission_enabled = on
	screen.emission_energy_multiplier = 0.7


## How far the rocking chair, and whoever sits in it, leans right now.
func sway() -> float:
	return sin(game.clock * 2.6) * 0.13 if kind == "rocker" and user else 0.0


func _run_warmer(delta: float) -> void:
	timer += delta
	if game.puppet:
		return
	if item == Items.COLD_BOTTLE and timer >= WARM_TIME:
		_set_item(Items.WARM_BOTTLE)
		game.sfx.play("ding")
	elif item == Items.WARM_BOTTLE and timer >= WARM_TIME + SPOIL_TIME:
		_set_item(Items.SPOILED_BOTTLE)
		game.sfx.play("late")
		game.hud.popup(global_position, "Spoiled!", Hud.RED)


func offer(p: Parent) -> Offer:
	if user and user != p:
		return Offer.no("Taken")
	if cat and cat.napping():
		return Offer.yes("Wake %s", cat.wake, 0.0, cat.cname)
	if cat:
		return Offer.yes("Shoo the cat", cat.shoo.bind(p))
	if not game.night_setup.uses_bottles() and kind in ["rack", "formula", "warmer", "sink"]:
		return null
	match kind:
		"crib", "table":
			return _baby_spot(p)
		"rocker", "bed", "sofa":
			return _seat(p)
		"toilet", "tub":
			if p.held == Items.BABY:
				return Offer.no("Not with the baby!")
			if p.held != Items.NONE:
				return Offer.no("Hands full")
			if kind == "tub":
				return Offer.yes("Take a bath", p.rest_at.bind(self))
			if timer > 0.0:
				return Offer.no("Still refilling")
			return Offer.yes("Use the toilet", p.rest_at.bind(self))
		"basin":
			if p.held == Items.BABY:
				return Offer.no("Not with the baby!")
			if p.held != Items.NONE:
				return Offer.no("Hands full")
			if p.fresh > 0.0:
				return Offer.no("Already fresh")
			return Offer.yes("Wash your face", p.freshen.bind(Parent.FACE_FRESH), 1.5)
		"rack":
			return _rack(p)
		"formula":
			if p.held == Items.BOTTLE:
				return Offer.yes("Mix formula", p.hold.bind(Items.COLD_BOTTLE), 1.8)
			return Offer.no("Needs an empty bottle")
		"warmer":
			if p.held == Items.COLD_BOTTLE and item == Items.NONE:
				return Offer.yes("Warm the bottle", _put.bind(p))
			if p.held == Items.NONE and item != Items.NONE:
				return Offer.yes("Take the bottle", _take.bind(p))
			return Offer.no("Needs a cold bottle") if item == Items.NONE else null
		"sink":
			if Items.is_bottle(p.held) and p.held != Items.BOTTLE:
				return Offer.yes("Wash the bottle", p.hold.bind(Items.BOTTLE), 1.8)
			return Offer.no("Wash used bottles here")
		"counter":
			return _counter(p)
		"diapers":
			if p.held == Items.NONE:
				return Offer.yes("Take a diaper", p.hold.bind(Items.DIAPER))
			if p.held == Items.DIAPER:
				return Offer.yes("Put it back", p.hold.bind(Items.NONE))
		"bin":
			if p.held == Items.LITTER:
				return Offer.yes("Throw it away", _bin_litter.bind(p))
			if p.held == Items.DUSTPAN:
				return Offer.yes("Empty the dustpan", _bin_sweepings.bind(p))
			if p.held in [Items.DIAPER, Items.DIRTY_DIAPER, Items.CAT_FOOD]:
				return Offer.yes("Throw it away", p.hold.bind(Items.NONE))
		"cat_food":
			if p.held == Items.NONE:
				return Offer.yes("Take cat food", p.hold.bind(Items.CAT_FOOD))
			if p.held == Items.CAT_FOOD:
				return Offer.yes("Put it back", p.hold.bind(Items.NONE))
		"bowl":
			if p.held == Items.CAT_FOOD:
				if game.chores.active("cats"):
					return Offer.yes("Feed the cats", _feed_cats.bind(p), 0.8)
				return Offer.no("The bowl is still full" if stock == FULL_BOWL else "They're still eating")
			return Offer.no("Needs cat food") if game.chores.active("cats") else null
		"hamper":
			if stock > 0 and p.held == Items.NONE:
				return Offer.yes("Take the laundry", _take_laundry.bind(p))
		"litter":
			if stock == 0:
				return null
			if p.held in [Items.NONE, Items.LITTER]:
				return Offer.yes("Scoop the litter", _scoop.bind(p), 1.2)
			return Offer.no("Hands full")
		"washer":
			if p.held == Items.DIRTY_LAUNDRY and item == Items.NONE:
				return Offer.yes("Start a wash", _put.bind(p))
			if item == Items.DIRTY_LAUNDRY:
				return Offer.no("Still washing")
			if p.held == Items.NONE and item == Items.WET_LAUNDRY:
				return Offer.yes("Take the laundry", _take.bind(p))
		"dryer":
			if p.held == Items.WET_LAUNDRY and item == Items.NONE:
				return Offer.yes("Start the dryer", _put.bind(p))
			if p.held == Items.DIRTY_LAUNDRY:
				return Offer.no("Wash it first")
			if item == Items.WET_LAUNDRY:
				return Offer.no("Still drying")
			if p.held == Items.NONE and item == Items.CLEAN_LAUNDRY:
				return Offer.yes("Take the laundry", _take.bind(p))
		"wardrobe":
			if p.held == Items.CLEAN_LAUNDRY:
				return Offer.yes("Fold and put away", _store_laundry.bind(p), 2.0)
			if p.held == Items.DIRTY_LAUNDRY:
				return Offer.no("Wash it first")
			if p.held == Items.WET_LAUNDRY:
				return Offer.no("Dry it first")
	return null


func _baby_spot(p: Parent) -> Offer:
	var baby := game.baby
	if baby.place != self:
		if p.held == Items.BABY:
			return Offer.yes("Lay the baby down", baby.move_to.bind(self))
		if kind == "table" and p.held == Items.DIAPER:
			return Offer.no("Bring the baby here")
		return null
	if p.held == Items.NONE:
		return Offer.yes("Pick up the baby", baby.move_to.bind(p))
	if kind == "table" and p.held == Items.DIAPER:
		if game.chores.active("diaper"):
			return Offer.yes("Change the diaper", baby.change.bind(p), 2.4)
		return Offer.no("Still clean")
	return baby.feeding_offer(p)


func _seat(p: Parent) -> Offer:
	if p.held == Items.BABY:
		if p.can_nurse() and game.chores.active("feed"):
			return Offer.yes("Breastfeed", p.rest_at.bind(self))
		if kind == "rocker":
			return Offer.yes("Rock the baby", p.rest_at.bind(self))
		return Offer.no("Not with the baby!")
	if p.held != Items.NONE:
		return Offer.no("Hands full")
	var label: String = {"bed": "Take a nap", "sofa": "Sit down", "rocker": "Sit down"}[kind]
	return Offer.yes(label, p.rest_at.bind(self))


func _rack(p: Parent) -> Offer:
	if p.held == Items.BOTTLE:
		return Offer.yes("Put it back", _change_stock.bind(p, 1, Items.NONE))
	if p.held == Items.NONE:
		if stock > 0:
			return Offer.yes("Take a bottle", _change_stock.bind(p, -1, Items.BOTTLE))
		return Offer.no("No clean bottles")
	return null


func _counter(p: Parent) -> Offer:
	if p.held == Items.BABY:
		return Offer.no("Not on the counter!")
	if p.held != Items.NONE and item == Items.NONE:
		return Offer.yes("Put down", _put.bind(p))
	if p.held == Items.NONE and item != Items.NONE:
		return Offer.yes("Pick up", _take.bind(p))
	return null


func _put(p: Parent) -> void:
	timer = 0.0
	_set_item(p.held)
	p.hold(Items.NONE)


func _take(p: Parent) -> void:
	p.hold(item)
	_set_item(Items.NONE)


func _change_stock(p: Parent, by: int, held: int) -> void:
	stock += by
	p.hold(held)
	_refresh()


func _take_laundry(p: Parent) -> void:
	_change_stock(p, -1, Items.DIRTY_LAUNDRY)


func _store_laundry(p: Parent) -> void:
	p.hold(Items.NONE)
	game.chores.complete("laundry", p)


func _feed_cats(p: Parent) -> void:
	p.hold(Items.NONE)
	game.chores.complete("cats", p)


func _scoop(p: Parent) -> void:
	_change_stock(p, -1, Items.LITTER)


## The chore is done once both boxes are clean and every bag is in a bin.
func _bin_litter(p: Parent) -> void:
	p.hold(Items.NONE)
	if not game.litter_left():
		game.chores.complete("litter", p)


func _bin_sweepings(p: Parent) -> void:
	p.hold(Items.NONE)
	p.stats.chores += 1
	game.add_score(5, p.global_position, "Clean!")


func soil() -> void:
	stock = 1
	_refresh()


func add_laundry() -> void:
	stock = 1
	_refresh()


func fill_bowl(dishes: int) -> void:
	stock = dishes
	_refresh()


## A cat's dish going down as `t` goes from 0 to 1.
func graze(dish: int, t: float) -> void:
	_props[dish].scale = FOOD_SHAPE * (1.0 - t * 0.7)


## Where a cat stands to eat from its dish, or to use the box.
func cat_spot(which: int) -> Vector3:
	if kind == "bowl":
		return to_global(Vector3(-0.23 + which * 0.46, 0, 0.66))
	return position + Vector3(0, 0.1, 0)


## The item a cat could knock off right now, or NONE.
func loose() -> int:
	match kind:
		"counter", "warmer":
			return item
		"rack":
			return Items.BOTTLE if stock > 0 and game.night_setup.uses_bottles() else Items.NONE
		"diapers":
			return Items.DIAPER
		"cat_food":
			return Items.CAT_FOOD
		"formula":
			return Items.FORMULA
	return Items.NONE


## The side it faces, where a cat climbs up and pushes things off.
func edge() -> Vector2i:
	return _front


## The floor in front of it.
func front_cell() -> Vector2i:
	return _cell + _front


func _loose_node() -> Node3D:
	if kind == "rack":
		return _props[stock - 1] if stock > 0 else null
	return _item_node if _item_node else (_props.back() if _props else null)


## Slides the loose item towards the edge as `t` goes from 0 to 1.
func push(t: float) -> void:
	var node := _loose_node()
	if node != _pushed:
		_pushed = node
		_pushed_from = node.position if node else Vector3.ZERO
	if node:
		node.position = _pushed_from + Vector3(0, 0, 0.34 * t)


func stop_pushing() -> void:
	if _pushed:
		_pushed.position = _pushed_from
	_pushed = null


func knock_off() -> void:
	var falling := loose()
	var node := _loose_node()
	var from := node.global_position if node else global_position + item_spot()
	stop_pushing()
	if kind == "rack":
		stock -= 1
		_refresh()
	elif item != Items.NONE:
		_set_item(Items.NONE)
	game.drop(falling, from, self)


func _set_item(value: int) -> void:
	item = value
	_pushed = null
	if _item_node:
		_item_node.queue_free()
		_item_node = null
	if kind == "dryer":
		_refresh()
	elif item != Items.NONE and kind != "washer":
		_item_node = Items.build(item)
		_item_node.position = item_spot()
		add_child(_item_node)
	if _light:
		var glow := Color("ff8e5c") if item == Items.COLD_BOTTLE else Color("6fd08c")
		_light.material_override = Props.mat(glow if item != Items.NONE else Color("5b5566"), 1.5 if item != Items.NONE else 0.0)


func _refresh() -> void:
	if kind in ["rack", "hamper"]:
		for i in _props.size():
			_props[i].visible = i < stock
	elif kind == "dryer":
		_props[0].visible = item != Items.NONE
	elif kind == "bowl":
		for i in _props.size():
			_props[i].visible = stock & (1 << i) != 0
			_props[i].scale = FOOD_SHAPE
	elif kind == "litter":
		for node in _props:
			node.visible = stock > 0


func item_spot() -> Vector3:
	return Vector3(0, 0.98 if kind == "warmer" else 0.84, 0)


## Where the baby lies on this station.
func baby_spot() -> Vector3:
	return global_position + Vector3(0, 0.52 if kind == "crib" else 0.9, 0)


## 0..1 while a machine runs, or -1.
func progress() -> float:
	if kind == "warmer" and item == Items.COLD_BOTTLE:
		return timer / WARM_TIME
	if kind == "washer" and item == Items.DIRTY_LAUNDRY:
		return timer / WASH_TIME
	if kind == "dryer" and item == Items.WET_LAUNDRY:
		return timer / DRY_TIME
	return -1.0


## 0..1 as a warm bottle gets closer to spoiling, or -1.
func danger() -> float:
	if kind == "warmer" and item == Items.WARM_BOTTLE:
		return (timer - WARM_TIME) / SPOIL_TIME
	return -1.0
