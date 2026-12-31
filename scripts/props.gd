class_name Props
## Builds the soft, toy-like shapes everything in the house is made of.

static var _materials := {}
static var _boxes := {}


static func mat(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := [color, glow]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.85
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		_materials[key] = m
	return _materials[key]


static func add(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = mat(color, glow)
	parent.add_child(node)
	return node


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, radius := 0.06, glow := 0.0) -> MeshInstance3D:
	return add(parent, rounded_box(size, radius), pos, color, glow)


static func ball(parent: Node3D, radius: float, pos: Vector3, color: Color, squash := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var node := add(parent, mesh, pos, color)
	node.scale = squash
	return node


static func tube(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, top := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = height
	mesh.radial_segments = 24
	return add(parent, mesh, pos, color)


static func pill(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	return add(parent, mesh, pos, color)


static func rounded_box(size: Vector3, radius: float) -> Mesh:
	var half := size * 0.5
	radius = minf(radius, minf(half.x, minf(half.y, half.z)) * 0.98)
	var key := [size, radius]
	if _boxes.has(key):
		return _boxes[key]
	var inner := half - Vector3.ONE * radius
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var us := _stops(half[u], radius)
			var vs := _stops(half[v], radius)
			var start := verts.size()
			for a in us:
				for b in vs:
					var p := Vector3.ZERO
					p[axis] = half[axis] * side
					p[u] = a
					p[v] = b
					var core := p.clamp(-inner, inner)
					var n := (p - core).normalized()
					verts.append(core + n * radius)
					normals.append(n)
			var w := vs.size()
			for i in us.size() - 1:
				for j in w - 1:
					var q := start + i * w + j
					if side > 0.0:
						indices.append_array([q, q + w + 1, q + w, q, q + 1, q + w + 1])
					else:
						indices.append_array([q, q + w, q + w + 1, q, q + w + 1, q + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_boxes[key] = mesh
	return mesh


static func _stops(half: float, radius: float) -> Array[float]:
	return [-half, -half + radius * 0.45, -half + radius, half - radius, half - radius * 0.45, half]
