class_name Chores
extends Node
## The to-do list at the top of the screen: spawns chores, ages them, pays out.

class Chore:
	var type: String
	var left: float
	var total: float
	var late := false

const TYPES := {
	"feed": {"title": "Feed the baby", "steps": "Bottle > Formula > Warmer > Baby", "icon": Items.WARM_BOTTLE, "time": 50.0, "points": 30, "baby": true},
	"burp": {"title": "Burp the baby", "steps": "Pick up > Pat back", "icon": Items.BURP, "time": 30.0, "points": 10, "baby": true},
	"diaper": {"title": "Change diaper", "steps": "Baby to table > Diaper > Bin", "icon": Items.DIAPER, "time": 42.0, "points": 25, "baby": true},
	"cuddle": {"title": "Rock to sleep", "steps": "Baby to the rocking chair", "icon": Items.BABY, "time": 38.0, "points": 20, "baby": true},
	"laundry": {"title": "Do the laundry", "steps": "Basket > Washer > Dryer > Wardrobe", "icon": Items.CLEAN_LAUNDRY, "time": 75.0, "points": 35, "baby": false},
	"cats": {"title": "Feed the cats", "steps": "Cat food > Bowl", "icon": Items.CAT_FOOD, "time": 40.0, "points": 10, "baby": false},
	"litter": {"title": "Scoop the litter", "steps": "Both litter boxes > Bin", "icon": Items.LITTER, "time": 50.0, "points": 20, "baby": false},
	"cook": {"title": "Cook a meal", "steps": "Fridge > Stove > Eat at the table", "icon": Items.MEAL, "time": 65.0, "points": 30, "baby": false},
	"tummy": {"title": "Tummy time", "steps": "Baby to the play mat > Play", "icon": Items.PLAY, "time": 45.0, "points": 20, "baby": true},
	"parcel": {"title": "Get the package", "steps": "Front door > Counter > Diapers", "icon": Items.PARCEL, "time": 55.0, "points": 25, "baby": false},
	"work": {"title": "Get some work done", "steps": "Computer in the living room", "icon": Items.LAPTOP, "time": 70.0, "points": 35, "baby": false},
}
## Replaces "feed" when the family only breastfeeds.
const NURSING := {"title": "Breastfeed", "steps": "Take the baby to any seat", "icon": Items.MILK, "time": 42.0, "points": 30, "baby": true}
## What "feed" says when the family does both and no bottle is under way yet.
const EITHER_STEPS := "Bottle, or take the baby to a seat"
## What cooking is called at night.
const SNACK := "Midnight snack"
## Never by chance, only after a feed.
const AFTER_FEED := "burp"
## The cats see to these: the chore starts once they have eaten or been.
const CAT_MADE: Array[String] = ["cats", "litter"]
const LATE_PENALTY := 10

var game: Game
var list: Array[Chore] = []
var done := 0

var _time := 0.0
var _opened := 0
var _next := 14.0
var _last := ""


func info(type: String) -> Dictionary:
	if type == "feed" and game.night_setup.breastfeeds():
		if not game.night_setup.uses_bottles():
			return NURSING
		if step("feed") == 0:
			return TYPES.feed.merged({"steps": EITHER_STEPS}, true)
	if type == "cook" and not game.night_setup.by_day():
		return TYPES.cook.merged({"title": SNACK}, true)
	return TYPES[type]


func opening() -> Array:
	return Level.OPENINGS[game.night_setup.level]


func _physics_process(delta: float) -> void:
	if not game.running:
		return
	if game.puppet:
		for chore in list:
			chore.left -= delta
		return
	_time += delta
	if _opened < opening().size():
		if _time >= opening()[_opened][0] * game.ease_off():
			_bring(opening()[_opened][1])
			_opened += 1
	else:
		_next -= delta
		if _next <= 0.0:
			_next = lerpf(12.0, 8.5, game.night()) * game.ease_off()
			_add_random()
	for chore in list:
		chore.left -= delta
		if chore.left <= 0.0 and not chore.late:
			chore.late = true
			game.add_score(-LATE_PENALTY, game.baby.global_position if TYPES[chore.type].baby else Vector3(0, 0, 0), "Too late!")
			game.sfx.play("late")


func _add_random() -> void:
	var options := TYPES.keys().filter(func(type: String) -> bool: return Level.has(game.night_setup.level, type) and type not in [_last, AFTER_FEED] and not active(type) and not game.cats.busy_with(type))
	if not options.is_empty():
		_bring(options.pick_random())


func _bring(type: String) -> void:
	if type in CAT_MADE:
		_last = type
		game.cats.send(type)
	else:
		add(type)


func add(type: String) -> void:
	if active(type):
		return
	var chore := Chore.new()
	chore.type = type
	chore.total = info(type).time * game.ease_off()
	chore.left = chore.total
	list.append(chore)
	if type != AFTER_FEED:
		_last = type
	game.sfx.play("bell" if type == "parcel" else "new")
	if type == "parcel":
		game.station("door").deliver()
	elif type == "laundry":
		game.station("hamper").add_laundry()
	elif type == "cats":
		game.station("bowl").fill_bowl(0)
	elif type == "litter" and not game.litter_soiled():
		for s in game.stations:
			if s.kind == "litter":
				s.soil()


## Which of a chore's steps is next, counting from 0.
func step(type: String) -> int:
	match type:
		"feed":
			if not game.night_setup.uses_bottles():
				return 0
			if game.around(Items.WARM_BOTTLE):
				return 3
			if game.around(Items.COLD_BOTTLE):
				return 2
			return 1 if game.around(Items.BOTTLE) else 0
		"burp":
			return 1 if game.baby.place is Parent else 0
		"diaper":
			return 1 if game.baby.place == game.station("table") else 0
		"laundry":
			if game.around(Items.CLEAN_LAUNDRY):
				return 3
			if game.around(Items.WET_LAUNDRY):
				return 2
			return 1 if game.around(Items.DIRTY_LAUNDRY) else 0
		"cats":
			return 1 if game.around(Items.CAT_FOOD) else 0
		"litter":
			return 0 if game.litter_soiled() else 1
		"cook":
			if game.around(Items.MEAL):
				return 2
			return 1 if game.around(Items.GROCERIES) else 0
		"tummy":
			return 1 if game.baby.place == game.station("mat") else 0
		"parcel":
			if game.around(Items.DIAPER_PACK):
				return 2
			return 1 if game.around(Items.PARCEL) else 0
	return 0


func find(type: String) -> Chore:
	for chore in list:
		if chore.type == type:
			return chore
	return null


func active(type: String) -> bool:
	return find(type) != null


func is_late(type: String) -> bool:
	var chore := find(type)
	return chore != null and chore.late


func late_count() -> int:
	return list.filter(func(chore: Chore) -> bool: return chore.late).size()


func baby_needs_something() -> bool:
	return list.any(func(chore: Chore) -> bool: return TYPES[chore.type].baby)


func baby_is_upset() -> bool:
	return list.any(func(chore: Chore) -> bool:
		return TYPES[chore.type].baby and chore.left < chore.total * 0.35)


func complete(type: String, p: Parent, cheer := "Nice!") -> void:
	var chore := find(type)
	if not chore:
		return
	list.erase(chore)
	done += 1
	p.stats.chores += 1
	if type == "cats":
		game.station("bowl").fill_bowl(Station.FULL_BOWL)
	elif type == "feed":
		add(AFTER_FEED)
	if chore.late:
		game.add_score(5, p.global_position, "Finally")
		return
	var tip := roundi(info(type).points * 0.5 * chore.left / chore.total)
	game.add_score(info(type).points + tip, p.global_position, cheer)
