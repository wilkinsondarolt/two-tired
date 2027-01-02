class_name Mess
extends Node3D
## A broken vase, or food a cat spilled. Slows down whoever walks through it.
## Sweeping fills a dustpan, which has to go in a bin.

var game: Game
## What was spilled, or NONE for the vase.
var of := Items.NONE


func _ready() -> void:
	match of:
		Items.CAT_FOOD:
			for i in 22:
				var a := i * 2.4
				Props.ball(self, 0.055, Vector3(cos(a), 0, sin(a)) * sqrt(i / 22.0) * 0.45 + Vector3(0, 0.05, 0), Color("8a5a34") if i % 3 else Color("b5793f"), Vector3(1, 0.7, 1))
			_empty(Items.CAT_FOOD)
		Items.FORMULA:
			for i in 6:
				var a := i * 2.4
				Props.ball(self, 0.26, Vector3(cos(a) * 0.2, 0.03, sin(a) * 0.17), Color("fffaf0"), Vector3(1, 0.16 + i * 0.03, 0.9))
			_empty(Items.FORMULA)
		Items.DUSTPAN:
			for i in 16:
				var a := i * 2.4
				Props.ball(self, 0.06, Vector3(cos(a), 0, sin(a)) * sqrt(i / 16.0) * 0.42 + Vector3(0, 0.05, 0), [Color("8a5a34"), Color("e8743b"), Color("fbf3e4")][i % 3], Vector3(1, 0.7, 1))
		Items.GROCERIES, Items.MEAL, Items.BURNT_MEAL:
			var burnt := of == Items.BURNT_MEAL
			for i in 14:
				var a := i * 2.4
				Props.ball(self, 0.075, Vector3(cos(a), 0, sin(a)) * sqrt(i / 14.0) * 0.42 + Vector3(0, 0.05, 0), Color("3a3230") if burnt else [Color("f4dc94"), Color("d9483b"), Color("5da26a")][i % 3], Vector3(1, 0.6, 1))
			_empty(of)
		_:
			_vase()


## The box or tin it came out of, lying on its side.
func _empty(item: int) -> void:
	var box := Items.build(item)
	box.scale = Vector3.ONE * 0.75
	box.rotation = Vector3(PI / 2, 0.9, 0)
	box.position = Vector3(-0.22, 0.14, -0.2)
	add_child(box)


func _vase() -> void:
	Props.ball(self, 0.46, Vector3(0, 0.02, 0), Color("6fb8d8"), Vector3(1, 0.05, 0.8))
	for i in 7:
		var a := i * 2.4
		var shard := Props.box(self, Vector3(0.2, 0.05, 0.14), Vector3(cos(a) * 0.3, 0.07, sin(a) * 0.25), Color("e8743b") if i % 2 else Color("fbf3e4"), 0.02)
		shard.rotation = Vector3(0.3, a, 0.2)
	Props.ball(self, 0.08, Vector3(0.15, 0.1, 0.1), Color("f2758a"))
	Props.ball(self, 0.08, Vector3(-0.2, 0.1, -0.05), Color("f7cf5e"))


func offer(p: Parent) -> Offer:
	if p.held == Items.DUSTPAN:
		return Offer.no("Empty the dustpan first")
	if p.held != Items.NONE:
		return null
	return Offer.yes("Sweep it up", _clean.bind(p), 1.8)


func _clean(p: Parent) -> void:
	game.messes.erase(self)
	p.hold(Items.DUSTPAN)
	queue_free()
