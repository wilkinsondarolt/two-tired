class_name NightSetup
extends RefCounted
## What the players picked on the title screen.

const FAMILIES: Array = [
	{"label": "Mom and dad", "parents": ["mom", "dad"]},
	{"label": "Two moms", "parents": ["mom", "mom"]},
	{"label": "Two dads", "parents": ["dad", "dad"]},
	{"label": "Solo mom", "parents": ["mom"]},
	{"label": "Solo dad", "parents": ["dad"]},
]

enum Feeding { FORMULA, BOTH, BREAST }

const PARENT_NAMES: Array[String] = ["Sam", "Alex"]
const CAT_NAMES: Array[String] = ["Mango", "Pixel"]
## To flip through with a gamepad, which can't type.
const PARENT_IDEAS: Array[String] = ["Sam", "Alex", "Robin", "Jo", "Kim", "Charlie", "Noa", "Max", "Ari", "Lee"]
const CAT_IDEAS: Array[String] = ["Mango", "Pixel", "Biscuit", "Noodle", "Olive", "Pickle", "Toast", "Waffle", "Miso", "Beans"]
const NAME_LENGTH := 10
const SAVE := "user://names.cfg"

## Level.NIGHT or Level.DAY.
var level := Level.NIGHT
var family := 0
## One player looking after both parents, switching between them.
var one_player := false
## Each player on a screen of their own.
var online := false
var feeding := Feeding.FORMULA
## What was typed on the title; a blank one means the usual name.
var parent_names: Array[String] = PARENT_NAMES.duplicate()
var cat_names: Array[String] = CAT_NAMES.duplicate()
## The parts of each look somebody changed; see Looks.
var parent_looks: Array[Dictionary] = [{}, {}]
var cat_looks: Array[Dictionary] = [{}, {}]


func parent_name(i: int) -> String:
	var typed := parent_names[i].strip_edges()
	return typed if typed else PARENT_NAMES[i]


func cat_name(i: int) -> String:
	var typed := cat_names[i].strip_edges()
	return typed if typed else CAT_NAMES[i]


func parent_look(i: int) -> Dictionary:
	var role: String = parents()[mini(i, parents().size() - 1)]
	return Looks.usual_parent(i, role).merged(parent_looks[i], true)


func cat_look(i: int) -> Dictionary:
	return Looks.usual_cat(i).merged(cat_looks[i], true)


func save_family() -> void:
	var file := ConfigFile.new()
	file.set_value("family", "kind", family)
	file.set_value("family", "level", level)
	file.set_value("family", "feeding", feeding)
	for i in 2:
		file.set_value("parents", str(i), parent_name(i))
		file.set_value("cats", str(i), cat_name(i))
		file.set_value("parent_looks", str(i), parent_looks[i])
		file.set_value("cat_looks", str(i), cat_looks[i])
	file.save(SAVE)


func load_family() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE) != OK:
		return
	family = clampi(int(file.get_value("family", "kind", 0)), 0, FAMILIES.size() - 1)
	level = clampi(int(file.get_value("family", "level", 0)), 0, Level.COUNT - 1)
	feeding = clampi(int(file.get_value("family", "feeding", 0)), 0, Feeding.size() - 1) as Feeding
	for i in 2:
		parent_names[i] = str(file.get_value("parents", str(i), PARENT_NAMES[i])).left(NAME_LENGTH)
		cat_names[i] = str(file.get_value("cats", str(i), CAT_NAMES[i])).left(NAME_LENGTH)
		parent_looks[i] = Looks.cleaned(file.get_value("parent_looks", str(i), {}), false)
		cat_looks[i] = Looks.cleaned(file.get_value("cat_looks", str(i), {}), true)


## The family as plain data, for the other player's game.
func packed() -> Dictionary:
	return {"level": level, "family": family, "feeding": feeding, "parents": parent_names, "cats": cat_names,
		"parent_looks": parent_looks, "cat_looks": cat_looks}


static func unpacked(from: Dictionary) -> NightSetup:
	var night := NightSetup.new()
	night.online = true
	night.family = clampi(int(from.get("family", 0)), 0, FAMILIES.size() - 1)
	night.level = clampi(int(from.get("level", 0)), 0, Level.COUNT - 1)
	night.feeding = clampi(int(from.get("feeding", 0)), 0, Feeding.size() - 1) as Feeding
	for i in 2:
		night.parent_names[i] = str(from.parents[i]).left(NAME_LENGTH)
		night.cat_names[i] = str(from.cats[i]).left(NAME_LENGTH)
		night.parent_looks[i] = Looks.cleaned(from.parent_looks[i], false)
		night.cat_looks[i] = Looks.cleaned(from.cat_looks[i], true)
	return night


func by_day() -> bool:
	return level == Level.DAY


func parents() -> Array:
	return FAMILIES[family].parents


func is_lone() -> bool:
	return parents().size() == 1


func can_breastfeed() -> bool:
	return range(parents().size()).any(nurses)


func nurses(i: int) -> bool:
	return parent_look(i).nurses == 1


func switches() -> bool:
	return one_player and not is_lone() and not plays_online()


func plays_online() -> bool:
	return online and not is_lone()


func feeding_hint() -> String:
	if not can_breastfeed():
		return "Formula: a few steps in the kitchen. Nobody here is set to breastfeed."
	if not breastfeeds():
		return "Formula: a few steps in the kitchen, and anyone can do it."
	var who := (" %s " % tr("or")).join(range(parents().size()).filter(nurses).map(parent_name))
	if uses_bottles():
		return tr("Both: anyone can make a bottle, or %s can sit down and breastfeed.") % who
	return tr("Breastfeeding: no bottles, but %s has to sit down with the baby.") % who


func breastfeeds() -> bool:
	return feeding != Feeding.FORMULA and can_breastfeed()


## Formula is the way out when nobody here can breastfeed.
func uses_bottles() -> bool:
	return feeding != Feeding.BREAST or not can_breastfeed()
