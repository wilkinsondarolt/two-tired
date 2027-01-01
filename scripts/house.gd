class_name House
## The level, drawn as a grid. One character is one 1x1 metre cell.
##
##   #  wall          .  floor
##   C  crib          T  changing table   D  diaper shelf    O  rocking chair
##   R  bottle rack   F  formula          H  bottle warmer   S  sink
##   A  cat food      o  cat bowl         K  counter         b  bin
##   U  laundry basket   W  washer        X  dryer            N  wardrobe
##   L  litter box
##   Z  bed (one long station)            Y  sofa (one seat per cell)
##   P  plant, B  toys, I  fridge, t  toilet, w  bathtub, two cells long (just furniture)

const WALL := 0.26

const MAP: Array[String] = [
	"###################",
	"#C.DTb.#RFKHKSIA.b#",
	"#......#..........#",
	"#O.....#...KKK....#",
	"#B................#",
	"##..######...##..##",
	"#.....#YY....#X..W#",
	"#Z...........#...t#",
	"#Z....#..........w#",
	"#N....#P...oK#LLUw#",
	"###################",
]

const KINDS := {
	"C": "crib", "T": "table", "D": "diapers", "O": "rocker",
	"R": "rack", "F": "formula", "H": "warmer", "S": "sink",
	"A": "cat_food", "o": "bowl", "K": "counter", "b": "bin",
	"U": "hamper", "W": "washer", "X": "dryer", "N": "wardrobe", "L": "litter",
	"Z": "bed", "Y": "sofa", "P": "plant", "B": "toys", "I": "fridge",
	"t": "toilet", "w": "tub",
}

## Floor colour per room: first matching rectangle wins.
const ROOMS: Array = [
	[Rect2i(1, 1, 6, 4), Color("8fa6c9"), Color("879ec2")],
	[Rect2i(8, 1, 10, 4), Color("d9c9a8"), Color("cbb994")],
	[Rect2i(1, 6, 5, 4), Color("a58bb3"), Color("9d83ab")],
	[Rect2i(14, 6, 4, 4), Color("9fc4bd"), Color("8fb6af")],
	[Rect2i(0, 0, 19, 11), Color("b98d63"), Color("b1855c")],
]

## In the back wall, over the one free cell beside it.
const FRONT_DOOR := Vector2i(16, 0)

const PARENT_STARTS: Array[Vector2i] = [Vector2i(5, 3), Vector2i(9, 4)]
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
## room. Without a wall it faces any open side, towards the camera if it can.
static func front(cell: Vector2i) -> Vector2i:
	var open: Array[Vector2i] = []
	for side: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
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
				if y == 0 and x in [3, 10, 13]:
					windows.append(_window(root, pos))
				elif cell == FRONT_DOOR:
					windows.append(_front_door(root, pos))
			else:
				_floor(root, cell, pos)
				if not is_floor(cell):
					_collider(root, pos, Vector3(0.94, 1.0, 0.94))
	_rug(root, Vector2i(3, 3), Vector2(3.0, 1.7), Color("f3d9a4"), Color("eec985"))
	_rug(root, Vector2i(9, 8), Vector2(3.4, 1.5), Color("c9665a"), Color("d98072"))
	_rug(root, Vector2i(3, 8), Vector2(1.8, 2.2), Color("6f78b8"), Color("8188c4"))
	_decorate_baby_room(root)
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
		_wall_piece(root, pos + Vector3(0, 0, 0.3), Vector3(1.0, 1.9, 0.4), Color("a8d5e8") if cell.x < 8 else Color("e9dcc9"))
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
		Props.add(root, mesh, Vector3(-5.0 + i * 0.52, 1.4, wall), paints[i], 0.35)
	# A mobile over the middle of the crib, on an arm from the back rail. The
	# nudge makes up for the camera, which sees tall things here lean left.
	var crib := to_world(Vector2i(1, 1)) + Vector3(0.19, -0.2, 0)
	var cream := Color("fbf3e4")
	Props.tube(root, 0.02, 1.0, crib + Vector3(0, 1.35, -0.42), cream)
	Props.box(root, Vector3(0.04, 0.04, 0.46), crib + Vector3(0, 1.85, -0.21), cream, 0.015)
	Props.box(root, Vector3(0.52, 0.04, 0.04), crib + Vector3(0, 1.85, 0), cream, 0.015)
	for i in 3:
		var spot := crib + Vector3((i - 1) * 0.22, 1.72, 0)
		Props.tube(root, 0.008, 0.25, spot, cream)
		Props.ball(root, 0.07, spot + Vector3(0, -0.16, 0), paints[i])


static func _rug(root: Node3D, cell: Vector2i, size: Vector2, outer: Color, inner: Color) -> void:
	var pos := to_world(cell)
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
