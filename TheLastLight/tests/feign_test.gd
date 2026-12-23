extends SceneTree
const Match = preload("res://match.gd")
const Root = preload("res://actors/root.gd")
const State = Root.State
const R = preload("res://rules.gd")
var game: Match
var checks := 0
var errors := 0
var deaths := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		errors += 1
	print("PASS " if ok else "FAIL ",msg)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func setup() -> void:
	if game:
		game.queue_free()
		await ticks(3)
	game = Match.new()
	root.add_child.call_deferred(game)
	await ticks(3)
	var m := game.monster
	m.died.connect(func(): deaths += 1)
	m.feign_chance = 1.0
	m.position = Vector3(0,0,-3)
	m.model.rotation.y = PI
	m.repath = 0
	m.take_hit()
	await ticks(16)
	m.take_hit()
	await ticks(15)

func run() -> void:
	seed(19)
	await setup()
	var m := game.monster
	var p := game.player
	check(R.FEIGN_CHANCE==0.3 and m.state==State.FALLING and m.feign_used,"second hit rolls after reposition")
	await ticks(25)
	check(m.state==State.PRONE and m.wait>2.7 and m.wait<=7.0,"prone after fall")
	check(not game.ended and game.hud.banner.text.is_empty() and deaths==0,"no fake death message or match end")
	var start := m.position
	m.hear(p.position,R.NOISE_SHOT)
	await ticks(60)
	var silent := true
	for node in m.get_children():
		if node is AudioStreamPlayer3D and node.stream==game.sounds.bank.root and node.playing:
			silent = false
	check(silent and m.position==start and m.velocity.is_zero_approx() and m.state==State.PRONE,"immobile, footsteps silent, noise ignored")
	p.camera.look_at(m.global_position+Vector3.UP*1.55)
	check(p.aim(30,7).get("collider")!=m,"empty air above body misses")
	p.camera.look_at(m.hitbox.global_position)
	check(p.aim(30,7).get("collider")==m,"floor-level hitbox")
	p.shoot()
	await ticks(460)
	check(m.hp==0 and m.state==State.DEAD and deaths==1 and game.ended,"third bullet permanent while prone")
	await setup()
	m = game.monster
	p = game.player
	await ticks(30)
	p.beam.visible = false
	p.position = m.position+Vector3.BACK*3.1
	await ticks(4)
	check(m.state==State.PRONE,"outside trigger radius")
	p.position = m.position+Vector3.BACK*2.95
	await ticks(2)
	check(m.state==State.RISING,"immediate proximity wake in darkness")
	await ticks(35)
	check(m.state==State.CHASE and m.velocity.length()>4.9 and m.pose==0 and m.hitbox.position.y>1,"upright pursuit and hitbox restored")
	m.land()
	check(m.state!=State.FALLING and m.feign_used,"cannot feign twice")
	await setup()
	m = game.monster
	for i in 40:
		if m.state==State.PRONE:
			break
		await ticks(1)
	var duration := m.wait
	check(duration>=3 and duration<=7,"duration drawn within configured range")
	await ticks(floori(duration*60)-2)
	check(m.state==State.PRONE,"waits until timeout")
	await ticks(5)
	check(m.state==State.RISING,"wakes at timeout")
	m.take_hit()
	await ticks(55)
	check(m.state==State.DEAD and deaths==2,"lethal hit interrupts rise")
	await setup()
	m = game.monster
	m.take_hit()
	await ticks(55)
	check(m.state==State.DEAD and deaths==3 and m.collision_layer==0,"death overrides falling")
	await setup()
	m = game.monster
	game.player.position = m.position+Vector3.BACK*2.4
	await ticks(25)
	check(m.state==State.RISING and m.pose>0.9,"close landing completes fall then wakes without waiting")
	game.queue_free()
	OS.delay_msec(230)
	await ticks(20)
	OS.delay_msec(240)
	await ticks(3)
	print(checks-errors,"/",checks," checks passed")
	quit(1 if errors else 0)
