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

var family := 0
## One player looking after both parents, switching between them.
var one_player := false
var breastfeeding := false


func parents() -> Array:
	return FAMILIES[family].parents


func is_lone() -> bool:
	return parents().size() == 1


func can_breastfeed() -> bool:
	return parents().has("mom")


func switches() -> bool:
	return one_player and not is_lone()


func breastfeeds() -> bool:
	return breastfeeding and can_breastfeed()
