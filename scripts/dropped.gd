class_name Dropped
extends Node3D
## Something a cat knocked down. It falls in an arc, then either spills into a
## mess or waits on the floor to be picked up.

const FALL_TIME := 0.45
const SPILLS: Array[int] = [Items.CAT_FOOD, Items.FORMULA, Items.DUSTPAN, Items.GROCERIES, Items.MEAL, Items.BURNT_MEAL]
## What an item turns into on the floor; anything else stays as it was.
const AFTER_FALL := {
	Items.BOTTLE: Items.DIRTY_BOTTLE, Items.COLD_BOTTLE: Items.DIRTY_BOTTLE,
	Items.WARM_BOTTLE: Items.DIRTY_BOTTLE, Items.SPOILED_BOTTLE: Items.DIRTY_BOTTLE,
	Items.CLEAN_LAUNDRY: Items.DIRTY_LAUNDRY, Items.WET_LAUNDRY: Items.DIRTY_LAUNDRY,
}

var game: Game
var item := Items.NONE
var landed := false

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _time := 0.0
var _model: Node3D


func setup(p_game: Game, p_item: int, from: Vector3, to: Vector3) -> void:
	game = p_game
	item = p_item
	_from = from
	_to = to
	position = from
	_model = Items.build(item)
	add_child(_model)


func _physics_process(delta: float) -> void:
	if landed or not game.running:
		return
	_time += delta
	var t := minf(1.0, _time / FALL_TIME)
	position = _from.lerp(_to, t)
	position.y = lerpf(_from.y, 0.0, t * t) + sin(t * PI) * 0.25
	_model.rotation.x = t * TAU
	if t >= 1.0 and not game.puppet:
		_land()


func _land() -> void:
	landed = true
	position = _to
	game.sfx.play("crash")
	if item in SPILLS:
		game.dropped.erase(self)
		game.add_mess(_to, item)
		queue_free()
		return
	settle(AFTER_FALL.get(item, item))


## Lies on the floor as whatever the fall made of it.
func settle(as_item: int) -> void:
	landed = true
	position = _to
	item = as_item
	_model.queue_free()
	_model = Items.build(item)
	if Items.is_bottle(item):
		_model.rotation = Vector3(PI / 2, 0.7, 0)
		_model.position = Vector3(0, 0.13, -0.15)
	add_child(_model)


func lands_at(pos: Vector3) -> bool:
	return _to.distance_to(pos) < 0.5


func offer(p: Parent) -> Offer:
	if not landed or p.held != Items.NONE:
		return null
	return Offer.yes("Pick it up", _pick_up.bind(p))


func _pick_up(p: Parent) -> void:
	game.dropped.erase(self)
	p.hold(item)
	queue_free()
