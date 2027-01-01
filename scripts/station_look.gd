class_name StationLook
## The furniture models, one per station kind.

const WOOD := Color("c08a5a")
const CREAM := Color("fbf3e4")
const STEEL := Color("b9c3cc")
const TEAL := Color("5d9c9a")


static func build(s: Station) -> void:
	match s.kind:
		"crib":
			Props.box(s, Vector3(0.94, 0.16, 0.9), Vector3(0, 0.28, 0), CREAM)
			Props.box(s, Vector3(0.84, 0.14, 0.78), Vector3(0, 0.4, 0), Color("a9d8ee"))
			Props.box(s, Vector3(0.08, 0.95, 0.9), Vector3(-0.45, 0.5, 0), WOOD)
			Props.box(s, Vector3(0.08, 0.95, 0.9), Vector3(0.45, 0.5, 0), WOOD)
			for i in 6:
				Props.tube(s, 0.025, 0.5, Vector3(-0.35 + i * 0.14, 0.55, -0.42), WOOD)
				Props.tube(s, 0.025, 0.3, Vector3(-0.35 + i * 0.14, 0.42, 0.42), WOOD)
			Props.box(s, Vector3(0.94, 0.06, 0.06), Vector3(0, 0.82, -0.42), WOOD, 0.02)
			Props.box(s, Vector3(0.94, 0.06, 0.06), Vector3(0, 0.58, 0.42), WOOD, 0.02)
		"table":
			_cabinet(s, Color("f5b9a6"), CREAM)
			Props.box(s, Vector3(0.86, 0.1, 0.72), Vector3(0, 0.85, 0), Color("bfe6d3"), 0.05)
		"diapers":
			_cabinet(s, Color("f5b9a6"), CREAM)
			for i in 3:
				var pack := Items.build(Items.DIAPER)
				pack.position = Vector3(-0.1, 0.8 + i * 0.14, 0)
				s.add_child(pack)
				s._props.append(pack)
		"rocker":
			Props.box(s, Vector3(0.72, 0.14, 0.66), Vector3(0, 0.42, 0.02), Color("e58f7b"))
			Props.box(s, Vector3(0.72, 0.8, 0.14), Vector3(0, 0.8, -0.32), Color("e58f7b"))
			for x: float in [-0.36, 0.36]:
				Props.box(s, Vector3(0.08, 0.08, 0.9), Vector3(x, 0.08, 0), WOOD, 0.03)
				Props.box(s, Vector3(0.08, 0.08, 0.64), Vector3(x, 0.62, 0), WOOD, 0.03)
				Props.box(s, Vector3(0.06, 0.55, 0.06), Vector3(x, 0.34, 0.24), WOOD, 0.02)
				Props.box(s, Vector3(0.06, 0.55, 0.06), Vector3(x, 0.34, -0.26), WOOD, 0.02)
		"rack":
			_cabinet(s, TEAL, CREAM)
			Props.box(s, Vector3(0.8, 0.06, 0.5), Vector3(0, 0.83, 0), STEEL, 0.02)
			for i in Station.BOTTLES:
				var bottle := Items.build(Items.BOTTLE)
				bottle.position = Vector3(-0.32 + i * 0.3, 0.86, 0)
				s.add_child(bottle)
				s._props.append(bottle)
		"formula":
			_cabinet(s, TEAL, CREAM)
			var tin := Items.build(Items.FORMULA)
			tin.position = Vector3(-0.1, 0.8, -0.1)
			s.add_child(tin)
			s._props.append(tin)
		"warmer":
			_cabinet(s, TEAL, CREAM)
			Props.tube(s, 0.27, 0.2, Vector3(0, 0.9, 0), Color("f3efe8"), 0.24)
			Props.tube(s, 0.18, 0.02, Vector3(0, 1.005, 0), Color("5b5566"))
			s._light = Props.ball(s, 0.05, Vector3(0, 0.9, 0.26), Color("5b5566"))
		"sink":
			_cabinet(s, TEAL, CREAM)
			Props.box(s, Vector3(0.7, 0.04, 0.5), Vector3(0, 0.82, 0.04), STEEL, 0.015)
			Props.box(s, Vector3(0.56, 0.03, 0.36), Vector3(0, 0.84, 0.04), Color("6fb8d8"), 0.01)
			Props.tube(s, 0.035, 0.4, Vector3(0, 1.0, -0.3), STEEL)
			Props.box(s, Vector3(0.07, 0.07, 0.3), Vector3(0, 1.2, -0.18), STEEL, 0.03)
		"counter":
			_cabinet(s, TEAL, CREAM)
		"cat_food":
			_cabinet(s, TEAL, CREAM)
			for i in 2:
				var pack := Items.build(Items.CAT_FOOD)
				pack.position = Vector3(-0.32 + i * 0.33, 0.8, 0)
				s.add_child(pack)
				s._props.append(pack)
		"bowl":
			Props.box(s, Vector3(0.86, 0.04, 0.6), Vector3(0, 0.02, 0), Color("8fc9b5"), 0.015)
			for x: float in [-0.2, 0.2]:
				Props.tube(s, 0.15, 0.12, Vector3(x, 0.1, 0), Color("f2758a"), 0.18)
				s._props.append(Props.ball(s, 0.15, Vector3(x, 0.15, 0), Color("8a5a34"), Vector3(1, 0.4, 1)))
		"litter":
			Props.box(s, Vector3(0.84, 0.1, 0.72), Vector3(0, 0.06, 0), Color("8a6fb0"), 0.04)
			Props.box(s, Vector3(0.74, 0.1, 0.62), Vector3(0, 0.1, 0), Color("e6d9bd"), 0.03)
			# Low at the front, so the cat can step in.
			Props.box(s, Vector3(0.84, 0.34, 0.07), Vector3(0, 0.18, -0.34), Color("8a6fb0"), 0.03)
			Props.box(s, Vector3(0.84, 0.14, 0.07), Vector3(0, 0.1, 0.34), Color("8a6fb0"), 0.03)
			for x: float in [-0.4, 0.4]:
				Props.box(s, Vector3(0.07, 0.28, 0.74), Vector3(x, 0.15, 0), Color("8a6fb0"), 0.03)
			for spot: Vector2 in [Vector2(-0.2, -0.08), Vector2(0.14, -0.14), Vector2(0.02, 0.12), Vector2(0.24, 0.1)]:
				s._props.append(Props.ball(s, 0.075, Vector3(spot.x, 0.17, spot.y), Color("7d5a32"), Vector3(1.3, 0.8, 0.9)))
		"bin":
			Props.tube(s, 0.27, 0.62, Vector3(0, 0.31, 0), Color("7d8794"), 0.32)
			Props.tube(s, 0.34, 0.07, Vector3(0, 0.65, 0), Color("59626e"))
			Props.ball(s, 0.06, Vector3(0, 0.71, 0), Color("59626e"))
		"hamper":
			Props.tube(s, 0.32, 0.6, Vector3(0, 0.3, 0), Color("d9b382"), 0.4)
			Props.tube(s, 0.42, 0.06, Vector3(0, 0.6, 0), Color("b98d5c"))
			var clothes := Items.build(Items.DIRTY_LAUNDRY)
			clothes.position.y = 0.58
			s.add_child(clothes)
			s._props.append(clothes)
		"washer":
			Props.box(s, Vector3(0.9, 0.95, 0.86), Vector3(0, 0.48, 0), Color("f3f6f8"))
			Props.box(s, Vector3(0.8, 0.02, 0.2), Vector3(0, 0.96, -0.28), STEEL, 0.008)
			var lid := Props.tube(s, 0.31, 0.06, Vector3(0, 0.97, 0.06), Color("59626e"))
			lid.name = "Lid"
			s._drum = Node3D.new()
			s._drum.position = Vector3(0, 1.0, 0.06)
			s._drum.rotation.x = -PI / 2
			s.add_child(s._drum)
			Props.box(s._drum, Vector3(0.42, 0.12, 0.03), Vector3.ZERO, Color("7cc7e8"), 0.01)
			Props.box(s._drum, Vector3(0.12, 0.42, 0.03), Vector3.ZERO, Color("a9def2"), 0.01)
		"dryer":
			# The washer opens at the top; this one has its window at the front.
			Props.box(s, Vector3(0.9, 0.95, 0.86), Vector3(0, 0.48, 0), Color("ffe2b8"))
			Props.box(s, Vector3(0.84, 0.03, 0.8), Vector3(0, 0.96, 0), Color("f0a868"), 0.01)
			Props.ball(s, 0.05, Vector3(0.3, 0.84, 0.43), Color("e8743b"), Vector3(1, 1, 0.5))
			Props.box(s, Vector3(0.34, 0.08, 0.02), Vector3(-0.18, 0.84, 0.43), Color("59626e"), 0.01)
			Props.tube(s, 0.33, 0.05, Vector3(0, 0.42, 0.43), CREAM).rotation.x = PI / 2
			Props.tube(s, 0.27, 0.06, Vector3(0, 0.42, 0.435), Color("59626e")).rotation.x = PI / 2
			s._drum = Node3D.new()
			s._drum.position = Vector3(0, 0.42, 0.46)
			s.add_child(s._drum)
			var load := Node3D.new()
			s._drum.add_child(load)
			s._props.append(load)
			for i in 3:
				var a := i * TAU / 3.0
				Props.ball(load, 0.12, Vector3(cos(a), sin(a), 0) * 0.12, [Color("7cc7e8"), Color("fdf6e8"), Color("ff9f8a")][i], Vector3(1, 0.8, 0.35))
		"wardrobe":
			Props.box(s, Vector3(0.94, 1.35, 0.7), Vector3(0, 0.68, -0.08), WOOD)
			for x: float in [-0.23, 0.23]:
				Props.box(s, Vector3(0.42, 1.15, 0.06), Vector3(x, 0.7, 0.27), Color("d7a471"), 0.02)
				Props.ball(s, 0.035, Vector3(x * 0.3, 0.7, 0.33), CREAM)
		"bed":
			Props.box(s, Vector3(0.96, 0.3, 1.94), Vector3(0, 0.2, 0), WOOD)
			Props.box(s, Vector3(0.9, 0.2, 1.84), Vector3(0, 0.42, 0), CREAM, 0.09)
			Props.box(s, Vector3(0.95, 0.12, 1.15), Vector3(0, 0.5, 0.36), Color("6f78b8"), 0.05)
			Props.box(s, Vector3(0.66, 0.16, 0.4), Vector3(0, 0.58, -0.64), Color("ffffff"), 0.08)
			Props.box(s, Vector3(0.96, 0.85, 0.1), Vector3(0, 0.45, -0.95), WOOD)
		"sofa":
			Props.box(s, Vector3(0.98, 0.34, 0.8), Vector3(0, 0.25, 0.04), Color("5b7fb0"), 0.08)
			Props.box(s, Vector3(0.98, 0.75, 0.24), Vector3(0, 0.5, -0.34), Color("4f719f"), 0.1)
			Props.box(s, Vector3(0.86, 0.12, 0.62), Vector3(0, 0.45, 0.08), Color("7196c8"), 0.06)
		"fridge":
			var steel := Color("bfe3dc")
			Props.box(s, Vector3(0.9, 1.5, 0.84), Vector3(0, 0.76, -0.04), steel, 0.06)
			Props.box(s, Vector3(0.84, 0.42, 0.06), Vector3(0, 1.26, 0.39), steel.lightened(0.25), 0.03)
			Props.box(s, Vector3(0.84, 0.92, 0.06), Vector3(0, 0.55, 0.39), steel.lightened(0.25), 0.03)
			for bar: Vector2 in [Vector2(1.18, 0.16), Vector2(0.84, 0.28)]:
				Props.box(s, Vector3(0.05, bar.y, 0.05), Vector3(-0.32, bar.x, 0.45), STEEL, 0.02)
			# A drawing and some magnets.
			Props.box(s, Vector3(0.3, 0.36, 0.01), Vector3(0.12, 0.62, 0.425), Color("ffffff"), 0.004)
			Props.ball(s, 0.07, Vector3(0.07, 0.62, 0.43), Color("f0954a"), Vector3(1, 1, 0.2))
			Props.ball(s, 0.05, Vector3(0.18, 0.56, 0.43), Color("5b5566"), Vector3(1, 1, 0.2))
			for magnet: Array in [[Vector3(0.12, 0.79, 0.44), "f2758a"], [Vector3(0.28, 1.34, 0.44), "f7cf5e"], [Vector3(0.14, 1.22, 0.44), "74c6e8"]]:
				Props.ball(s, 0.04, magnet[0], Color(magnet[1]), Vector3(1, 1, 0.5))
		"toilet":
			var white := Color("fbfdfe")
			Props.box(s, Vector3(0.62, 0.42, 0.24), Vector3(0, 0.66, -0.34), white, 0.05)
			Props.box(s, Vector3(0.66, 0.06, 0.28), Vector3(0, 0.89, -0.34), Color("dfe9ee"), 0.02)
			Props.ball(s, 0.045, Vector3(0, 0.93, -0.34), STEEL, Vector3(1, 0.5, 1))
			Props.tube(s, 0.17, 0.34, Vector3(0, 0.17, 0), white, 0.24)
			Props.ball(s, 0.3, Vector3(0, 0.38, 0.05), white, Vector3(0.95, 0.35, 1.15))
			# The lid is up.
			Props.ball(s, 0.27, Vector3(0, 0.455, 0.06), Color("dfe9ee"), Vector3(0.95, 0.16, 1.15))
			Props.ball(s, 0.18, Vector3(0, 0.485, 0.08), Color("8fd0e6"), Vector3(0.95, 0.12, 1.2))
			Props.box(s, Vector3(0.48, 0.5, 0.05), Vector3(0, 0.72, -0.18), Color("dfe9ee"), 0.02)
		"tub":
			var white := Color("fbfdfe")
			Props.box(s, Vector3(0.9, 0.5, 1.86), Vector3(0, 0.3, 0), white, 0.14)
			Props.box(s, Vector3(0.94, 0.08, 1.9), Vector3(0, 0.55, 0), Color("e6eef2"), 0.035)
			Props.box(s, Vector3(0.7, 0.04, 1.6), Vector3(0, 0.58, 0), Color("8fd0e6"), 0.018)
			for foam: Array in [[-0.18, 0.5, 0.13], [0.04, 0.58, 0.16], [0.2, 0.42, 0.11], [-0.02, 0.36, 0.1], [0.18, 0.64, 0.1]]:
				Props.ball(s, foam[2], Vector3(foam[0], 0.6, foam[1]), Color("ffffff"), Vector3(1, 0.7, 1))
			# Taps at the far end, and somebody small's duck.
			Props.tube(s, 0.035, 0.26, Vector3(0, 0.7, -0.86), STEEL)
			Props.box(s, Vector3(0.05, 0.05, 0.22), Vector3(0, 0.82, -0.77), STEEL, 0.02)
			for x: float in [-0.16, 0.16]:
				Props.ball(s, 0.05, Vector3(x, 0.63, -0.86), STEEL)
			Props.ball(s, 0.1, Vector3(0.06, 0.64, -0.2), Color("f7cf5e"), Vector3(1, 0.75, 1.25))
			Props.ball(s, 0.07, Vector3(0.06, 0.76, -0.13), Color("f7cf5e"))
			Props.ball(s, 0.03, Vector3(0.06, 0.75, -0.06), Color("f0954a"), Vector3(1.2, 0.5, 1))
		"toys":
			var fur := Color("b98552")
			Props.ball(s, 0.24, Vector3(-0.12, 0.24, 0), fur)
			Props.ball(s, 0.19, Vector3(-0.12, 0.58, 0.02), fur)
			Props.ball(s, 0.08, Vector3(-0.12, 0.54, 0.17), Color("ecd0a4"))
			for x: float in [-0.27, 0.03]:
				Props.ball(s, 0.075, Vector3(x, 0.74, 0), fur)
				Props.ball(s, 0.1, Vector3(x, 0.1, 0.2), fur)
				Props.ball(s, 0.025, Vector3(-0.12 + (x + 0.12) * 0.45, 0.62, 0.195), Color("2c2433"))
			Props.box(s, Vector3(0.2, 0.2, 0.2), Vector3(0.3, 0.1, 0.1), Color("f2758a"), 0.03)
			Props.box(s, Vector3(0.2, 0.2, 0.2), Vector3(0.3, 0.1, -0.16), Color("74c6e8"), 0.03)
			Props.box(s, Vector3(0.2, 0.2, 0.2), Vector3(0.3, 0.3, -0.02), Color("f7cf5e"), 0.03)
		"plant":
			Props.tube(s, 0.2, 0.36, Vector3(0, 0.18, 0), Color("d0714f"), 0.27)
			for i in 7:
				var a := i * TAU / 7.0
				Props.ball(s, 0.2, Vector3(cos(a) * 0.2, 0.62 + (i % 3) * 0.14, sin(a) * 0.2), Color("5da26a") if i % 2 else Color("71b87a"), Vector3(0.8, 1.2, 0.8))


static func _cabinet(s: Station, body: Color, top: Color) -> void:
	Props.box(s, Vector3(0.98, 0.72, 0.9), Vector3(0, 0.36, 0), body, 0.04)
	Props.box(s, Vector3(1.0, 0.1, 0.96), Vector3(0, 0.76, 0), top, 0.03)
	Props.box(s, Vector3(0.3, 0.04, 0.04), Vector3(0, 0.56, 0.46), top, 0.015)
