extends CharacterBody3D
const S = preload("res://world/shapes.gd")
const R = preload("res://rules.gd")
const Hands = preload("res://actors/hands.gd")
signal noise(origin: Vector3, radius: float)
signal sprayed(at: Vector3, normal: Vector3, direction: int)
signal fired(hit: Dictionary)
signal wounded
var camera := Camera3D.new()
var beam := SpotLight3D.new()
var hands := Hands.new()
var sounds
var hp := R.HEALTH
var ammo := R.MAG
var reload_left := 0.0
var delay := 0.0
var sensitivity := R.MOUSE
var pitch := 0.0
var stride := 0.0
var preview := 0
var paint: MeshInstance3D
var target := {}
var trigger := false
var release := false
var confirm := 0.0
var status := ""

func _ready() -> void:
	collision_layer = 2
	collision_mask = 5
	var body := CapsuleShape3D.new()
	body.radius = 0.32
	body.height = 1.8
	S.collider(self,body,Vector3.UP*0.9)
	add_child(camera)
	camera.position.y = 1.64
	camera.near = 0.018
	camera.fov = 73
	camera.current = true
	camera.add_child(hands)
	hands.scale = Vector3.ONE*0.48
	camera.add_child(beam)
	beam.position = Vector3(-0.11,-0.07,-0.285)
	beam.light_color = Color("fffaf0")
	beam.light_energy = 4.2
	beam.spot_range = R.LIGHT
	beam.spot_attenuation = 0.82
	beam.spot_angle = 29
	beam.spot_angle_attenuation = 1.8
	beam.shadow_enabled = true
	beam.shadow_bias = 0.035
	var fill := OmniLight3D.new()
	camera.add_child(fill)
	fill.omni_range = 1.65
	fill.light_energy = 0.24
	fill.light_color = Color("99bbdc")
	paint = mark(self)
	paint.top_level = true
	paint.visible = false
	paint.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.material_override.albedo_color = Color(1,1,1,0.48)

static func mark(parent: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := [Vector2(-0.29,-0.05),Vector2(0.04,-0.05),Vector2(0.04,-0.16),Vector2(0.3,0),Vector2(0.04,0.16),Vector2(0.04,0.05),Vector2(-0.29,0.05)]
	for i in Geometry2D.triangulate_polygon(PackedVector2Array(points)):
		st.add_vertex(Vector3(points[i].x,points[i].y,0))
	var m := S.mat(Color.WHITE)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return S.part(parent,st.commit(),Vector3.ZERO,m)

static func place(label: MeshInstance3D, at: Vector3, normal: Vector3, direction: int) -> void:
	label.global_position = at + normal*0.18
	label.look_at(label.global_position+normal,Vector3.UP,true)
	if direction<0:
		label.rotate_object_local(Vector3.BACK,PI)
func command(event: InputEvent) -> void:
	if hp==0:
		return
	if event is InputEventMouseMotion:
		rotate_y(-event.screen_relative.x*sensitivity)
		pitch = clampf(pitch-event.screen_relative.y*sensitivity,-1.44,1.44)
		camera.rotation.x = pitch
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		trigger = true
	elif event is InputEventKey and not event.echo:
		if event.physical_keycode in [KEY_Q,KEY_E]:
			var side := 1 if event.physical_keycode==KEY_E else -1
			if event.pressed:
				preview = side
			elif preview==side:
				release = true
		elif event.pressed:
			match event.physical_keycode:
				KEY_F:
					beam.visible = not beam.visible
					sounds.play("dry",self)
				KEY_R:
					reload_weapon()

func reload_weapon() -> void:
	if hp and reload_left<=0 and ammo<R.MAG:
		reload_left = R.RELOAD
		sounds.play("metal",self)

func aim(distance: float, mask: int) -> Dictionary:
	var a := camera.global_position
	return S.ray(self,a,a-camera.global_basis.z*distance,mask,[get_rid()])

func shoot() -> bool:
	if not hp or reload_left>0 or delay>0:
		return false
	if ammo==0:
		sounds.play("dry",self)
		return false
	ammo -= 1
	delay = R.FIRE_DELAY
	hands.kick = 1
	sounds.play("shot",self)
	noise.emit(global_position,R.NOISE_SHOT)
	fired.emit(aim(R.RANGE,7))
	return true

func physics_weapon(dt: float) -> void:
	delay = maxf(0,delay-dt)
	confirm = maxf(0,confirm-dt)
	if reload_left>0:
		reload_left = maxf(0,reload_left-dt)
		if reload_left==0:
			ammo = R.MAG
			sounds.play("metal",self)
	var fraction := reload_left/R.RELOAD
	beam.rotation.x = -sin(PI*fraction)*0.24
	if trigger:
		shoot()
		trigger = false
	hands.animate(dt,velocity.length(),fraction)
	paint.visible = false
	status = ""
	if preview:
		target = aim(R.SPRAY,1)
		if target and target.collider.is_in_group("plant") and absf(target.normal.y)<0.1:
			place(paint,target.position,target.normal,preview)
			paint.visible = true
			status = "Lepas untuk menyemprot"
			if release:
				sprayed.emit(target.position,target.normal,preview)
				noise.emit(global_position,R.NOISE_SPRAY)
				sounds.play("spray",self)
		else:
			status = "Bidik pagar dalam 2 m"
		if release:
			release = false
			preview = 0
			paint.visible = false

func _physics_process(dt: float) -> void:
	if not hp:
		return
	var input := Input.get_vector("left","right","forward","back")
	var delta_move := Vector3(input.x,0,input.y)
	var crouch := Input.is_action_pressed("crouch")
	var running := Input.is_action_pressed("sprint") and not crouch
	var speed := R.SNEAK if crouch else (R.RUN if running else R.WALK)
	velocity = basis*delta_move.normalized()*speed
	move_and_slide()
	stride += get_position_delta().length()
	if stride>1.55:
		stride = 0
		sounds.play("shoe",self)
		if not crouch:
			noise.emit(global_position,R.NOISE_RUN if running else R.NOISE_WALK)
	camera.position.y = move_toward(camera.position.y,1.08 if crouch else 1.64,dt*3)
	physics_weapon(dt)

func damage() -> void:
	if hp:
		hp -= 1
		sounds.play("hurt",self)
		wounded.emit()
		if hp==0:
			camera.position.y = 0.44
			camera.rotation.z = 0.36
			hands.hide()
			paint.hide()

