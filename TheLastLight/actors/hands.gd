extends Node3D
const S = preload("res://world/shapes.gd")
var gun := Node3D.new()
var torch := Node3D.new()
var flash := OmniLight3D.new()
var kick := 0.0
var sway := 0.0

func _ready() -> void:
	var cloth := S.mat(Color("495747"))
	var glove := S.mat(Color("593c2b"))
	var steel := S.mat(Color("353f48"),0.31,0.61)
	var black := S.mat(Color("171d21"),0.58)
	var brass := S.mat(Color("ba843c"),0.38,0.4)
	for hand in [gun,torch]:
		add_child(hand)
		var side := 1 if hand==gun else -1
		S.limb(hand,Vector3(side*0.09,-0.22,0.33),Vector3(0,-0.074,0.045),0.09,cloth,0.054)
		S.limb(hand,Vector3(0,-0.085,0.075),Vector3(0,-0.068,0.028),0.061,black)
		S.blob(hand,Vector3(0,-0.045,0),Vector3(0.055,0.066,0.065),glove)
		for i in 4:
			S.blob(hand,Vector3(-side*0.016,-0.021-i*0.017,-0.04),Vector3(0.038,0.012,0.024),glove)
		S.blob(hand,Vector3(-side*0.041,-0.013,0.005),Vector3(0.021,0.024,0.043),glove)
	S.box(gun,Vector3(0,-0.023,0),Vector3(0.047,0.16,0.064),black).rotation.x = -0.19
	S.box(gun,Vector3(0,0.036,-0.07),Vector3(0.049,0.052,0.228),steel)
	S.box(gun,Vector3(0,0.009,-0.088),Vector3(0.043,0.025,0.184),black)
	for i in 6:
		S.box(gun,Vector3(0,0.039,0.03-i*0.007),Vector3(0.051,0.036,0.003),black)
	for side in [-1,1]:
		S.box(gun,Vector3(side*0.014,0.068,0.023),Vector3(0.012,0.014,0.014),black)
	S.box(gun,Vector3(0,0.068,-0.165),Vector3(0.007,0.014,0.012),brass)
	S.limb(torch,Vector3(0,0,0.096),Vector3(0,0,-0.17),0.039,black)
	S.limb(torch,Vector3(0,0,-0.085),Vector3(0,0,-0.155),0.04,steel,0.061)
	for i in 3:
		S.limb(torch,Vector3(0,0,-0.15-i*0.011),Vector3(0,0,-0.159-i*0.011),0.062,brass if i==1 else black)
	gun.add_child(flash)
	flash.position = Vector3(0,0.046,-0.205)
	flash.light_color = Color("ffad50")
	flash.omni_range = 4
	flash.light_energy = 0
	for child in find_children("*","MeshInstance3D",true,false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func animate(dt: float, moving: float, reload_fraction: float) -> void:
	kick = maxf(0,kick-dt*6)
	sway += dt*moving*3
	var bob := sin(sway)*moving*0.002
	var drop := sin(PI*reload_fraction)
	gun.position = Vector3(0.167,-0.179+bob-drop*0.079,-0.374+kick*0.04)
	gun.rotation = Vector3(kick*0.32+drop*0.55,0.115+drop*0.36,drop*0.85)
	torch.position = Vector3(-0.19,-0.166-bob-drop*0.03,-0.37)
	torch.rotation = Vector3(-drop*0.24,-0.12,0.1)
	flash.light_energy = 4.5 if kick>0.73 else 0.0
