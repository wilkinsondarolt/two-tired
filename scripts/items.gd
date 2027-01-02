class_name Items
## Everything a parent can hold, with its name and its little 3D model.

enum {
	NONE, BABY, DIAPER, DIRTY_DIAPER,
	BOTTLE, COLD_BOTTLE, WARM_BOTTLE, DIRTY_BOTTLE, SPOILED_BOTTLE,
	CAT_FOOD, DIRTY_LAUNDRY, CLEAN_LAUNDRY,
	MILK, # only an icon, for breastfeeding
	FORMULA, # only ever falls off its shelf
	LITTER,
	DUSTPAN, # full of whatever was swept up
	WET_LAUNDRY,
	BURP, # only an icon
	PARCEL,
	DIAPER_PACK,
	GROCERIES,
	MEAL,
	BURNT_MEAL,
	PLAY, # only an icon, for tummy time
	LAPTOP, # only an icon, for work
}

const NAMES := {
	NONE: "", BABY: "The baby", DIAPER: "Clean diaper", DIRTY_DIAPER: "Dirty diaper",
	BOTTLE: "Empty bottle", COLD_BOTTLE: "Cold bottle", WARM_BOTTLE: "Warm bottle",
	DIRTY_BOTTLE: "Used bottle", SPOILED_BOTTLE: "Spoiled bottle",
	CAT_FOOD: "Cat food", DIRTY_LAUNDRY: "Dirty laundry", CLEAN_LAUNDRY: "Clean laundry", MILK: "Milk", FORMULA: "Formula",
	LITTER: "Used litter", DUSTPAN: "Full dustpan", WET_LAUNDRY: "Wet laundry", BURP: "Burp",
	PARCEL: "Parcel", DIAPER_PACK: "Pack of diapers", GROCERIES: "Groceries", MEAL: "Hot meal", BURNT_MEAL: "Burnt meal",
	PLAY: "Rattle", LAPTOP: "Laptop",
}

## Set for each night from how the parents look.
static var baby_skin := Looks.SKINS[1]


static func build(item: int) -> Node3D:
	var root := Node3D.new()
	match item:
		BABY:
			Props.pill(root, 0.17, 0.52, Vector3(0.08, 0.17, 0), Color("ffe38a")).rotation.z = PI / 2
			Props.ball(root, 0.17, Vector3(-0.25, 0.2, 0), baby_skin)
			for z: float in [-0.05, 0.05]:
				Props.ball(root, 0.03, Vector3(-0.27, 0.36, z), Color("2c2433")).name = "Eye%d" % int(z > 0)
			Props.ball(root, 0.06, Vector3(-0.4, 0.22, 0), Color("a86b3c"))
		DIAPER:
			Props.box(root, Vector3(0.38, 0.14, 0.3), Vector3(0, 0.08, 0), Color("fbfaf5"), 0.06)
			Props.box(root, Vector3(0.39, 0.05, 0.1), Vector3(0, 0.13, 0), Color("74c6e8"), 0.02)
		DIRTY_DIAPER:
			Props.ball(root, 0.19, Vector3(0, 0.15, 0), Color("cdbf8e"), Vector3(1, 0.8, 1))
			Props.ball(root, 0.09, Vector3(0.04, 0.29, 0.03), Color("7d5a32"))
		BOTTLE:
			_bottle(root, Color("e9f3f7"), Color("f2a3b3"))
		COLD_BOTTLE:
			_bottle(root, Color("8fc4ee"), Color("f2a3b3"))
		WARM_BOTTLE:
			_bottle(root, Color("fff3d6"), Color("ff8e5c"))
		DIRTY_BOTTLE:
			_bottle(root, Color("a9a58f"), Color("c08a92"))
		SPOILED_BOTTLE:
			_bottle(root, Color("6d5a3a"), Color("c08a92"))
		MILK:
			Props.ball(root, 0.19, Vector3(0, 0.17, 0), Color("a9d8f2"))
			Props.tube(root, 0.172, 0.28, Vector3(0, 0.39, 0), Color("a9d8f2"), 0.0)
			Props.ball(root, 0.05, Vector3(-0.07, 0.2, 0.15), Color("ffffff"))
		BURP:
			Props.ball(root, 0.17, Vector3(0.05, 0.3, 0), Color("b9dd9a"))
			Props.ball(root, 0.12, Vector3(-0.13, 0.17, 0.05), Color("cdeab2"))
			Props.ball(root, 0.06, Vector3(-0.2, 0.01, 0.08), Color("b9dd9a"))
			Props.ball(root, 0.04, Vector3(0.0, 0.37, 0.15), Color("ffffff"))
		CAT_FOOD:
			Props.box(root, Vector3(0.3, 0.42, 0.18), Vector3(0, 0.21, 0), Color("e8743b"), 0.03)
			Props.ball(root, 0.09, Vector3(0, 0.22, 0.08), Color("fff3d6"), Vector3(1, 1, 0.4))
		FORMULA:
			Props.tube(root, 0.22, 0.42, Vector3(0, 0.21, 0), Color("f7cf5e"))
			Props.tube(root, 0.23, 0.07, Vector3(0, 0.45, 0), Color("fbf3e4"))
			Props.ball(root, 0.11, Vector3(0, 0.2, 0.2), Color("fbf3e4"), Vector3(1, 1, 0.3))
		LITTER:
			Props.ball(root, 0.2, Vector3(0, 0.17, 0), Color("8fbf7f"), Vector3(1, 0.85, 1))
			Props.tube(root, 0.06, 0.1, Vector3(0, 0.36, 0), Color("8fbf7f"))
			for x: float in [-0.07, 0.07]:
				Props.ball(root, 0.07, Vector3(x, 0.43, 0), Color("71a662"), Vector3(1.1, 0.7, 0.6))
		DUSTPAN:
			var pan := Color("5f9fd6")
			Props.box(root, Vector3(0.42, 0.04, 0.34), Vector3(0, 0.06, 0), pan, 0.015)
			Props.box(root, Vector3(0.42, 0.14, 0.04), Vector3(0, 0.11, -0.16), pan, 0.015)
			for x: float in [-0.2, 0.2]:
				Props.box(root, Vector3(0.04, 0.12, 0.34), Vector3(x, 0.1, 0), pan, 0.015)
			Props.box(root, Vector3(0.08, 0.05, 0.26), Vector3(0, 0.14, -0.28), pan, 0.02)
			for i in 8:
				var a := i * 2.4
				Props.ball(root, 0.06, Vector3(cos(a) * 0.12, 0.11 + (i % 3) * 0.03, sin(a) * 0.09), [Color("8a5a34"), Color("e8743b"), Color("fbf3e4")][i % 3], Vector3(1, 0.7, 1))
		DIRTY_LAUNDRY:
			_laundry(root, Color("8d7f6a"), Color("7a6f86"), Color("6d7f63"))
		WET_LAUNDRY:
			_laundry(root, Color("4f93b8"), Color("c9c2b2"), Color("c46f60"))
			for spot: Vector3 in [Vector3(-0.2, 0.05, 0.16), Vector3(0.06, 0.05, 0.2), Vector3(0.24, 0.06, 0.1)]:
				Props.ball(root, 0.045, spot, Color("8fd0f0"), Vector3(0.8, 1.3, 0.8))
		CLEAN_LAUNDRY:
			Props.box(root, Vector3(0.44, 0.11, 0.34), Vector3(0, 0.06, 0), Color("7cc7e8"), 0.04)
			Props.box(root, Vector3(0.42, 0.11, 0.32), Vector3(0, 0.17, 0), Color("fdf6e8"), 0.04)
			Props.box(root, Vector3(0.4, 0.11, 0.3), Vector3(0, 0.28, 0), Color("ff9f8a"), 0.04)
		PARCEL:
			Props.box(root, Vector3(0.44, 0.34, 0.36), Vector3(0, 0.17, 0), Color("c99a62"), 0.02)
			Props.box(root, Vector3(0.1, 0.345, 0.365), Vector3(0, 0.172, 0), Color("ecd2a2"), 0.01)
			Props.box(root, Vector3(0.14, 0.1, 0.01), Vector3(0.13, 0.2, 0.182), Color("fbfaf5"), 0.004)
		DIAPER_PACK:
			Props.box(root, Vector3(0.42, 0.36, 0.28), Vector3(0, 0.18, 0), Color("74c6e8"), 0.07)
			Props.box(root, Vector3(0.43, 0.1, 0.29), Vector3(0, 0.1, 0), Color("fbfaf5"), 0.03)
			Props.ball(root, 0.09, Vector3(0, 0.24, 0.13), Color("ffe38a"), Vector3(1, 1, 0.4))
		GROCERIES:
			Props.box(root, Vector3(0.34, 0.34, 0.24), Vector3(0, 0.17, 0), Color("d8b27a"), 0.02)
			Props.ball(root, 0.09, Vector3(-0.08, 0.37, 0.02), Color("d9483b"))
			Props.ball(root, 0.08, Vector3(0.08, 0.36, 0.05), Color("f0954a"))
			for x: float in [-0.02, 0.05, 0.11]:
				Props.ball(root, 0.06, Vector3(x, 0.44, -0.06), Color("5da26a"), Vector3(0.7, 1.5, 0.7))
		MEAL, BURNT_MEAL:
			var burnt := item == BURNT_MEAL
			Props.tube(root, 0.17, 0.05, Vector3(0, 0.04, 0), Color("fbfaf5"), 0.25)
			Props.ball(root, 0.17, Vector3(0, 0.07, 0), Color("3a3230") if burnt else Color("f4dc94"), Vector3(1, 0.5, 1))
			for i in 4:
				var a := i * 2.4
				Props.ball(root, 0.055, Vector3(cos(a) * 0.08, 0.14, sin(a) * 0.08), Color("241f20") if burnt else [Color("d9483b"), Color("5da26a")][i % 2])
			# Steam, or smoke.
			for i in 3:
				Props.ball(root, 0.035 + i * 0.012, Vector3(sin(i * 2.2) * 0.05, 0.24 + i * 0.09, 0), Color("6b6468") if burnt else Color("ffffff"))
		PLAY:
			Props.tube(root, 0.03, 0.3, Vector3(0, 0.15, 0), Color("fbfaf5"))
			Props.ball(root, 0.15, Vector3(0, 0.38, 0), Color("f2758a"))
			Props.tube(root, 0.153, 0.05, Vector3(0, 0.38, 0), Color("f7cf5e"))
			Props.ball(root, 0.055, Vector3(0, 0.02, 0), Color("74c6e8"))
		LAPTOP:
			Props.box(root, Vector3(0.48, 0.03, 0.32), Vector3(0, 0.05, 0.08), Color("aab4c0"), 0.01)
			Props.box(root, Vector3(0.4, 0.01, 0.16), Vector3(0, 0.07, 0.05), Color("4a4456"), 0.004)
			var lid := Props.box(root, Vector3(0.48, 0.34, 0.03), Vector3(0, 0.22, -0.13), Color("aab4c0"), 0.01)
			lid.rotation.x = -0.25
			var screen := Props.box(root, Vector3(0.42, 0.28, 0.02), Vector3(0, 0.222, -0.11), Color("7fc4ec"), 0.004)
			screen.rotation.x = -0.25
	return root


static func is_bottle(item: int) -> bool:
	return item >= BOTTLE and item <= SPOILED_BOTTLE


static func _bottle(root: Node3D, body: Color, cap: Color) -> void:
	Props.tube(root, 0.12, 0.3, Vector3(0, 0.15, 0), body, 0.11)
	Props.tube(root, 0.125, 0.07, Vector3(0, 0.33, 0), cap)
	Props.ball(root, 0.055, Vector3(0, 0.4, 0), Color("f6dcb8"), Vector3(1, 1.3, 1))


static func _laundry(root: Node3D, a: Color, b: Color, c: Color) -> void:
	Props.ball(root, 0.19, Vector3(-0.1, 0.13, 0.03), a, Vector3(1, 0.7, 1))
	Props.ball(root, 0.18, Vector3(0.12, 0.14, -0.04), b, Vector3(1, 0.75, 1))
	Props.ball(root, 0.16, Vector3(0.01, 0.27, 0.02), c, Vector3(1, 0.7, 1))
