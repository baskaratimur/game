extends Node3D
const Peer = preload("res://online/peer.gd")
const Player = preload("res://actors/player.gd")
const Avatar = preload("res://online/avatar.gd")
const Hud = preload("res://ui/hud.gd")
const R = preload("res://rules.gd")
var peer: Peer
var sounds
var me := Player.new()
var hud := Hud.new()
var actors := {}
var latest := {}
var remaining := 0
var timer := 0.0
var focus := false
var progress := ProgressBar.new()
var notice: Label
var flash := true
var needs_click := true
var screen := ColorRect.new()

func _ready() -> void:
	me.sounds = sounds
	add_child(me)
	me.set_physics_process(false)
	me.sprayed.connect(func(_a,_b,side): transmit("right" if side==1 else "left"))
	hud.controls.online = true
	add_child(hud)
	notice = hud.caption(Vector2(270,475),Vector2(740,58),"",18)
	hud.add_child(progress)
	progress.position = Vector2(502,536)
	progress.size = Vector2(276,14)
	progress.max_value = 5
	progress.show_percentage = false
	progress.hide()
	screen.color = Color(0,0,0,.56)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(screen)
	release_mouse()

func release_mouse() -> void:
	focus = false
	me.preview = 0
	me.release = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	screen.show()
	hud.message("Klik untuk mulai" if needs_click else "Klik untuk masuk kembali")
	if not latest.is_empty():
		transmit()

func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	needs_click = false
	focus = true
	screen.hide()
	hud.message("")

func handle(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		release_mouse()
		return
	if not focus:
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			capture_mouse()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_H:
				hud.controls.toggle()
			KEY_F:
				if me.hp:
					flash = not flash
					me.beam.visible = flash
					sounds.play("dry",me)
					transmit()
			KEY_R:
				transmit("reload")
			KEY_X:
				transmit()
	if event is InputEventMouseMotion or (event is InputEventKey and event.physical_keycode in [KEY_Q,KEY_E]):
		me.command(event)
	if event is InputEventKey and event.physical_keycode==KEY_X and not event.pressed:
		transmit()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and me.hp:
		if me.ammo<=0:
			sounds.play("dry",me)
		transmit("shoot")

func transmit(action := "") -> void:
	if latest.is_empty() or not me.hp:
		return
	var x := int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	var z := int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	peer.send({"type":"input","dx":x if focus else 0,"dz":z if focus else 0,
		"yaw":wrapf(me.rotation.y,-PI,PI),"pitch":me.pitch,"action":action,
		"run":focus and Input.is_physical_key_pressed(KEY_SHIFT),
		"crouch":focus and Input.is_physical_key_pressed(KEY_CTRL),
		"help":focus and Input.is_physical_key_pressed(KEY_X),"light":flash})

func replica(s: Dictionary, is_monster: bool) -> void:
	if not actors.has(s.id):
		var a := Avatar.new()
		a.monster = is_monster
		add_child(a)
		actors[s.id] = a
	actors[s.id].receive(s)

func local_state(s: Dictionary) -> void:
	if latest.is_empty():
		me.position = Vector3(s.x,0,s.z)
		me.rotation.y = s.yaw
	if s.hp<me.hp:
		hud.hit()
		sounds.play("hurt",me)
	if s.hp==0:
		flash = false
		me.preview = 0
		me.paint.hide()
	if me.reload_left>0 and s.reload==0 and s.ammo==5:
		sounds.play("metal",me)
	latest = s
	me.hp = s.hp
	me.beam.visible = flash and s.hp>0
	me.hands.visible = s.hp>0
	me.ammo = s.ammo
	me.reload_left = s.reload
	me.velocity = Vector3.FORWARD*s.speed

func frame(data: Dictionary) -> void:
	remaining = 0
	var seen := {}
	var held := 0.0
	var help_available := false
	for s in data.players:
		seen[s.id] = true
		if s.id==peer.id:
			local_state(s)
		else:
			replica(s,false)
			if s.hp<3 and me.position.distance_to(Vector3(s.x,0,s.z))<=2 and Player.S.ray(me,me.position+Vector3.UP,Vector3(s.x,1,s.z)).is_empty():
				help_available = true
		if s.id==peer.id or s.target==peer.id:
			held = maxf(held,s.help)
	for s in data.monsters:
		seen[s.id] = true
		replica(s,true)
		remaining += int(s.hp>0)
	for id in actors.keys():
		if not seen.has(id):
			actors[id].queue_free()
			actors.erase(id)
	progress.visible = held>0
	progress.value = held
	notice.text = ""
	if held>0:
		notice.text = "Memberi bantuan   %.1f / 5 dtk"%held if me.hp else "Sedang ditolong…"
	elif not me.hp:
		notice.text = "Kamu tergeletak   /   Tunggu pertolongan"
	elif help_available:
		notice.text = "Tahan X selama 5 detik untuk menolong"
	elif not remaining:
		notice.text = "Semua monster tumbang. Temukan temanmu."
	for event in data.events:
		var local: bool = event.id==peer.id
		if event.has("confirm") and local:
			me.confirm = .16
		if event.has("arrow"):
			var v: Array = event.arrow
			var arrow := Player.mark(self)
			Player.place(arrow,Vector3(v[0],v[1],v[2]),Vector3(v[3],0,v[4]),int(v[5]))

		if not event.has("sound"):
			continue
		if local:
			if event.sound=="shot":
				me.hands.kick = 1
			if event.sound!="spray":
				sounds.play(event.sound,me)
		elif actors.has(event.id):
			var a: Avatar = actors[event.id]
			if a.position.distance_to(me.position)>R.AUDIBLE:
				continue
			if event.sound=="shot":
				a.kick = 1
			if event.sound=="fall":
				for child in a.get_children():
					if child is AudioStreamPlayer3D and child.stream==sounds.bank.root:
						child.stop()
						child.queue_free()
			sounds.play(event.sound,a,true)

func _physics_process(dt: float) -> void:
	if latest.is_empty():
		return
	if focus and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		release_mouse()
	timer -= dt
	if timer<=0:
		timer += 1.0/peer.hz
		transmit()
	me.position = me.position.lerp(Vector3(latest.x,0,latest.z),1-exp(-dt*30))
	for a in actors.values():
		a.visible = a.position.distance_squared_to(me.position)<400.0
	me.camera.position.y = move_toward(me.camera.position.y,(1.08 if latest.crouch else 1.64) if me.hp else .44,dt*4)
	me.camera.rotation.z = lerpf(me.camera.rotation.z,0 if me.hp else .36,dt*8)
	if me.hp:
		me.physics_weapon(dt)
	hud.update(me,{"hp":remaining},dt)
	hud.count.text = "SI AKAR     /     %02d"%remaining
