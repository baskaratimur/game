extends SceneTree
const Match = preload("res://match.gd")
const R = preload("res://rules.gd")
const State = preload("res://actors/root.gd").State
var errors := 0

func _initialize() -> void:
	change_scene_to_file("res://arena.tscn")
	call_deferred("run")

func key(code: Key, pressed := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code)
	key(code,false)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
	print("PASS " if ok else "FAIL ",what)

func run() -> void:
	await ticks(5)
	var arena := current_scene as Match
	var p := arena.player
	var m := arena.monster
	check(arena.hud.controls.opened,"controls start open")
	tap(KEY_F)
	key(KEY_W)
	await ticks(158)
	key(KEY_W,false)
	check(absf(p.position.z+3)<0.15 and not p.beam.visible,"F and W to first entrance")
	tap(KEY_H)
	key(KEY_D)
	await ticks(70)
	key(KEY_D,false)
	var ui := arena.hud.controls
	check(not ui.opened and ui.panel.modulate.a==0 and ui.prompt.modulate.a==1 and not paused,"H hides panel without stopping gameplay")
	tap(KEY_H)
	key(KEY_W)
	key(KEY_CTRL)
	await ticks(69)
	key(KEY_CTRL,false)
	check(ui.opened and ui.panel.modulate.a==1 and ui.prompt.modulate.a==0,"H restores panel")
	key(KEY_W,false)
	print("pocket ",p.position," monster ",m.position," state ",m.state)
	check(p.position.x>3.7 and p.position.z< -4.6 and p.camera.position.y<1.2,"walk into recess and crouch")
	await ticks(310)
	check(p.hp==3 and m.position.z>1 and m.state in [State.PATROL,State.LISTEN],"stealth from spawn")
	tap(KEY_ESCAPE)
	var pos := m.position
	await ticks(10)
	check(paused and m.position==pos,"pause")
	tap(KEY_F5)
	await ticks(10)
	arena = current_scene as Match
	p = arena.player
	check(not paused and p.position==R.START and p.beam.visible and p.ammo==5,"F5 reloads scene")
	key(KEY_SHIFT)
	key(KEY_S)
	await ticks(19)
	check(p.position.z>7.65 and p.position.z<7.7,"sprint stops at wall")
	key(KEY_S,false)
	key(KEY_SHIFT,false)
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(120,-15)
	move.screen_relative = move.relative
	Input.parse_input_event(move)
	Input.flush_buffered_events()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	await ticks(4)
	check(p.rotation.y< -0.2 and p.camera.rotation.x>0 and p.ammo==4,"mouse look and fire")
	tap(KEY_R)
	await ticks(160)
	check(p.ammo==5,"keyboard reload")
	current_scene.queue_free()
	await ticks(15)
	OS.delay_msec(250)
	await ticks(4)
	print("Input test errors: ",errors)
	quit(1 if errors else 0)
