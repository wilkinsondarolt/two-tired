class_name House
## The level, drawn as a grid. One character is one 1x1 metre cell.
##
##   #  wall          .  floor
##   C  crib          T  changing table   D  diaper shelf    O  rocking chair
##   R  bottle rack   F  formula          H  bottle warmer   S  sink
##   A  cat food      o  cat bowl         K  counter         b  bin
##   U  laundry basket   W  washer        X  dryer            N  wardrobe (two cells)
##   M  dining table (one seat per cell)
##   L  litter box      E  stove           J  desk with a computer   G  play mat
##   Z  bed (one long station per side)   Y  sofa (one seat per cell)
##   t  toilet           s  washbasin     w  bathtub (one long station)
##   n  nightstand, P  plant, B  toys, I  fridge, V  TV (two cells), q  laundry sink (just furniture)

const WALL := 0.26

const MAP: Array[String] = [
	"###################",
	"#w.t#C.DTb#RFHSIA.#",
	"#w..#.....#.......#",
	"#..s#O....#.KEK.MM#",
	"#...#BG...#......b#",
	"##.####..##..#..###",
	"#...NN#..PJ..#..WX#",
	"#...........o#....#",
	"#..ZZ.#Y....V#...U#",
	"#.nZZn#Y....V#LL.q#",
	"###################",
]

const KINDS := {
	"C": "crib", "T": "table", "D": "diapers", "O": "rocker",
	"R": "rack", "F": "formula", "H": "warmer", "S": "sink",
	"A": "cat_food", "o": "bowl", "K": "counter", "b": "bin",
	"U": "hamper", "W": "washer", "X": "dryer", "N": "wardrobe", "L": "litter",
	"Z": "bed", "Y": "sofa", "P": "plant", "B": "toys", "I": "fridge",
	"t": "toilet", "s": "basin", "w": "tub", "V": "tv", "n": "nightstand", "q": "laundry_sink",
	"E": "stove", "M": "dining", "J": "desk", "G": "mat",
}

## Floor colour per room: first matching rectangle wins.
const ROOMS: Array = [
	[Rect2i(1, 1, 3, 4), Color("9fc4bd"), Color("8fb6af")],
	[Rect2i(5, 1, 5, 4), Color("8fa6c9"), Color("879ec2")],
	[Rect2i(11, 1, 7, 4), Color("d9c9a8"), Color("cbb994")],
	[Rect2i(1, 6, 5, 4), Color("a58bb3"), Color("9d83ab")],
	[Rect2i(14, 6, 4, 4), Color("d5d6cc"), Color("a3bcc9")],
	[Rect2i(0, 0, 19, 11), Color("b98d63"), Color("b1855c")],
]

## In the back wall, over the one free cell beside it.
const FRONT_DOOR := Vector2i(17, 0)

const PARENT_STARTS: Array[Vector2i] = [Vector2i(8, 3), Vector2i(12, 4)]
const CAT_STARTS: Array[Vector2i] = [Vector2i(9, 7), Vector2i(15, 7)]


static func width() -> int:
	return MAP[0].length()


static func height() -> int:
	return MAP.size()


static func at(cell: Vector2i) -> String:
	if cell.x < 0 or cell.y < 0 or cell.x >= width() or cell.y >= height():
		return "#"
	return MAP[cell.y][cell.x]


static func is_floor(cell: Vector2i) -> bool:
	return at(cell) == "."


## The way furniture on a cell faces: away from the wall behind it, into the
## room, with its back to the camera only if it must. Without a wall it faces
## any open side.
static func front(cell: Vector2i) -> Vector2i:
	var open: Array[Vector2i] = []
	for side: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		if is_floor(cell + side):
			if at(cell - side) == "#":
				return side
			open.append(side)
	return open[0] if open else Vector2i.DOWN


static func to_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - (width() - 1) * 0.5, 0.0, cell.y - (height() - 1) * 0.5)


static func to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x + (width() - 1) * 0.5), roundi(pos.z + (height() - 1) * 0.5))


static func floor_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in height():
		for x in width():
			if is_floor(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	return cells


static func build_nav() -> AStarGrid2D:
	var nav := AStarGrid2D.new()
	nav.region = Rect2i(0, 0, width(), height())
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in height():
		for x in width():
			nav.set_point_solid(Vector2i(x, y), not is_floor(Vector2i(x, y)))
	return nav


## Builds floor, walls and colliders. Returns the window panes, which the game
## recolours as the sun comes up.
static func build_shell(root: Node3D) -> Array[MeshInstance3D]:
	var windows: Array[MeshInstance3D] = []
	for y in height():
		for x in width():
			var cell := Vector2i(x, y)
			var pos := to_world(cell)
			if at(cell) == "#":
				_wall(root, cell, pos)
				if y == 0 and x in [2, 6, 12, 14]:
					windows.append(_window(root, pos))
				elif cell == FRONT_DOOR:
					windows.append(_front_door(root, pos))
			else:
				_floor(root, cell, pos)
				if not is_floor(cell):
					_collider(root, pos, Vector3(0.94, 1.0, 0.94))
	_rug(root, Vector2(2, 3), Vector2(1.1, 0.8), Color("fbf3e4"), Color("f2a7b5"))
	_rug(root, Vector2(7, 3), Vector2(2.6, 1.7), Color("f3d9a4"), Color("eec985"))
	_rug(root, Vector2(9.5, 8.5), Vector2(3.0, 1.7), Color("c9665a"), Color("d98072"))
	_rug(root, Vector2(3.5, 7.5), Vector2(3.4, 1.7), Color("6f78b8"), Color("8188c4"))
	_decorate_baby_room(root)
	_decorate_kitchen(root)
	return windows


static func _floor(root: Node3D, cell: Vector2i, pos: Vector3) -> void:
	for room: Array in ROOMS:
		var rect: Rect2i = room[0]
		if rect.has_point(cell):
			var tint: Color = room[1] if (cell.x + cell.y) % 2 == 0 else room[2]
			Props.box(root, Vector3(1, 0.2, 1), pos + Vector3(0, -0.1, 0), tint, 0.015)
			return


## The back wall is a solid run. Every other wall is a thin post with an arm
## towards each neighbouring wall; the outer ones hug the inside of their cell.
static func _wall(root: Node3D, cell: Vector2i, pos: Vector3) -> void:
	var tall := 0.7
	if cell.y == 0:
		_wall_piece(root, pos + Vector3(0, 0, 0.3), Vector3(1.0, 1.9, 0.4), Color("bfe0d8") if cell.x < 4 else Color("a8d5e8") if cell.x < 10 else Color("e9dcc9"))
		return
	if cell.x == 0:
		_wall_piece(root, pos + Vector3(0.5 - WALL * 0.5, 0, 0), Vector3(WALL, tall, 1.0), Color("f1e6d6"))
		return
	if cell.x == width() - 1:
		_wall_piece(root, pos - Vector3(0.5 - WALL * 0.5, 0, 0), Vector3(WALL, tall, 1.0), Color("f1e6d6"))
		return
	if cell.y == height() - 1:
		_wall_piece(root, pos - Vector3(0, 0, 0.5 - WALL * 0.5), Vector3(1.0, 0.25, WALL), Color("f1e6d6"))
		return
	_floor(root, cell, pos)
	_wall_piece(root, pos, Vector3(WALL, tall, WALL), Color("f1e6d6"))
	var arm := 0.5 - WALL * 0.5
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if at(cell + side) == "#":
			var along := Vector3(side.x, 0, side.y)
			var size := Vector3(arm if side.x else WALL, tall, arm if side.y else WALL)
			_wall_piece(root, pos + along * (WALL + arm) * 0.5, size, Color("f1e6d6"))


static func _wall_piece(root: Node3D, pos: Vector3, size: Vector3, paint: Color) -> void:
	Props.box(root, size, pos + Vector3(0, size.y * 0.5, 0), paint, 0.005)
	Props.box(root, Vector3(size.x, 0.07, size.z), pos + Vector3(0, size.y + 0.03, 0), Color("6b5470"), 0.005)
	_collider(root, pos, Vector3(size.x, 1, size.z))


static func _window(root: Node3D, pos: Vector3) -> MeshInstance3D:
	Props.box(root, Vector3(0.96, 0.96, 0.06), pos + Vector3(0, 1.3, 0.5), Color("fdfaf3"), 0.03)
	var pane := Props.box(root, Vector3(0.8, 0.8, 0.06), pos + Vector3(0, 1.3, 0.52), Color.WHITE, 0.02)
	pane.material_override = StandardMaterial3D.new()
	pane.material_override.emission_enabled = true
	Props.box(root, Vector3(0.05, 0.8, 0.04), pos + Vector3(0, 1.3, 0.56), Color("fdfaf3"), 0.01)
	Props.box(root, Vector3(0.8, 0.05, 0.04), pos + Vector3(0, 1.3, 0.56), Color("fdfaf3"), 0.01)
	return pane


## With a little window that lights up in the morning too, and a mat.
static func _front_door(root: Node3D, pos: Vector3) -> MeshInstance3D:
	var red := Color("c9503f")
	Props.box(root, Vector3(0.98, 1.74, 0.06), pos + Vector3(0, 0.87, 0.5), Color("fdfaf3"), 0.02)
	Props.box(root, Vector3(0.8, 1.64, 0.08), pos + Vector3(0, 0.82, 0.52), red, 0.02)
	for x: float in [-0.18, 0.18]:
		Props.box(root, Vector3(0.26, 0.56, 0.03), pos + Vector3(x, 0.42, 0.565), red.darkened(0.18), 0.012)
	Props.ball(root, 0.05, pos + Vector3(0.3, 0.84, 0.6), Color("f7cf5e"))
	Props.box(root, Vector3(0.05, 0.13, 0.02), pos + Vector3(0.3, 0.84, 0.565), Color("f7cf5e"), 0.008)
	Props.box(root, Vector3(0.58, 0.46, 0.03), pos + Vector3(0, 1.26, 0.56), Color("fdfaf3"), 0.012)
	var pane := Props.box(root, Vector3(0.48, 0.36, 0.03), pos + Vector3(0, 1.26, 0.575), Color.WHITE, 0.01)
	pane.material_override = StandardMaterial3D.new()
	pane.material_override.emission_enabled = true
	Props.box(root, Vector3(0.04, 0.36, 0.02), pos + Vector3(0, 1.26, 0.595), Color("fdfaf3"), 0.008)
	Props.box(root, Vector3(0.84, 0.03, 0.5), pos + Vector3(0, 0.012, 0.95), Color("7a5a3c"), 0.012)
	Props.box(root, Vector3(0.72, 0.03, 0.38), pos + Vector3(0, 0.02, 0.95), Color("a67c52"), 0.012)
	return pane


static func _decorate_baby_room(root: Node3D) -> void:
	var wall := to_world(Vector2i(0, 0)).z + 0.53
	var letters := ["B", "E", "B", "Ê"] if Lang.is_portuguese() else ["B", "A", "B", "Y"]
	var paints := [Color("f2758a"), Color("f7cf5e"), Color("fbfaf5"), Color("f0954a")]
	for i in 4:
		var mesh := TextMesh.new()
		mesh.text = letters[i]
		mesh.font = Hud.bolder(load("res://fonts/Fredoka.ttf"), 700)
		mesh.font_size = 64
		mesh.depth = 0.08
		Props.add(root, mesh, Vector3(-1.85 + i * 0.5, 1.4, wall), paints[i], 0.35)
	# A mobile over the middle of the crib, on an arm from the back rail. The
	# nudge makes up for the camera, which sees tall things here lean left.
	var crib := to_world(Vector2i(5, 1)) + Vector3(0.1, -0.2, 0)
	var cream := Color("fbf3e4")
	Props.tube(root, 0.02, 1.0, crib + Vector3(0, 1.35, -0.42), cream)
	Props.box(root, Vector3(0.04, 0.04, 0.46), crib + Vector3(0, 1.85, -0.21), cream, 0.015)
	Props.box(root, Vector3(0.52, 0.04, 0.04), crib + Vector3(0, 1.85, 0), cream, 0.015)
	for i in 3:
		var spot := crib + Vector3((i - 1) * 0.22, 1.72, 0)
		Props.tube(root, 0.008, 0.25, spot, cream)
		Props.ball(root, 0.07, spot + Vector3(0, -0.16, 0), paints[i])


## Tiles, a cupboard, a clay water filter and a clock, all on the back wall.
static func _decorate_kitchen(root: Node3D) -> void:
	var cream := Color("fbf3e4")
	var blue := Color("5b8fc4")
	# Between the corner and the front door.
	var tiles := to_world(Vector2i(13, 0)) + Vector3(0.5, 0, 0.5)
	Props.box(root, Vector3(5.98, 0.48, 0.02), tiles + Vector3(0, 1.04, 0), Color("f7fafc"), 0.005)
	for y: float in [0.83, 1.27]:
		Props.box(root, Vector3(5.98, 0.04, 0.03), tiles + Vector3(0, y, 0), blue, 0.005)
	for i in 15:
		var flower := Props.box(root, Vector3(0.17, 0.17, 0.03), tiles + Vector3(-2.8 + i * 0.4, 1.05, 0), blue, 0.01)
		flower.rotation.z = PI / 4
	var cupboard := to_world(Vector2i(11, 0)) + Vector3(0, 1.58, 0.64)
	Props.box(root, Vector3(0.94, 0.5, 0.3), cupboard, Color("5d9c9a"), 0.03)
	for x: float in [-0.23, 0.23]:
		Props.box(root, Vector3(0.42, 0.42, 0.03), cupboard + Vector3(x, 0, 0.15), Color("74b3b0"), 0.015)
		Props.box(root, Vector3(0.04, 0.12, 0.03), cupboard + Vector3(x * 0.35, -0.08, 0.175), cream, 0.01)
	var shelf := to_world(Vector2i(13, 0)) + Vector3(0, 1.3, 0.64)
	var clay := Color("d0714f")
	Props.box(root, Vector3(0.84, 0.05, 0.28), shelf, Color("c08a5a"), 0.015)
	Props.tube(root, 0.13, 0.2, shelf + Vector3(-0.14, 0.125, 0), clay)
	Props.tube(root, 0.14, 0.2, shelf + Vector3(-0.14, 0.33, 0), clay.lightened(0.12))
	Props.tube(root, 0.15, 0.03, shelf + Vector3(-0.14, 0.23, 0), clay.darkened(0.2))
	Props.ball(root, 0.14, shelf + Vector3(-0.14, 0.44, 0), cream, Vector3(1, 0.4, 1))
	Props.box(root, Vector3(0.05, 0.05, 0.08), shelf + Vector3(-0.14, 0.09, 0.15), Color("b9c3cc"), 0.015)
	for cup: Array in [[0.12, "f7cf5e"], [0.28, "f2758a"]]:
		Props.tube(root, 0.06, 0.13, shelf + Vector3(cup[0], 0.09, 0.02), Color(cup[1]), 0.07)
	_clock(root, to_world(Vector2i(16, 0)) + Vector3(0, 1.48, 0.53))


static func _clock(root: Node3D, pos: Vector3) -> void:
	var ink := Color("2c2433")
	var clock := Node3D.new()
	clock.name = "Clock"
	clock.position = pos
	root.add_child(clock)
	Props.tube(clock, 0.3, 0.05, Vector3.ZERO, Color("e8743b")).rotation.x = PI / 2
	Props.tube(clock, 0.25, 0.05, Vector3(0, 0, 0.012), Color("fffaf0")).rotation.x = PI / 2
	for i in 4:
		var mark := Vector3(0, 0.2, 0.04).rotated(Vector3.BACK, i * PI / 2)
		Props.ball(clock, 0.02, mark, ink, Vector3(1, 1, 0.4))
	for hand: Array in [["Hour", 0.12, 0.045, ink], ["Minute", 0.19, 0.03, Color("c9412a")]]:
		var pivot := Node3D.new()
		pivot.name = hand[0]
		clock.add_child(pivot)
		Props.box(pivot, Vector3(hand[2], hand[1], 0.015), Vector3(0, hand[1] * 0.5, 0.05), hand[3], 0.005)
	Props.ball(clock, 0.03, Vector3(0, 0, 0.055), ink, Vector3(1, 1, 0.5))


## Puts the wall clock at an hour of the day.
static func set_clock(root: Node3D, hours: float) -> void:
	root.get_node("Clock/Hour").rotation.z = -TAU * fmod(hours / 12.0, 1.0)
	root.get_node("Clock/Minute").rotation.z = -TAU * fmod(hours, 1.0)


static func _rug(root: Node3D, cell: Vector2, size: Vector2, outer: Color, inner: Color) -> void:
	var pos := to_world(Vector2i.ZERO) + Vector3(cell.x, 0, cell.y)
	Props.box(root, Vector3(size.x, 0.03, size.y), pos + Vector3(0, 0.012, 0), outer, 0.012)
	Props.box(root, Vector3(size.x - 0.3, 0.03, size.y - 0.3), pos + Vector3(0, 0.02, 0), inner, 0.012)


static func _collider(root: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position.y = 0.5
	body.position = pos
	body.add_child(shape)
	root.add_child(body)
