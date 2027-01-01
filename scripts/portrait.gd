class_name Portrait
extends SubViewportContainer
## A live model of one parent or cat, in a little world of its own.

var _holder: Node3D
var _is_cat := false


func setup(is_cat: bool, height: float) -> void:
	_is_cat = is_cat
	stretch = true
	custom_minimum_size.y = height
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color(0, 0, 0, 0)
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_energy = 0.5
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.15 if is_cat else 1.95
	view.add_child(camera)
	var middle := 0.36 if is_cat else 0.86
	camera.look_at_from_position(Vector3(0, middle + 1.0, 4), Vector3(0, middle, 0))
	_holder = Node3D.new()
	# The models only pose here; nothing in them may run without a game.
	_holder.process_mode = Node.PROCESS_MODE_DISABLED
	_holder.rotation.y = 0.75 if is_cat else 0.3
	view.add_child(_holder)


func wear(look: Dictionary) -> void:
	for old in _holder.get_children():
		old.queue_free()
	if _is_cat:
		var cat := Cat.new()
		_holder.add_child(cat)
		cat.build_model(look)
	else:
		var parent := Parent.new()
		_holder.add_child(parent)
		parent.build_model(look)
