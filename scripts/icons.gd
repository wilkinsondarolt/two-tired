class_name Icons
extends Node
## Photographs every item model once, so the HUD icons match the 3D props.

const SIZE := 128

var _shots := {}


func _ready() -> void:
	for item: int in Items.NAMES:
		if item != Items.NONE:
			_shots[item] = _shoot(item)


func of(item: int) -> Texture2D:
	return _shots[item]


func _shoot(item: int) -> Texture2D:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var model := Items.build(item)
	model.rotation.y = 0.5 if item == Items.BABY else -0.45
	view.add_child(model)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color(0, 0, 0, 0)
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_energy = 0.55
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.86 if item == Items.BABY else 0.6
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.15, 1.6), Vector3(0, 0.2, 0))
	return view.get_texture()
