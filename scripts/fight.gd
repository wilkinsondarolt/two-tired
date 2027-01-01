class_name Fight
extends Node3D
## A ball of dust with two cats in it.

var game: Game

var _time := 0.0
var _until_break := Cats.BREAKS_AFTER
var _puffs: Array[MeshInstance3D] = []
var _bits: Array[MeshInstance3D] = []


func _ready() -> void:
	for i in 9:
		_puffs.append(Props.ball(self, 0.26, Vector3.ZERO, Color("f3ead9") if i % 2 else Color("d9cbb6")))
	for i in 8:
		var fur: Color = Looks.FURS[game.night_setup.cat_look((i + 1) % 2).fur]
		_bits.append(Props.ball(self, 0.085, Vector3.ZERO, fur, Vector3(1, 1, 2.2)))


## 1..0 as the cats get closer to breaking something.
func time_left() -> float:
	return _until_break / Cats.BREAKS_AFTER


func offer(p: Parent) -> Offer:
	if p.held == Items.BABY:
		return Offer.no("Not with the baby!")
	return Offer.yes("Break up the cats", game.cats.break_up.bind(p), 1.0)


func _physics_process(delta: float) -> void:
	if not game.running:
		return
	_time += delta
	for i in _puffs.size():
		var a := i * TAU / _puffs.size() + _time * 5.0
		_puffs[i].position = Vector3(cos(a) * 0.4, 0.3 + sin(_time * 9.0 + i * 2.1) * 0.16, sin(a) * 0.4)
		_puffs[i].scale = Vector3.ONE * (0.9 + sin(_time * 12.0 + i) * 0.3)
	for i in _bits.size():
		var a := i * TAU / _bits.size() - _time * 8.0
		_bits[i].position = Vector3(cos(a) * 0.58, 0.45 + sin(_time * 13.0 + i * 1.7) * 0.32, sin(a) * 0.58)
		_bits[i].rotation = Vector3(a, a * 2.0, 0)
	_until_break -= delta
	if _until_break <= 0.0 and not game.puppet:
		_until_break = Cats.BREAKS_AFTER
		game.break_something(position)
