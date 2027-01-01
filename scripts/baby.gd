class_name Baby
extends Node3D
## The boss of the house. Lies on a station or in a parent's arms.

const BURP_TIME := 2.4

var game: Game
## A Station or a Parent.
var place: Node3D
var crying := false
## Nothing on the list is about the baby, so they sleep, in the crib or in arms.
var asleep := true

var _model: Node3D
var _mouth: MeshInstance3D
var _eyes: Array[Node3D] = []


func setup(p_game: Game, crib: Station) -> void:
	game = p_game
	place = crib
	_model = Items.build(Items.BABY)
	add_child(_model)
	_eyes.assign(_model.find_children("Eye*", "", true, false))
	_mouth = Props.ball(_model, 0.07, Vector3(-0.33, 0.32, 0), Color("a83248"))


func move_to(where: Node3D) -> void:
	if place is Parent:
		place.hold(Items.NONE)
	place = where
	if place is Parent:
		place.hold(Items.BABY)


func feeding_offer(p: Parent) -> Offer:
	if p.held == Items.WARM_BOTTLE:
		if game.chores.active("feed"):
			return Offer.yes("Feed the baby", _fed.bind(p), 2.6)
		return Offer.no("Not hungry yet")
	if p.held == Items.COLD_BOTTLE:
		return Offer.no("Too cold, warm it up")
	return null


## For whoever is holding them: a pat on the back after a feed.
func offer(p: Parent) -> Offer:
	if place == p and game.chores.active("burp"):
		return Offer.yes("Burp the baby", burped.bind(p), BURP_TIME)
	return null


func burped(p: Parent) -> void:
	game.sfx.play("burp")
	game.chores.complete("burp", p, "Burp!")


func change(p: Parent) -> void:
	p.hold(Items.DIRTY_DIAPER)
	game.chores.complete("diaper", p)


func _fed(p: Parent) -> void:
	p.hold(Items.DIRTY_BOTTLE)
	game.chores.complete("feed", p)


func _process(_delta: float) -> void:
	crying = game.running and game.chores.baby_is_upset()
	asleep = not game.chores.baby_needs_something()
	for eye in _eyes:
		# Squashed into a thin line, like a closed lid.
		eye.scale = Vector3(0.3, 0.6, 1.5) if asleep else Vector3.ONE
	global_position = place.baby_spot()
	rotation.y = 0.0
	if place is Parent:
		rotation.y = place._model.rotation.y
	_model.rotation.x = sin(game.clock * 18.0) * 0.16 if crying else sin(game.clock * 1.8) * 0.03
	_mouth.visible = crying
	_mouth.scale = Vector3.ONE * (0.8 + absf(sin(game.clock * 7.0)) * 0.6)
