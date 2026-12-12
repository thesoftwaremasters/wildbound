class_name MeshFactory
extends RefCounted
## Builds every WILDBOUND vegetation and prop mesh at runtime.
##
## Meshes are merged into a small number of surfaces so thousands of instances
## can be drawn by a single MultiMesh per species. No external model files are
## required, keeping the module lightweight and easy to extend with new biomes.

const UP := Vector3.UP


static func _append_mesh(
	verts: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array,
	mesh: Mesh,
	xform: Transform3D
) -> void:
	var arrays: Array = mesh.get_mesh_arrays()
	var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var src_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var src_uvs = arrays[Mesh.ARRAY_TEX_UV]
	var src_idx = arrays[Mesh.ARRAY_INDEX]
	var offset := verts.size()
	var normal_basis := xform.basis.inverse().transposed()
	for v in src_verts:
		verts.append(xform * v)
	for n in src_normals:
		normals.append((normal_basis * n).normalized())
	for i in src_verts.size():
		if src_uvs != null and src_uvs.size() > i:
			uvs.append(src_uvs[i])
		else:
			uvs.append(Vector2.ZERO)
	if src_idx == null or src_idx.is_empty():
		for i in src_verts.size():
			indices.append(offset + i)
	else:
		for i in src_idx:
			indices.append(offset + i)


static func _surface_mesh(
	verts: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array,
	material: Material
) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	if indices.size() > 0:
		arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


static func _combine_surfaces(surfaces: Array) -> ArrayMesh:
	var result := ArrayMesh.new()
	for surface in surfaces:
		var mesh: ArrayMesh = surface[0]
		var material: Material = surface[1]
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			result.surface_set_material(result.get_surface_count() - 1, material)
	return result


static func make_pine_mesh(bark: Material, foliage: Material) -> ArrayMesh:
	var trunk_v := PackedVector3Array()
	var trunk_n := PackedVector3Array()
	var trunk_uv := PackedVector2Array()
	var trunk_i := PackedInt32Array()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.13
	trunk.bottom_radius = 0.34
	trunk.height = 6.4
	trunk.radial_segments = 6
	trunk.rings = 1
	_append_mesh(trunk_v, trunk_n, trunk_uv, trunk_i, trunk, Transform3D(Basis(), Vector3(0, 3.2, 0)))
	var trunk_mesh := _surface_mesh(trunk_v, trunk_n, trunk_uv, trunk_i, bark)

	var leaf_v := PackedVector3Array()
	var leaf_n := PackedVector3Array()
	var leaf_uv := PackedVector2Array()
	var leaf_i := PackedInt32Array()
	var layers := [
		{"radius": 3.25, "height": 4.6, "y": 6.1},
		{"radius": 2.45, "height": 4.2, "y": 8.5},
		{"radius": 1.55, "height": 3.7, "y": 10.6},
	]
	for layer in layers:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = layer["radius"]
		cone.height = layer["height"]
		cone.radial_segments = 7
		cone.rings = 1
		var basis := Basis().rotated(UP, randf() * TAU)
		_append_mesh(leaf_v, leaf_n, leaf_uv, leaf_i, cone, Transform3D(basis, Vector3(0, layer["y"], 0)))
	var leaf_mesh := _surface_mesh(leaf_v, leaf_n, leaf_uv, leaf_i, foliage)
	return _combine_surfaces([[trunk_mesh, bark], [leaf_mesh, foliage]])


static func make_oak_mesh(bark: Material, foliage: Material) -> ArrayMesh:
	var trunk_v := PackedVector3Array()
	var trunk_n := PackedVector3Array()
	var trunk_uv := PackedVector2Array()
	var trunk_i := PackedInt32Array()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.24
	trunk.bottom_radius = 0.46
	trunk.height = 5.8
	trunk.radial_segments = 7
	trunk.rings = 1
	_append_mesh(trunk_v, trunk_n, trunk_uv, trunk_i, trunk, Transform3D(Basis(), Vector3(0, 2.9, 0)))
	# Two angled boughs add a broadleaf silhouette.
	for bough in [
		{"rot": Vector3(0.0, 0.0, 0.55), "pos": Vector3(0.7, 5.1, 0.1), "len": 3.0},
		{"rot": Vector3(0.5, 0.0, -0.5), "pos": Vector3(-0.55, 5.2, -0.2), "len": 2.8},
	]:
		var branch := CylinderMesh.new()
		branch.top_radius = 0.06
		branch.bottom_radius = 0.14
		branch.height = bough["len"]
		branch.radial_segments = 5
		var basis := Basis.from_euler(bough["rot"])
		_append_mesh(trunk_v, trunk_n, trunk_uv, trunk_i, branch, Transform3D(basis, bough["pos"]))
	var trunk_mesh := _surface_mesh(trunk_v, trunk_n, trunk_uv, trunk_i, bark)

	var leaf_v := PackedVector3Array()
	var leaf_n := PackedVector3Array()
	var leaf_uv := PackedVector2Array()
	var leaf_i := PackedInt32Array()
	var clumps := [
		{"pos": Vector3(0.0, 7.0, 0.0), "scale": Vector3(3.3, 2.3, 3.3)},
		{"pos": Vector3(2.0, 6.0, 0.65), "scale": Vector3(2.2, 1.7, 2.2)},
		{"pos": Vector3(-1.95, 6.2, -0.6), "scale": Vector3(2.3, 1.75, 2.3)},
		{"pos": Vector3(0.3, 8.4, -0.3), "scale": Vector3(2.1, 1.65, 2.1)},
	]
	for clump in clumps:
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 7
		sphere.rings = 4
		var basis := Basis().scaled(clump["scale"])
		_append_mesh(leaf_v, leaf_n, leaf_uv, leaf_i, sphere, Transform3D(basis, clump["pos"]))
	var leaf_mesh := _surface_mesh(leaf_v, leaf_n, leaf_uv, leaf_i, foliage)
	return _combine_surfaces([[trunk_mesh, bark], [leaf_mesh, foliage]])


static func make_birch_mesh(bark: Material, foliage: Material) -> ArrayMesh:
	var trunk_v := PackedVector3Array()
	var trunk_n := PackedVector3Array()
	var trunk_uv := PackedVector2Array()
	var trunk_i := PackedInt32Array()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.1
	trunk.bottom_radius = 0.22
	trunk.height = 7.4
	trunk.radial_segments = 6
	_append_mesh(trunk_v, trunk_n, trunk_uv, trunk_i, trunk, Transform3D(Basis(), Vector3(0, 3.7, 0)))
	var trunk_mesh := _surface_mesh(trunk_v, trunk_n, trunk_uv, trunk_i, bark)

	var leaf_v := PackedVector3Array()
	var leaf_n := PackedVector3Array()
	var leaf_uv := PackedVector2Array()
	var leaf_i := PackedInt32Array()
	var clumps := [
		{"pos": Vector3(0.0, 7.9, 0.0), "scale": Vector3(2.0, 2.5, 2.0)},
		{"pos": Vector3(0.9, 6.5, 0.25), "scale": Vector3(1.5, 1.7, 1.5)},
		{"pos": Vector3(-0.8, 6.9, -0.4), "scale": Vector3(1.35, 1.6, 1.35)},
	]
	for clump in clumps:
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 6
		sphere.rings = 3
		_append_mesh(leaf_v, leaf_n, leaf_uv, leaf_i, sphere, Transform3D(Basis().scaled(clump["scale"]), clump["pos"]))
	var leaf_mesh := _surface_mesh(leaf_v, leaf_n, leaf_uv, leaf_i, foliage)
	return _combine_surfaces([[trunk_mesh, bark], [leaf_mesh, foliage]])


static func make_rock_mesh(seed: int, material: Material) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 1.55
	sphere.radial_segments = 7
	sphere.rings = 4
	var arrays: Array = sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var displaced := PackedVector3Array()
	for v in verts:
		var n := v.normalized()
		var wobble := 1.0 + 0.16 * sin(v.x * 3.1 + seed) + 0.12 * sin(v.z * 4.3 - seed * 0.7) + rng.randf_range(-0.06, 0.06)
		var p := v * wobble
		p.y *= 0.72
		displaced.append(p)
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_uv := PackedVector2Array()
	for t in range(0, idx.size(), 3):
		var a := displaced[idx[t]]
		var b := displaced[idx[t + 1]]
		var c := displaced[idx[t + 2]]
		var n := (c - a).cross(b - a).normalized()
		if n.y < 0.0:
			n = -n
		out_v.append(a)
		out_v.append(b)
		out_v.append(c)
		for i in 3:
			out_n.append(n)
			out_uv.append(Vector2.ZERO)
	return _surface_mesh(out_v, out_n, out_uv, PackedInt32Array(), material)


static func make_grass_tuft(material: Material) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var height := 1.25
	var half_width := 0.72
	for k in 3:
		var angle := float(k) * PI / 3.0
		var right := Vector3(cos(angle), 0.0, sin(angle)) * half_width
		var offset := Vector3(cos(angle + PI * 0.5), 0.0, sin(angle + PI * 0.5)) * 0.12
		var base := verts.size()
		verts.append(offset - right)
		verts.append(offset + right)
		verts.append(offset + right + UP * height)
		verts.append(offset - right + UP * height)
		uvs.append(Vector2(0, 1))
		uvs.append(Vector2(1, 1))
		uvs.append(Vector2(1, 0))
		uvs.append(Vector2(0, 0))
		for i in 4:
			normals.append(Vector3(-sin(angle), 0.35, cos(angle)).normalized())
		indices.append(base)
		indices.append(base + 1)
		indices.append(base + 2)
		indices.append(base)
		indices.append(base + 2)
		indices.append(base + 3)
	return _surface_mesh(verts, normals, uvs, indices, material)


static func make_flower_card(material: Material) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var size := Vector2(0.55, 0.62)
	for k in 2:
		var angle := float(k) * PI * 0.5
		var right := Vector3(cos(angle), 0.0, sin(angle)) * size.x * 0.5
		var base := verts.size()
		verts.append(-right)
		verts.append(right)
		verts.append(right + UP * size.y)
		verts.append(-right + UP * size.y)
		uvs.append(Vector2(0, 1))
		uvs.append(Vector2(1, 1))
		uvs.append(Vector2(1, 0))
		uvs.append(Vector2(0, 0))
		for i in 4:
			normals.append(Vector3(-sin(angle), 0.3, cos(angle)).normalized())
		indices.append(base)
		indices.append(base + 1)
		indices.append(base + 2)
		indices.append(base)
		indices.append(base + 2)
		indices.append(base + 3)
	return _surface_mesh(verts, normals, uvs, indices, material)
