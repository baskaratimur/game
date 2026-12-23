extends Node3D
const S = preload("res://world/shapes.gd")
var torso := Node3D.new()
var limbs := []
var cracks := []
var phase := 0.0
var flinch := 0.0
const R = preload("res://rules.gd")

func _ready() -> void:
	var wood := S.mat(Color("3d2b20"),0.61)
	var moss := S.mat(Color("384522"))
	var bone := S.mat(Color("988666"),0.62)
	var hole := S.mat(Color("100b0c"))
	var ember := S.mat(Color("ffa768"))
	ember.emission_enabled = true
	ember.emission = Color("f96b29")
	ember.emission_energy_multiplier = 1.7
	add_child(torso)
	torso.position.y = 1
	for i in 9:
		var t := i*TAU/9
		var hip := Vector3(sin(t)*0.15,-0.17,cos(t)*0.12)
		var rib := Vector3(sin(t+1)*0.29,0.54,cos(t+1)*0.2)
		S.limb(torso,hip,rib,0.065,wood,0.095)
		S.limb(torso,rib,Vector3(0,0.87,-0.14),0.08,wood,0.038)
	for k in [-1,1]:
		var arm := Node3D.new()
		torso.add_child(arm)
		arm.position = Vector3(k*0.32,0.55,0)
		for i in 8:
			var sprout := Vector3(k*0.11,0.06,0)
			var twig := sprout+Vector3(k*(0.1+0.04*i),0.15*sin(i*4.0),0.16*cos(i*4.0))
			S.limb(arm,sprout,twig,0.03,wood,0.003)
			S.limb(arm,twig,twig+Vector3(-0.03,-0.13-0.02*i,0),0.018,moss,0.001)
		var elbow := Vector3(k*0.21,-0.52,0.14)
		var palm := Vector3(k*0.17,-1.08,-0.24)
		S.limb(arm,Vector3.ZERO,elbow,0.12,wood,0.068)
		S.limb(arm,elbow,palm,0.085,wood,0.046)
		S.blob(arm,Vector3.ZERO,Vector3(0.21,0.14,0.16),moss)
		for i in 4:
			S.limb(arm,palm,palm+Vector3((i-1.5)*0.055,-0.18-i*0.025,-0.09),0.026,bone,0.002)
			S.limb(arm,elbow,elbow+Vector3(k*0.14,i*0.08,0.3),0.023,wood,0.003)
		var leg := Node3D.new()
		add_child(leg)
		leg.position = Vector3(k*0.13,0.97,0)
		var knee := Vector3(k*0.075,-0.46,-0.13)
		S.limb(leg,Vector3.ZERO,knee,0.112,wood,0.08)
		S.limb(leg,knee,Vector3(k*0.14,-0.97,0.05),0.091,wood,0.05)
		for i in 3:
			S.limb(leg,Vector3(k*0.14,-0.93,0.05),Vector3(k*0.14+(i-1)*0.1,-0.97,-0.26),0.049,wood,0.009)
		limbs.append([arm,leg,k])
		var horn := Vector3(k*0.12,0.98,-0.15)
		for i in 3:
			var b := horn+Vector3(k*(0.21-i*0.053),0.16,0.07)
			S.limb(torso,horn,b,0.066-i*0.018,wood,0.041-i*0.017)
			S.limb(torso,b,b+Vector3(k*0.04,0.24,-0.1),0.033,wood,0.001)
			horn = b
	S.blob(torso,Vector3(0,0.87,-0.21),Vector3(0.2,0.305,0.15),bone)
	for k in [-1,1]:
		var eye := Vector3(k*0.079,0.924,-0.345)
		S.blob(torso,eye,Vector3(0.071,0.039,0.029),hole).rotation.z = k*0.41
		S.blob(torso,eye+Vector3.FORWARD*0.028,Vector3(0.009,0.017,0.012),ember)
		var split := Node3D.new()
		torso.add_child(split)
		S.limb(split,eye,Vector3(k*0.13,0.82,-0.336),0.013,hole)
		S.limb(split,Vector3(k*0.13,0.82,-0.336),Vector3(k*0.04,0.71,-0.346),0.012,hole)
		split.hide()
		cracks.append(split)
	for i in 5:
		S.limb(torso,Vector3((i-2)*0.022,0.83,-0.36),Vector3((i-2)*0.015,0.69,-0.32),0.009,hole)

func animate(dt: float, speed: float, attacking: bool) -> void:
	flinch = maxf(0,flinch-dt)
	var jolt := sin(PI*flinch/R.FLINCH_TIME)
	torso.rotation.x = jolt*0.34
	torso.rotation.y = -jolt*0.22
	phase += dt*(1.5+speed*2.4)
	torso.position.y = 1+sin(phase*2)*0.027
	torso.rotation.z = sin(phase)*0.075
	for pair in limbs:
		var a: float = sin(phase)*pair[2]*minf(0.45,speed*0.16)
		pair[0].rotation.x = 1.32 if attacking else -a*0.68
		pair[1].rotation.x = a

# Rotate about the chest so both ends stay close to the landing point.
func prone_pose(amount: float, rising: bool) -> void:
	flinch = 0.0
	var spasm := sin(PI*amount) if rising else 0.0
	rotation.x = amount*PI*0.5
	position = Vector3.UP*lerpf(1.085,0.31,amount) - basis.y*1.085
	torso.position.y = 1.0
	torso.rotation = Vector3(-0.53*spasm,0.21*spasm*sin(amount*17),0.26*spasm)
	for pair in limbs:
		pair[0].rotation.x = spasm*(1.46+pair[2]*0.32)
		pair[0].rotation.z = pair[2]*amount*0.21
		pair[1].rotation.x = -spasm*0.32

func collapse() -> void:
	var tw := create_tween().set_parallel()
	if rotation.x>0:
		tw.tween_method(func(f: float): prone_pose(f,false),rotation.x/(PI*0.5),1.0,0.28)
	else:
		tw.tween_property(self,"rotation:x",-PI/2,0.55)
		tw.tween_property(self,"position:y",-0.19,0.6)
	for i in 30:
		var leaf := S.blob(get_parent(),Vector3(randf_range(-0.4,0.4),randf_range(0.5,2),0),Vector3(0.07,0.018,0.13),S.mat(Color("876435")))
		tw.tween_property(leaf,"position",Vector3(randf_range(-1,1),0.02,randf_range(-1,1)),randf_range(0.46,1.4))
		tw.tween_property(leaf,"rotation:y",randf_range(-5,5),1.0)
