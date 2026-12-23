extends SceneTree
const Match = preload("res://match.gd")
const R = preload("res://rules.gd")
const State = preload("res://actors/root.gd").State
var game: Match
var failures := 0
var checks := 0
var deaths := 0
var shots := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS  " if ok else "FAIL  ",label)
	if not ok:
		failures += 1

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func test() -> void:
	seed(42)
	game = Match.new()
	root.add_child(game)
	var p := game.player
	var m := game.monster
	m.set_physics_process(false)
	await ticks(3)
	check(p.camera.current and p.hp==3 and p.ammo==5,"FPS starts ready")
	check(R.START.distance_to(m.position)<R.AUDIBLE and R.START.distance_to(m.position)>p.beam.spot_range,"audible before light range")
	for dest in [Vector3(4,0,-5),Vector3(-4,0,-16),Vector3(12,0,-31)]:
		check(not game.forest.route(R.START,dest).is_empty(),"reachable "+str(dest))
	p.fired.connect(func(_hit): shots += 1)
	p.rotation.y = -PI/2
	p.position = Vector3(0.8,0,2)
	await ticks(2)
	p.preview = 1
	await ticks(2)
	check(p.paint.visible,"spray preview")
	var count := game.forest.get_child_count()
	p.release = true
	await ticks(2)
	check(game.forest.get_child_count()==count+1 and not p.paint.visible,"commit spray")
	for mag in 3:
		for i in 5:
			p.shoot()
			await ticks(13)
		check(not p.shoot() and p.ammo==0 and shots==(mag+1)*5,"sixth click rejected")
		p.reload_weapon()
		await ticks(145)
		check(not p.shoot() and p.ammo==0,"reload still locked before 2.5s")
		await ticks(8)
		check(p.ammo==5,"reload fills 5")
	p.beam.visible = false
	p.position = Vector3(2.6,0,-3)
	m.position = Vector3(1.1,0,-3)
	await ticks(2)
	m.sense(m.position.distance_to(p.position),m.clear(m.position,p.position))
	check(m.state==State.CHASE,"visible body at recess entrance detected without light")
	m.saw = false
	p.position = Vector3(4,0,-4.85)
	p.rotation.y = PI/2
	p.beam.visible = false
	m.position = Vector3(0,0,-4.85)
	await ticks(2)
	check(not m.clear(p.position,m.position) and p.aim(20,7).collider.is_in_group("plant"),"lip blocks eyes and shots")
	p.shoot()
	check(m.hp==3 and m.state==State.CHECK,"gunshot heard behind hedge without damage")
	m.position = Vector3(0,0,-10)
	m.state = State.PATROL
	m.set_physics_process(true)
	await ticks(485)
	check(m.position.z>1.4 and p.hp==3 and m.state in [State.PATROL,State.LISTEN],"quiet dark hiding place bypassed")
	p.look_at(Vector3(0,0,-0.6))
	p.beam.visible = true
	await ticks(5)
	check(m.state in [State.CHECK,State.CHASE],"outward beam alerts patrol")
	p.beam.visible = false
	var remembered := m.memory
	await ticks(15)
	check(m.memory==remembered and m.state==State.CHECK,"retains last known position")
	await ticks(270)
	check(m.position.x>3.0,"search enters pocket around lip")
	await ticks(360)
	check(p.hp==0 and game.ended and not p.shoot(),"three warned strikes down player")
	game.queue_free()
	await ticks(12)
	game = Match.new()
	root.add_child.call_deferred(game)
	await ticks(2)
	p = game.player
	m = game.monster
	m.feign_chance = 0
	m.died.connect(func(): deaths += 1)
	m.position = Vector3(0,0,-2)
	await ticks(2)
	for i in 2:
		var start := m.position
		p.look_at(Vector3(start.x,0,start.z))
		p.shoot()
		await ticks(24)
		check(m.hp==2-i and m.position.distance_to(start)>0.6 and not game.forest.blocked(m.position),"hit %d relocates safely"%(i+1))
		check(m.state==State.CHASE and m.cooldown>0 and p.hp==3,"landing grace")
		var expected := R.HUNT if i==0 else R.HUNT*1.25
		check(is_equal_approx(m.velocity.length(),expected),"chases immediately at %.3f m/s"%expected)
	p.look_at(Vector3(m.position.x,0,m.position.z))
	p.shoot()
	m.take_hit()
	await ticks(2)
	check(deaths==1 and m.hp==0 and game.ended and m.collision_layer==0,"third hit kills once")
	game.queue_free()
	await ticks(30)
	OS.delay_msec(250)
	await ticks(6)
	print(checks-failures,"/",checks," checks passed")
	quit(1 if failures else 0)
