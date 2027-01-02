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
			Props.box(s, Vector3(1.94, 1.2, 0.7), Vector3(0, 0.6, -0.1), WOOD)
			Props.box(s, Vector3(1.98, 0.07, 0.76), Vector3(0, 1.22, -0.09), WOOD.darkened(0.12), 0.02)
			for i in 4:
				var x := -0.705 + i * 0.47
				Props.box(s, Vector3(0.44, 1.02, 0.06), Vector3(x, 0.62, 0.25), Color("d7a471"), 0.02)
				Props.ball(s, 0.035, Vector3(x + (0.15 if i % 2 == 0 else -0.15), 0.62, 0.31), CREAM)
		"bed":
			# One side of a double bed; the two sides meet in the middle.
			Props.box(s, Vector3(1.0, 0.3, 1.94), Vector3(0, 0.2, 0), WOOD, 0.01)
			Props.box(s, Vector3(0.98, 0.2, 1.84), Vector3(0, 0.42, 0), CREAM, 0.03)
			Props.box(s, Vector3(1.0, 0.12, 1.15), Vector3(0, 0.5, 0.36), Color("6f78b8"), 0.01)
			Props.box(s, Vector3(1.0, 0.13, 0.2), Vector3(0, 0.505, -0.2), Color("aab0e0"), 0.01)
			Props.box(s, Vector3(0.74, 0.16, 0.4), Vector3(0, 0.58, -0.64), Color("ffffff"), 0.08)
			Props.box(s, Vector3(1.0, 0.7, 0.1), Vector3(0, 0.37, -0.93), WOOD, 0.01)
		"nightstand":
			Props.box(s, Vector3(0.6, 0.48, 0.56), Vector3(-0.1, 0.25, -0.1), WOOD, 0.04)
			Props.box(s, Vector3(0.48, 0.18, 0.03), Vector3(-0.1, 0.32, 0.185), Color("d7a471"), 0.015)
			Props.ball(s, 0.025, Vector3(-0.1, 0.32, 0.21), CREAM)
			Props.tube(s, 0.1, 0.03, Vector3(-0.1, 0.505, -0.14), CREAM)
			Props.tube(s, 0.02, 0.26, Vector3(-0.1, 0.62, -0.14), CREAM)
			var shade := Props.tube(s, 0.2, 0.24, Vector3(-0.1, 0.82, -0.14), Color("ffd98a"), 0.12)
			shade.material_override = Props.mat(Color("ffd98a"), 0.6)
		"sofa":
			Props.box(s, Vector3(0.98, 0.34, 0.8), Vector3(0, 0.25, 0.04), Color("5b7fb0"), 0.08)
			Props.box(s, Vector3(0.98, 0.75, 0.24), Vector3(0, 0.5, -0.34), Color("4f719f"), 0.1)
			Props.box(s, Vector3(0.86, 0.12, 0.62), Vector3(0, 0.45, 0.08), Color("7196c8"), 0.06)
			# A cushion at each end of the sofa, and a throw over one half.
			var first := House.at(s._cell + Vector2i.UP) != "Y"
			var end := 1.0 if first else -1.0
			var cushion := Props.box(s, Vector3(0.32, 0.32, 0.13), Vector3(end * 0.33, 0.66, -0.14), Color("f7cf5e") if first else Color("f2758a"), 0.06)
			cushion.rotation = Vector3(-0.3, -end * 0.35, end * 0.2)
			if first:
				var throw := Color("fbf3e4")
				Props.box(s, Vector3(0.44, 0.04, 0.3), Vector3(-0.14, 0.885, -0.34), throw, 0.015)
				Props.box(s, Vector3(0.44, 0.3, 0.04), Vector3(-0.14, 0.75, -0.2), throw, 0.015)
				for y: float in [0.66, 0.72]:
					Props.box(s, Vector3(0.445, 0.03, 0.045), Vector3(-0.14, y, -0.2), Color("e8743b"), 0.01)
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
			Props.ball(s, 0.1, Vector3(0.2, 0.64, 0.12), Color("f7cf5e"), Vector3(1, 0.75, 1.25))
			Props.ball(s, 0.07, Vector3(0.2, 0.76, 0.19), Color("f7cf5e"))
			Props.ball(s, 0.03, Vector3(0.2, 0.75, 0.26), Color("f0954a"), Vector3(1.2, 0.5, 1))
		"basin":
			var white := Color("fbfdfe")
			Props.box(s, Vector3(0.9, 0.62, 0.6), Vector3(0, 0.32, -0.16), Color("7fb8b0"), 0.04)
			Props.box(s, Vector3(0.94, 0.14, 0.7), Vector3(0, 0.69, -0.13), white, 0.05)
			Props.ball(s, 0.27, Vector3(0, 0.76, -0.08), Color("8fd0e6"), Vector3(1.1, 0.12, 0.8))
			Props.tube(s, 0.03, 0.22, Vector3(0, 0.86, -0.38), STEEL)
			Props.box(s, Vector3(0.05, 0.05, 0.2), Vector3(0, 0.96, -0.3), STEEL, 0.02)
			# Two toothbrushes in a mug.
			Props.tube(s, 0.06, 0.13, Vector3(0.36, 0.82, -0.3), Color("f7cf5e"))
			for brush: Array in [[0.34, "f2758a"], [0.38, "74c6e8"]]:
				Props.tube(s, 0.013, 0.26, Vector3(brush[0], 0.92, -0.3), Color(brush[1]))
		"tv":
			Props.box(s, Vector3(1.8, 0.34, 0.5), Vector3(0, 0.2, -0.18), WOOD, 0.04)
			for x: float in [-0.57, 0.0, 0.57]:
				Props.box(s, Vector3(0.52, 0.22, 0.03), Vector3(x, 0.2, 0.075), Color("d7a471"), 0.015)
				Props.ball(s, 0.025, Vector3(x, 0.24, 0.1), CREAM)
			Props.box(s, Vector3(0.5, 0.05, 0.26), Vector3(0, 0.4, -0.2), Color("3a3245"), 0.02)
			# Leaning back a little, or the camera would only see its edge.
			var screen := Node3D.new()
			screen.position = Vector3(0, 0.42, -0.14)
			screen.rotation.x = -0.35
			s.add_child(screen)
			Props.box(screen, Vector3(1.5, 0.86, 0.08), Vector3(0, 0.44, 0), Color("3a3245"), 0.03)
			s._light = Props.box(screen, Vector3(1.38, 0.74, 0.02), Vector3(0, 0.44, 0.045), Color("2c2433"), 0.008)
			# Its own paint, which changes all the time.
			s._light.material_override = StandardMaterial3D.new()
		"laundry_sink":
			# A tanque: a deep tub with a ribbed washboard.
			var stone := Color("eef1ee")
			Props.box(s, Vector3(0.5, 0.45, 0.4), Vector3(0, 0.22, -0.1), stone.darkened(0.1), 0.05)
			Props.box(s, Vector3(0.94, 0.36, 0.78), Vector3(0, 0.6, -0.04), stone, 0.06)
			Props.box(s, Vector3(0.42, 0.02, 0.6), Vector3(-0.2, 0.785, -0.02), Color("6fb8d8"), 0.008)
			Props.box(s, Vector3(0.34, 0.03, 0.6), Vector3(0.24, 0.79, -0.02), stone.darkened(0.06), 0.01)
			for i in 5:
				Props.box(s, Vector3(0.3, 0.03, 0.04), Vector3(0.24, 0.81, -0.24 + i * 0.11), stone.darkened(0.18), 0.012)
			Props.tube(s, 0.03, 0.3, Vector3(-0.2, 0.9, -0.38), STEEL)
			Props.box(s, Vector3(0.05, 0.05, 0.2), Vector3(-0.2, 1.04, -0.3), STEEL, 0.02)
			Props.box(s, Vector3(0.16, 0.07, 0.1), Vector3(0.3, 0.85, -0.34), Color("74c6e8"), 0.03)
		"stove":
			_cabinet(s, Color("e9e2d6"), Color("3a3245"))
			Props.box(s, Vector3(0.66, 0.4, 0.03), Vector3(0, 0.3, 0.455), Color("59626e"), 0.02)
			Props.box(s, Vector3(0.5, 0.24, 0.02), Vector3(0, 0.3, 0.47), Color("2c2433"), 0.01)
			for x: float in [-0.3, -0.1, 0.1, 0.3]:
				Props.ball(s, 0.035, Vector3(x, 0.64, 0.46), Color("e8743b"), Vector3(1, 1, 0.6))
			for spot: Vector2 in [Vector2(-0.24, -0.2), Vector2(0.24, -0.2), Vector2(0, 0.14)]:
				Props.tube(s, 0.15, 0.015, Vector3(spot.x, 0.815, spot.y), Color("6b6478"))
			s._light = Props.ball(s, 0.045, Vector3(0.4, 0.8, 0.42), Color("5b5566"))
			var pan := Node3D.new()
			pan.position = Vector3(0, 0.83, 0.06)
			s.add_child(pan)
			s._props.append(pan)
			Props.tube(pan, 0.26, 0.2, Vector3(0, 0.1, 0), Color("d9483b"))
			for x: float in [-0.3, 0.3]:
				Props.box(pan, Vector3(0.12, 0.04, 0.1), Vector3(x, 0.15, 0), Color("d9483b"), 0.02)
			s._drum = Node3D.new()
			s._drum.position.y = 0.21
			pan.add_child(s._drum)
			Props.ball(s._drum, 0.26, Vector3.ZERO, Color("ee7a6c"), Vector3(1, 0.3, 1))
			Props.ball(s._drum, 0.045, Vector3(0, 0.1, 0), CREAM)
			for i in 3:
				Props.ball(s._drum, 0.05 + i * 0.015, Vector3(sin(i * 2.2) * 0.07, 0.24 + i * 0.12, 0), Color("ffffff"))
		"dining":
			# A chair, and one half of the table in front of it.
			var left := House.at(s._cell + Vector2i.LEFT) != "M"
			var inner := 1.0 if left else -1.0
			Props.box(s, Vector3(0.52, 0.08, 0.46), Vector3(0, 0.4, -0.18), Color("e8b04a"), 0.03)
			Props.box(s, Vector3(0.52, 0.5, 0.07), Vector3(0, 0.66, -0.43), Color("e8b04a"), 0.03)
			for x: float in [-0.21, 0.21]:
				Props.box(s, Vector3(0.06, 0.4, 0.06), Vector3(x, 0.2, -0.4), WOOD, 0.015)
			Props.box(s, Vector3(0.98 if left else 0.94, 0.07, 0.56), Vector3(0.01 * inner, 0.68, 0.4), WOOD, 0.02)
			for z: float in [0.2, 0.6]:
				Props.box(s, Vector3(0.08, 0.65, 0.08), Vector3(-0.4 * inner, 0.33, z), WOOD.darkened(0.15), 0.02)
			# A runner, a place mat with a fork, and flowers in the middle.
			Props.box(s, Vector3(0.52, 0.015, 0.36), Vector3(-0.06 * inner, 0.722, 0.38), Color("f2a7b5") if left else Color("a9d8ee"), 0.006)
			Props.box(s, Vector3(0.025, 0.015, 0.22), Vector3(-0.06 * inner - 0.2, 0.735, 0.38), STEEL, 0.005)
			if left:
				Props.tube(s, 0.06, 0.16, Vector3(0.48, 0.8, 0.48), Color("5b8fc4"), 0.075)
				for flower: Array in [[-0.07, 0.0, "f2758a"], [0.07, 0.02, "f7cf5e"], [0.0, -0.06, "fbfaf5"]]:
					Props.tube(s, 0.01, 0.16, Vector3(0.48 + flower[0] * 0.6, 0.93, 0.48 + flower[1]), Color("5da26a"))
					Props.ball(s, 0.055, Vector3(0.48 + flower[0], 1.03, 0.48 + flower[1]), Color(flower[2]))
		"desk":
			Props.box(s, Vector3(0.98, 0.07, 0.7), Vector3(0, 0.68, -0.08), Color("d7a471"), 0.02)
			for x: float in [-0.43, 0.43]:
				Props.box(s, Vector3(0.06, 0.66, 0.6), Vector3(x, 0.33, -0.08), WOOD, 0.02)
			Props.box(s, Vector3(0.08, 0.2, 0.08), Vector3(0, 0.8, -0.34), Color("59626e"), 0.02)
			# Leaning back, so the camera sees what's on it.
			var monitor := Node3D.new()
			monitor.position = Vector3(0, 0.84, -0.3)
			monitor.rotation.x = -0.3
			s.add_child(monitor)
			Props.box(monitor, Vector3(0.74, 0.48, 0.05), Vector3(0, 0.24, 0), Color("3a3245"), 0.02)
			s._light = Props.box(monitor, Vector3(0.66, 0.4, 0.02), Vector3(0, 0.24, 0.03), Color("2c2433"), 0.006)
			s._light.material_override = StandardMaterial3D.new()
			s._drum = Node3D.new()
			monitor.add_child(s._drum)
			for line: Array in [[-0.08, 0.36, 0.42], [-0.02, 0.28, 0.54], [-0.1, 0.2, 0.38], [-0.05, 0.12, 0.48]]:
				Props.box(s._drum, Vector3(line[2], 0.035, 0.01), Vector3(line[0], line[1], 0.043), CREAM, 0.003)
			# A mug, and the keyboard the cats are after.
			Props.tube(s, 0.06, 0.13, Vector3(0.36, 0.78, 0.06), Color("f2758a"))
			var keys := Props.box(s, Vector3(0.46, 0.035, 0.17), Vector3(-0.06, 0.735, 0.1), CREAM, 0.01)
			s._props.append(keys)
			for i in 3:
				Props.box(keys, Vector3(0.4, 0.012, 0.03), Vector3(0, 0.02, -0.05 + i * 0.05), Color("aab4c0"), 0.004)
		"mat":
			Props.box(s, Vector3(0.96, 0.05, 0.92), Vector3(0, 0.05, 0), Color("8fc9b5"), 0.02)
			for i in 4:
				var spot := Vector3(-0.22 if i % 2 == 0 else 0.22, 0.072, -0.2 if i < 2 else 0.2)
				Props.box(s, Vector3(0.4, 0.02, 0.36), spot, [Color("f7cf5e"), Color("f2a7b5"), Color("a9d8ee"), Color("fbf3e4")][i], 0.008)
			# An arch with things to reach for, at the far side from the camera.
			var arch := Color("f0954a")
			for x: float in [-0.44, 0.44]:
				Props.tube(s, 0.03, 0.56, Vector3(x, 0.3, 0.34), arch)
			Props.box(s, Vector3(0.92, 0.06, 0.06), Vector3(0, 0.58, 0.34), arch, 0.025)
			for toy: Array in [[-0.22, "f2758a"], [0.0, "f7cf5e"], [0.22, "74c6e8"]]:
				Props.tube(s, 0.008, 0.16, Vector3(toy[0], 0.49, 0.34), CREAM)
				Props.ball(s, 0.065, Vector3(toy[0], 0.38, 0.34), Color(toy[1]))
		"door":
			# The door itself is part of the wall; this is what waits on the mat.
			var parcel := Items.build(Items.PARCEL)
			parcel.position = Vector3(-0.12, 0.03, 0.78)
			parcel.rotation.y = 0.25
			s.add_child(parcel)
			s._props.append(parcel)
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
