extends Node
const R = preload("res://rules.gd")
const S = preload("res://world/shapes.gd")
const RATE := 22050
var bank := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 235
	var lengths := {"wind":8.0,"root":0.66,"shoe":0.24,"snap":0.34,"shot":0.77,"dry":0.1,"metal":0.28,"spray":0.42,"howl":0.83,"hurt":0.52,"fall":1.6}
	for id in lengths:
		var seconds: float = lengths[id]
		bank[id] = synth(id,seconds)
	var wind := AudioStreamPlayer.new()
	add_child(wind)
	wind.stream = bank.wind
	wind.volume_db = -15
	wind.play()

func synth(id: String, seconds: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	var samples := int(seconds*RATE)
	var data := PackedByteArray()
	data.resize(samples*2)
	var low := 0.0
	var mid := 0.0
	for i in samples:
		var t := float(i)/RATE
		var n := rng.randf_range(-1,1)
		low = lerpf(low,n,0.025)
		mid = lerpf(mid,n,0.23)
		var a := 0.0
		match id:
			"wind":
				a = low*(0.58+0.29*sin(TAU*t/4))+0.05*sin(TAU*49*t)+0.017*sin(6100*t)*pow(maxf(0,sin(3.14*t)),12)
			"shoe":
				a = (low*3+0.36*sin(t*470))*exp(-24*t)+mid*0.44*exp(-18*t)
			"root","fall":
				a = (low*2.4+mid*0.7+0.22*sin(227*t))*exp(-4*t/seconds)
				a += mid*0.53*abs(sin(t*24))*abs(sin(13*t))*sin(PI*t/seconds)
				for delay in [0.06,0.23,0.258,0.44]:
					if t > delay:
						a += n*0.86*exp(-110*(t-delay))
			"snap","metal","dry":
				a = (n+sin(6100*t)*0.4)*exp(-85*t)
				if t>0.063 and id!="dry":
					a += (mid+0.3*sin(9100*t))*exp(-32*(t-0.063))
			"shot":
				a = n*exp(-32*t)+mid*1.8*exp(-10*t)+(low*2+sin(t*480-450*t*t))*exp(-9*t)
			"spray":
				a = (n-mid)*0.35*sin(PI*t/seconds)
			"howl","hurt":
				var f := 376*t+5*sin(23*t)
				a = (low*2+sin(f)*0.38+sin(2.04*f)*0.3+mid*0.5)*sin(PI*t/seconds)
		data.encode_s16(2*i,int(clampf(a,-1,1)*32000*minf(1,(seconds-t)*50)))
	wav.data = data
	if id=="wind":
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples
	return wav

func play(id: String, source: Node3D, spatial := false) -> void:
	var sound
	if spatial:
		sound = AudioStreamPlayer3D.new()
		sound.max_distance = R.AUDIBLE
		sound.unit_size = 6.0
		sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		sound.max_db = 2.0
		source.add_child(sound)
		sound.position.y = 1.0
		var cam := source.get_viewport().get_camera_3d()
		if cam and S.ray(source,cam.global_position,sound.global_position):
			sound.volume_db = -7
			sound.attenuation_filter_cutoff_hz = 1000
	else:
		sound = AudioStreamPlayer.new()
		add_child(sound)
		sound.volume_db = -8 if id!="shot" else -3
	sound.stream = bank[id]
	sound.pitch_scale = rng.randf_range(0.88,1.1)
	sound.finished.connect(sound.queue_free)
	sound.play()

