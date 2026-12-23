extends Node3D

const S = preload("res://world/shapes.gd")
# Rectangles in X/Z. Two offset entrances, then a dogleg at the north end.
const HEDGES := [
	Rect2(-6,8,24,3), Rect2(-6,-27,16,3),
	Rect2(-6,-24,4,7), Rect2(-6,-13,4,21),
	Rect2(2,-2,5,10), Rect2(2,-20,5,14),
	Rect2(2,-6,1,2), Rect2(5,-6,2,4),
	Rect2(-3,-17,1,2), Rect2(-7,-17,2,4),
	Rect2(7,-20,9,4), Rect2(14,-36,3,16),
	Rect2(7,-36,3,12), Rect2(10,-36,4,3)
]
var online := false
var walls: Array[Rect2] = []
var grid := AStarGrid2D.new()
var rng := RandomNumberGenerator.new()
var leaves := []
var tints := []
var grass := []
var blades := []
var bark := S.mat(Color("503b2b"))
var hedge := S.mat(Color("233824"))

func _ready() -> void:
	rng.seed = 125
	if online:
		var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/online.json"))
		for row in layout.walls:
			walls.append(Rect2(row[0],row[1],row[2],row[3]))
			walls.append(Rect2(layout.mirror-row[0]-row[2],row[1],row[2],row[3]))
	else:
		walls.assign(HEDGES)
	
	make_night()
	var earth := S.mat(Color("68513e"),0.65)
	earth.albedo_texture = noise_map()
	earth.uv1_scale = Vector3(12,18,1)
	solid(Vector3(18 if online else 4,-0.12,-12),Vector3(56 if online else 34,0.24,54),earth,false)
	hedge.albedo_texture = noise_map()
	hedge.uv1_triplanar = true
	hedge.uv1_scale = Vector3.ONE * 0.65
	for r in walls:
		var p := r.get_center()
		solid(Vector3(p.x,2.15,p.y),Vector3(r.size.x,4.3,r.size.y),hedge,true)
		for side in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			var length: float = r.size.y if side.x else r.size.x
			var edge: Vector2 = p + side*r.size*0.5
			grow(edge,side,length)
	# Twisted roots crossing the path and overhanging branches.
	for i in 45:
		var side := 1 if i%2 else -1
		var a := Vector3(1.94*side,0.12,rng.randf_range(-19,7))
		for j in 4:
			var b := a+Vector3(-side*rng.randf_range(0.15,0.52),0,rng.randf_range(-0.28,0.28))
			b.y = rng.randf_range(-0.025,0.012)
			S.limb(self,a,b,0.062-0.013*j,bark,0.048-0.013*j)
			a = b
	for i in 18:
		var side := 1 if i%2 else -1
		var a := Vector3(2.2*side,rng.randf_range(3.8,5.0),rng.randf_range(-22,7))
		for j in 5:
			var b := a+Vector3(-side*0.61,rng.randf_range(-0.21,0.53),rng.randf_range(-0.6,0.6))
			S.limb(self,a,b,0.14-0.025*j,bark,0.114-0.025*j)
			S.limb(self,b,b+Vector3(-side*0.35,-0.47,0.39),0.034,bark,0.002)
			a = b
	var leaf := SphereMesh.new()
	leaf.radial_segments = 5
	leaf.rings = 2
	var green := S.mat(Color.WHITE)
	green.vertex_color_use_as_albedo = true
	S.batch(self,leaf,green,leaves,tints)
	var blade := PrismMesh.new()
	blade.size = Vector3.ONE
	S.batch(self,blade,green,grass,blades)
	for i in 46:
		var root := Vector3(rng.randf_range(-10,46 if online else 20),0,rng.randf_range(-36,9))
		if not blocked(root, -0.46):
			continue
		var top := root + Vector3(rng.randf_range(-1,1),rng.randf_range(8,14),0)
		S.limb(self,root,top,0.45,bark,0.16)
		for j in 5:
			var a := root.lerp(top,rng.randf_range(0.57,0.94))
			var b := a + Vector3(rng.randf_range(-5,5),2,rng.randf_range(-4,4))
			S.limb(self,a,b,0.16,bark,0.025)
			S.blob(self,b,Vector3(2.6,1,2),hedge)
	signpost(Vector3(1.68,0,1.5),"P1-Jeruk-01",-0.8)
	signpost(Vector3(-1.65,0,-18),"P1-Jeruk-02",0.8)
	if online:
		signpost(Vector3(34.32,0,1.5),"P2-Jeruk-01",0.8)
		signpost(Vector3(10.35,0,-27),"P3-Mangga-01",2.35)
		signpost(Vector3(25.65,0,-27),"P4-Mangga-01",-2.35)
	else:
		make_grid()

func noise_map() -> NoiseTexture2D:
	var tex := NoiseTexture2D.new()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.09
	tex.noise = noise
	tex.seamless = true
	tex.color_ramp = Gradient.new()
	tex.color_ramp.colors = PackedColorArray([Color(0.22,0.26,0.19),Color.WHITE])
	return tex

func make_night() -> void:
	var w := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("354b62")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("708ba7")
	env.ambient_light_energy = 0.33
	env.fog_enabled = true
	env.fog_light_color = Color("243b49")
	env.fog_light_energy = 0.24
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 2.0
	env.fog_depth_end = 15.6
	env.fog_depth_curve = 1.65
	env.fog_density = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	w.environment = env
	add_child(w)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-32,-64,0)
	moon.light_color = Color("8daedc")
	moon.light_energy = 0.28
	moon.shadow_enabled = true
	add_child(moon)

func solid(pos: Vector3, size: Vector3, m: Material, plant: bool) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = pos
	if plant:
		body.add_to_group("plant")
	S.box(body,Vector3.ZERO,size,m)
	var shape := BoxShape3D.new()
	shape.size = size
	S.collider(body,shape,Vector3.ZERO)

func grow(edge: Vector2, side: Vector2, length: float) -> void:
	var normal := Vector3(side.x,0,side.y)
	var tangent := normal.cross(Vector3.UP)
	for i in int(length*5):
		var p := Vector3(edge.x,0,edge.y)+tangent*((i+0.5)/5.0-length/2)
		if blocked(p+normal*0.25,0.0):
			continue
		for j in (12 if OS.has_feature("web") else 25):
			var size := rng.randf_range(0.14,0.42)
			var at := p+Vector3.UP*rng.randf_range(0,4.33)
			var basis := Basis(Vector3.UP,side.angle()*-1).rotated(normal,rng.randf_range(-1,1))
			leaves.append(Transform3D(basis.scaled_local(Vector3(0.32,size,size*1.45)),at))
			tints.append(Color("374b24")*rng.randf_range(0.38,1.18))
		for j in 6:
			var tall := rng.randf_range(0.11,0.52)
			var b := Basis(Vector3.FORWARD,rng.randf_range(-0.55,0.55))
			grass.append(Transform3D(b.scaled_local(Vector3(0.047,tall,0.035)),p+normal*rng.randf_range(0.1,0.44)+Vector3.UP*tall*0.42))
			blades.append(Color("6b792e")*rng.randf_range(0.4,1.0))

func signpost(pos: Vector3, code: String, angle: float) -> void:
	var post := Node3D.new()
	add_child(post)
	post.position = pos
	post.rotation.y = angle
	S.box(post,Vector3(0,0.82,0),Vector3(0.09,1.64,0.1),bark)
	S.box(post,Vector3(0,1.52,0.08),Vector3(1.16,0.33,0.08),S.mat(Color("704426")))
	for a in [-1,1]:
		S.blob(post,Vector3(a*0.52,1.52,0.125),Vector3.ONE*0.022,bark)
	var label := Label3D.new()
	label.text = code
	label.pixel_size = 0.0027
	label.font_size = 61
	label.outline_size = 3
	label.modulate = Color("ffe9aa")
	label.shaded = true
	label.position = Vector3(0,1.52,0.128)
	post.add_child(label)

func in_hideout(point: Vector3) -> bool:
	return (point.x>1.65 and point.z> -6 and point.z< -2) or (point.x< -1.65 and point.z> -17 and point.z< -13)

func blocked(p: Vector3, margin := 0.38) -> bool:
	for r in walls:
		if r.grow(margin).has_point(Vector2(p.x,p.z)):
			return true
	return false

func make_grid() -> void:
	grid.region = Rect2i(-10,-66,39,83)
	grid.cell_size = Vector2.ONE*0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for i in range(-10,29):
		for j in range(-66,17):
			if blocked(Vector3(i*0.5,0,j*0.5)):
				grid.set_point_solid(Vector2i(i,j))

func cell(p: Vector3) -> Vector2i:
	var id := Vector2i(roundi(p.x*2),roundi(p.z*2))
	if grid.is_in_boundsv(id) and not grid.is_point_solid(id):
		return id
	for v in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if grid.is_in_boundsv(id+v) and not grid.is_point_solid(id+v):
			return id+v
	return id

func route(a: Vector3, b: Vector3) -> PackedVector2Array:
	return grid.get_point_path(cell(a),cell(b))



