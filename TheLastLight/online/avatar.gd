extends Node3D
const S = preload("res://world/shapes.gd")
const R = preload("res://rules.gd")
const Model = preload("res://actors/root_model.gd")
var monster := false
var sample := {}
var model: Model
var body := Node3D.new()
var pivot := Node3D.new()
var limbs := []
var beam := SpotLight3D.new()
var muzzle := OmniLight3D.new()
var phase := 0.0
var kick := 0.0

func _ready() -> void:
	if monster:
		model = Model.new()
		add_child(model)
		beam.free()
		muzzle.free()
		body.free()
		pivot.free()
		return
	add_child(body)
	body.add_child(pivot)
	pivot.position.y = 1.41
	var coat := S.mat(Color("435044"))
	var dark := S.mat(Color("212723"))
	var glove := S.mat(Color("704c32"))
	var steel := S.mat(Color("555c62"),0.4,0.32)
	S.blob(body,Vector3(0,1.16,0),Vector3(.28,.4,.18),coat)
	S.box(body,Vector3(0,1.19,.19),Vector3(.42,.48,.18),dark)
	S.blob(body,Vector3(0,1.63,0),Vector3(.165,.219,.18),glove)
	S.blob(body,Vector3(0,1.738,0),Vector3(.19,.142,.205),coat)
	S.box(body,Vector3(0,1.65,-.154),Vector3(.29,.088,.06),dark)
	for k in [-1,1]:
		var leg := Node3D.new()
		body.add_child(leg)
		leg.position = Vector3(k*.128,.87,0)
		limbs.append(leg)
		S.limb(leg,Vector3.ZERO,Vector3(0,-.79,0),.123,dark,.085)
		S.box(leg,Vector3(0,-.79,-.05),Vector3(.18,.16,.31),dark)
		var elbow := Vector3(k*.31,-.23,-.23)
		var hand := Vector3(k*.19,-.04,-.55)
		S.limb(pivot,Vector3(k*.21,0,0),elbow,.094,coat)
		S.limb(pivot,elbow,hand,.075,coat,.055)
		S.blob(pivot,hand,Vector3(.071,.081,.075),glove)
	S.box(pivot,Vector3(.19,.02,-.61),Vector3(.068,.081,.24),steel)
	S.box(pivot,Vector3(.19,-.06,-.55),Vector3(.061,.15,.065),dark)
	S.limb(pivot,Vector3(-.19,-.02,-.47),Vector3(-.19,-.02,-.72),.042,steel,.062)
	pivot.add_child(beam)
	beam.position = Vector3(-.19,-.02,-.74)
	beam.light_color = Color("fffaf0")
	beam.spot_range = R.LIGHT
	beam.spot_angle = 29
	beam.spot_attenuation = .82
	beam.spot_angle_attenuation = 1.8
	beam.shadow_enabled = true
	beam.light_energy = 4.2
	pivot.add_child(muzzle)
	muzzle.position = Vector3(.19,.02,-.77)
	muzzle.light_color = Color("ffad50")
	muzzle.light_energy = 0
	muzzle.omni_range = 4

func receive(data: Dictionary) -> void:
	if sample.is_empty():
		position = Vector3(data.x,0,data.z)
		rotation.y = data.yaw
	elif monster and data.hp<sample.hp:
		if data.hp==0:
			model.collapse()
		else:
			model.cracks[2-int(data.hp)].show()
			model.flinch = R.FLINCH_TIME
	sample = data

func _process(dt: float) -> void:
	if sample.is_empty():
		return
	var k := 1-exp(-dt*21)
	position = position.lerp(Vector3(sample.x,0,sample.z),k)
	rotation.y = lerp_angle(rotation.y,sample.yaw,k)
	if monster:
		if sample.hp==0:
			return
		if sample.state in ["fall","prone","rise"]:
			model.prone_pose(sample.pose,sample.state=="rise")
		else:
			if model.rotation.x!=0:
				model.prone_pose(0,false)
			model.position.y = .16 if sample.state=="dodge" and sample.hp==1 else 0.0
			model.animate(dt,sample.speed,sample.state=="windup")
		return
	kick = maxf(0,kick-dt*6)
	phase += dt*sample.speed*2.7
	body.rotation.x = lerpf(body.rotation.x,0 if sample.hp else -PI/2,k)
	body.position.y = 0 if sample.hp else .22
	body.scale.y = lerpf(body.scale.y,.69 if sample.crouch else 1.0,k)
	pivot.rotation.x = lerp_angle(pivot.rotation.x,sample.pitch-.52*sin(PI*sample.reload/R.RELOAD)+kick*.22,k)
	beam.visible = sample.light and sample.hp>0
	muzzle.light_energy = 4.0 if kick>.55 else 0.0
	limbs[0].rotation.x = sin(phase)*minf(.5,sample.speed*.12)
	limbs[1].rotation.x = -limbs[0].rotation.x
