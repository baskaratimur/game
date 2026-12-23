extends RefCounted

static func mat(tint: Color, shine := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = shine
	m.metallic = metal
	return m

static func part(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material
	n.position = pos
	parent.add_child(n)
	return n

static func box(parent: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return part(parent, b, pos, m)

static func blob(parent: Node3D, pos: Vector3, radii: Vector3, m: Material) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radial_segments = 9
	b.rings = 5
	b.radius = 1
	b.height = 2
	var n := part(parent, b, pos, m)
	n.scale = radii
	return n

static func limb(parent: Node3D, a: Vector3, b: Vector3, r: float, m: Material, tip := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.radial_segments = 9
	c.bottom_radius = r
	c.top_radius = r if tip < 0 else tip
	c.height = a.distance_to(b)
	var n := part(parent, c, (a+b)/2, m)
	n.quaternion = Quaternion(Vector3.UP, (b-a).normalized())
	return n

static func collider(body: CollisionObject3D, shape: Shape3D, pos: Vector3) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = pos
	body.add_child(node)
	return node

static func ray(world: Node3D, a: Vector3, b: Vector3, mask := 1, exclude: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a,b,mask,exclude)
	return world.get_world_3d().direct_space_state.intersect_ray(q)

static func batch(parent: Node3D, mesh: Mesh, m: Material, poses: Array, colors: Array) -> void:
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	data.mesh = mesh
	data.instance_count = poses.size()
	for i in poses.size():
		data.set_instance_transform(i, poses[i])
		data.set_instance_color(i, colors[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = data
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
