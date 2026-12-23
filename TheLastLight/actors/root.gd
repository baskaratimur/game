extends CharacterBody3D
const R = preload("res://rules.gd")
const S = preload("res://world/shapes.gd")
const Model = preload("res://actors/root_model.gd")
const Forest = preload("res://world/forest.gd")
const Player = preload("res://actors/player.gd")
enum State { PATROL, LISTEN, CHECK, CHASE, WINDUP, DODGE, FALLING, PRONE, RISING, DEAD }
signal died
var state := State.PATROL
var hp := R.HEALTH
var model := Model.new()
var forest: Forest
var player: Player
var sounds
var end := 0
var memory := Vector3.ZERO
var wait := 0.0
var cooldown := 0.0
var step := 0.0
var path := PackedVector2Array()
var repath := 0.0
var landing := Vector3.ZERO
var previous := Vector3.INF
var saw := false
var hitbox: CollisionShape3D
var feign_chance := R.FEIGN_CHANCE
var feign_used := false
var pose := 0.0
var turn := 1.0
var fall_yaw := 0.0
var start_yaw := 0.0

func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 2.17
	hitbox = S.collider(self,shape,Vector3.UP*1.085)
	add_child(model)

func clear(a: Vector3, b: Vector3) -> bool:
	return S.ray(self,a+Vector3.UP,b+Vector3.UP).is_empty()

func hear(at: Vector3, radius: float) -> void:
	if state not in [State.PATROL,State.LISTEN,State.CHECK,State.CHASE]:
		return
	if not clear(global_position,at):
		radius *= R.MUFFLE
	if global_position.distance_to(at)<=radius:
		memory = at
		state = State.CHECK
		repath = 0

func sees_beam() -> bool:
	if not player.beam.visible or global_position.distance_to(player.global_position)>R.LIGHT+R.BEAM_NOTICE:
		return false
	var a := player.beam.global_position
	var dir := -player.beam.global_basis.z
	var eye := global_position+Vector3.UP*1.55
	for i in range(2,int(R.LIGHT)+1,2):
		var spot := a+dir*i
		if S.ray(self,a,spot):
			break
		if eye.distance_to(spot)<R.BEAM_NOTICE and not S.ray(self,eye,spot):
			return true
	return false

func sense(dist: float, los: bool) -> void:
	var limit := R.SIGHT if player.beam.visible else (R.TRACK if saw else R.DARK_SIGHT)
	saw = los and dist<=limit
	if saw:
		memory = player.global_position
		state = State.CHASE
	elif state==State.CHASE:
		state = State.CHECK
		repath = 0
	elif sees_beam():
		memory = player.global_position
		state = State.CHECK

func toward(dest: Vector3, speed: float, dt: float) -> void:
	speed *= speed_factor()
	repath -= dt
	if repath<=0 or path.is_empty():
		path = forest.route(global_position,dest)
		if path.size()>1:
			path.remove_at(0)
		repath = 0.24
	var here := Vector2(position.x,position.z)
	while path.size()>1 and here.distance_to(path[0])<0.14:
		path.remove_at(0)
	var next := dest
	if not path.is_empty() and here.distance_to(path[0])>0.1:
		next = Vector3(path[0].x,0,path[0].y)
	move_toward_point(next,speed,dt)

func speed_factor() -> float:
	return R.WOUNDED_SPEED if hp==1 else 1.0

func move_toward_point(next: Vector3, speed: float, dt: float) -> void:
	velocity = global_position.direction_to(next)*speed
	if velocity.length()>0.01:
		model.rotation.y = lerp_angle(model.rotation.y,atan2(-velocity.x,-velocity.z),dt*9)
	move_and_slide()
	step -= dt
	if step<=0:
		sounds.play("root",self,true)
		step = 1.22/speed

func _physics_process(dt: float) -> void:
	if not hp or not player.hp:
		return
	cooldown -= dt
	wait -= dt
	velocity = Vector3.ZERO
	var dist := global_position.distance_to(player.global_position)
	var los := clear(global_position,player.global_position)
	if state in [State.FALLING,State.PRONE,State.RISING]:
		update_feign(dt,dist,los)
		return
	if state not in [State.WINDUP,State.DODGE]:
		sense(dist,los)
	match state:
		State.PATROL:
			var goal: Vector3 = R.PATROL_ENDS[end]
			if global_position.distance_to(goal)<0.35:
				state = State.LISTEN
				wait = R.LISTEN
				end = 1-end
			else:
				toward(goal,R.PATROL,dt)
		State.LISTEN:
			if wait<=0:
				state = State.PATROL
				repath = 0
		State.CHECK,State.CHASE:
			if los and dist<=R.STRIKE and state==State.CHASE:
				if cooldown<=0:
					wait = R.WARNING
					state = State.WINDUP
					sounds.play("howl",self,true)
				else:
					# Circle during attack recovery, even when already in reach.
					var side := global_position.direction_to(memory).cross(Vector3.UP)*turn
					if test_move(global_transform,side*0.25):
						turn *= -1
						side = -side
					move_toward_point(position+side,R.SEARCH*speed_factor(),dt)
					model.rotation.y = atan2(position.x-memory.x,position.z-memory.z)
			elif global_position.distance_to(memory)<0.45:
				state = State.LISTEN
				wait = R.LISTEN
				repath = 0
				end = int(global_position.distance_to(R.PATROL_ENDS[1])<global_position.distance_to(R.PATROL_ENDS[0]))
			else:
				toward(memory,R.HUNT if state==State.CHASE else R.SEARCH,dt)
		State.WINDUP:
			if wait<=0:
				if los and dist<=R.STRIKE+0.23:
					player.damage()
				cooldown = R.RECOVER
				state = State.CHASE
		State.DODGE:
			var obstacle := move_and_collide(position.move_toward(landing,dt*R.DODGE_SPEED*speed_factor())-position)
			if obstacle or position.is_equal_approx(landing):
				land()
			elif hp==1:
				model.position.y = 0.22*sin(PI*minf(1,position.distance_to(landing)/1.6))

	if state!=State.FALLING:
		model.animate(dt,velocity.length(),state==State.WINDUP)

func take_hit() -> void:
	if not hp:
		return
	hp -= 1
	if pose==0:
		model.position.y = 0
	if not hp:
		state = State.DEAD
		velocity = Vector3.ZERO
		stop_steps()
		collision_layer = 0
		sounds.play("fall",self,true)
		model.collapse()
		died.emit()
		return
	model.flinch = R.FLINCH_TIME
	model.cracks[2-hp].show()
	memory = player.global_position
	sounds.play("snap",self,true)
	var forward := position.direction_to(memory)
	var side := forward.cross(Vector3.UP)
	if randf()<0.5:
		side = -side
	var offsets := [side*1.32,-side*1.32,-forward*1.4]
	if hp==1:
		offsets = [forward*1.5+side*0.6,forward*1.5-side*0.6,-side*1.6,side*1.6,-forward]
	for i in 12:
		offsets.append(Vector3.RIGHT.rotated(Vector3.UP,i*PI/6)*0.88)
	for offset: Vector3 in offsets:
		var p := position+offset
		if p.distance_to(memory)<0.88 or p.distance_to(previous)<0.43:
			continue
		if forest.blocked(p,0.42) or test_move(global_transform,offset):
			continue
		if forest.in_hideout(p) and not (forest.in_hideout(position) and absf(p.x)<absf(position.x)):
			continue
		if Geometry3D.get_closest_point_to_segment(memory,position,p).distance_to(memory)<0.61:
			continue
		previous = position
		landing = p
		state = State.DODGE
		return
	land()

func stop_steps() -> void:
	for node in get_children():
		if node is AudioStreamPlayer3D and node.stream==sounds.bank.root:
			node.stop()
			node.queue_free()

func land() -> void:
	model.position.y = 0
	cooldown = R.LAND_DELAY
	repath = 0
	state = State.CHECK
	if hp!=1 or feign_used or randf()>=feign_chance:
		return
	feign_used = true
	state = State.FALLING
	velocity = Vector3.ZERO
	saw = false
	stop_steps()
	sounds.play("fall",self,true)
	start_yaw = model.rotation.y
	fall_yaw = start_yaw
	# Fit the prone capsule along open ground, including near the bends.
	for i in 12:
		var angle := start_yaw + PI*i/12
		var axis := Vector3.BACK.rotated(Vector3.UP,angle)
		if not forest.blocked(position+axis*0.91) and not forest.blocked(position-axis*0.91):
			fall_yaw = angle
			break

func set_pose(amount: float) -> void:
	pose = clampf(amount,0,1)
	model.prone_pose(pose,state==State.RISING)
	hitbox.transform = model.transform*Transform3D(Basis.IDENTITY,Vector3.UP*1.085)

func update_feign(dt: float, distance: float, los: bool) -> void:
	match state:
		State.FALLING:
			var progress := minf(1,pose+dt/R.FALL_TIME)
			model.rotation.y = lerp_angle(start_yaw,fall_yaw,progress)
			set_pose(progress)
			if pose>=1:
				state = State.PRONE
				wait = randf_range(R.FEIGN_MIN,R.FEIGN_MAX)
		State.RISING:
			var t := clampf(1-wait/R.RISE_TIME,0,1)
			# A slow contortion followed by a fast snap upright.
			set_pose(1-t*t*t)
			if wait<=0:
				set_pose(0)
				state = State.CHECK
				repath = 0
				step = 0
				sense(distance,los)
			return
	if state==State.PRONE and (distance<=R.WAKE_RADIUS or wait<=0):
		state = State.RISING
		wait = R.RISE_TIME
		# Proximity wakes the body but never grants vision through a hedge.
		if distance<=R.WAKE_RADIUS and los:
			memory = player.global_position
			saw = true
		sounds.play("snap",self,true)
