extends Node3D
const Forest = preload("res://world/forest.gd")
const Sounds = preload("res://audio/sounds.gd")
const Peer = preload("res://online/peer.gd")
const Round = preload("res://online/round.gd")
const GREEN := Color("a6c197")
const WHITE := Color("ebece1")
const INK := Color("101c1a")
var peer := Peer.new()
var forest := Forest.new()
var sounds := Sounds.new()
var camera := Camera3D.new()
var menu := CanvasLayer.new()
var column := VBoxContainer.new()
var connection := Label.new()
var status := Label.new()
var nickname := ""
var code := ""
var room := {}
var result := {}
var game: Round
var leaving: Button
var page := "loading"
var volume := .85
var sensitivity := .0023
var unlocked := false
var clock := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.layer = 4
	add_child(menu)
	var shade := ColorRect.new()
	shade.size = Vector2(520,720)
	shade.color = Color(.011,.025,.024,.82)
	menu.add_child(shade)
	var line := ColorRect.new()
	line.position = Vector2(54,54)
	line.size = Vector2(40,3)
	line.color = GREEN
	menu.add_child(line)
	column.position = Vector2(54,76)
	column.custom_minimum_size.x = 408
	column.add_theme_constant_override("separation",10)
	menu.add_child(column)
	for l in [connection,status]:
		menu.add_child(l)
		l.add_theme_font_size_override("font_size",15)
		l.modulate = GREEN if l==connection else Color("f2cc8f")
	connection.position = Vector2(54,666)
	status.position = Vector2(54,635)
	text_line("THE LAST LIGHT",47)
	text_line("Memuat hutan…",19,GREEN)
	await get_tree().process_frame
	await get_tree().process_frame
	forest.online = true
	add_child(forest)
	add_child(camera)
	camera.position = Vector3(-.58,1.55,5)
	var light := SpotLight3D.new()
	camera.add_child(light)
	light.light_color = Color("c8dece")
	light.spot_angle = 32
	light.spot_range = 12
	light.light_energy = 3.2
	light.rotation.y = -.24
	AudioServer.set_bus_mute(0,true)
	add_child(sounds)
	peer.packet.connect(on_packet)
	peer.status.connect(func(t): connection.text = t)
	peer.lost.connect(func(): reset_room())
	add_child(peer)
	code = peer.invite.to_upper().left(6)
	home()

func _process(dt: float) -> void:
	if game:
		leaving.visible = not game.focus and game.screen.visible
	else:
		clock += dt
		camera.rotation.y = .15+.075*sin(clock*.23)
		camera.rotation.x = -.045+.012*cos(clock*.41)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and game and game.focus:
		game.release_mouse()

func _input(e: InputEvent) -> void:
	if not unlocked and ((e is InputEventMouseButton or e is InputEventKey) and e.pressed):
		unlocked = true
		AudioServer.set_bus_mute(0,false)
		AudioServer.set_bus_volume_db(0,linear_to_db(volume))
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_F11:
		fullscreen()
		get_viewport().set_input_as_handled()

func _unhandled_input(e: InputEvent) -> void:
	if game:
		game.handle(e)

func fullscreen() -> void:
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func clear_page(value: String) -> void:
	page = value
	status.text = ""
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	text_line("N I G H T   P A T R O L     /     0 1",13,GREEN)

func text_line(value: String, size := 17, color := WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",size)
	label.modulate = color
	column.add_child(label)
	return label

func style(bg: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(4)
	box.content_margin_left = 15
	box.content_margin_right = 15
	return box

func button(title: String, action: Callable, primary := false, parent: Node = null) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = title
	b.custom_minimum_size.y = 41
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",style(GREEN if primary else Color("21322e")))
	b.add_theme_stylebox_override("hover",style(Color("ccdfb6") if primary else Color("39554a")))
	for k in ["font_color","font_hover_color"]:
		b.add_theme_color_override(k,INK if primary else WHITE)
	b.pressed.connect(action)
	(parent if parent else column).add_child(b)
	return b

func field(placeholder: String, content: String, length: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.text = content
	e.max_length = length
	e.custom_minimum_size.y = 43
	e.add_theme_stylebox_override("normal",style(Color("132321")))
	column.add_child(e)
	return e

func home() -> void:
	clear_page("home")
	text_line("THE LAST LIGHT",46)
	text_line("LABIRIN HUTAN     •     CO-OP   1–4",14,GREEN)
	field("Enter Nickname",nickname,18).text_changed.connect(func(v): nickname=v)
	button("Create Room    →",enter.bind(true),true)
	field("Room Code",code,6).text_changed.connect(func(v): code=v.to_upper())
	button("Join Room",enter.bind(false))
	button("Settings",settings)
	button("How To Play",guide)
	button("Reconnect",func():
		if not peer.active:
			peer.open()
		else:
			status.text = "Sudah terhubung."
	)
	if not OS.has_feature("web"):
		button("Arena lokal   /   Tahap 1",func():
			AudioServer.set_bus_mute(0,false)
			get_tree().change_scene_to_file("res://arena.tscn")
		)

func enter(create: bool) -> void:
	if not peer.active:
		status.text = "Tunggu koneksi atau pilih Reconnect."
		return
	if nickname.strip_edges().is_empty():
		status.text = "Isi nickname terlebih dahulu."
		return
	status.text = "Memasuki room…"
	peer.send({"type":"create" if create else "join","code":code,"name":nickname.strip_edges()})

func settings() -> void:
	clear_page("settings")
	text_line("Settings",35)
	text_line("Volume")
	slider(0,1,.01,volume,func(v):
		volume=v
		AudioServer.set_bus_volume_db(0,linear_to_db(v))
	)
	text_line("Mouse sensitivity")
	slider(.0005,.006,.0001,sensitivity,func(v): sensitivity=v)
	button("Toggle Fullscreen",fullscreen)
	button("Back",home)

func slider(low: float,high: float,step: float,value: float,change: Callable) -> void:
	var s := HSlider.new()
	s.min_value=low
	s.max_value=high
	s.step=step
	s.value=value
	s.value_changed.connect(change)
	column.add_child(s)

func guide() -> void:
	clear_page("guide")
	text_line("How To Play",35)
	text_line("Habisi Si Akar, lalu berkumpul dalam 5 m.\nSemua harus berdiri dan saling terlihat.\nHati-hati, tembakan bisa melukai teman.\n\nWASD   Jalan     Shift   Lari     Ctrl   Merunduk\nMouse   Bidik     Klik kiri   Tembak\nF   Senter     R   Isi ulang     Q / E   Pilok\nX   Tahan 5 detik untuk membantu\nH   Panel kontrol     Esc   Lepas mouse\n\nMatikan senter dan diam di balik pagar.\nDengarkan ranting sebelum melangkah.")
	button("Back",home)

func lobby() -> void:
	clear_page("lobby")
	var host: bool = room.host==peer.id
	text_line("ROOM   "+room.code,34)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	button("Copy Room Code",copy.bind(room.code),false,bar)
	button("Copy Invite Link",copy.bind(peer.origin+"/?room="+room.code),false,bar)
	text_line("SURVIVORS     %d / 4"%room.members.size(),14,GREEN)
	var ready := true
	for m in room.members:
		text_line(m.name+("   HOST" if m.id==room.host else "")+("    •    Ready" if m.ready else "    •    Not Ready"),17,GREEN if m.ready else WHITE)
		ready = ready and m.ready
	if room.phase=="countdown":
		text_line("Mulai dalam %d…"%room.countdown,26)
	elif host:
		button("Start Game",send.bind("start"),true).disabled = not ready
	else:
		for m in room.members:
			if m.id==peer.id:
				button("Not Ready" if m.ready else "Ready",send.bind("ready"),true)
	button("Leave Room",send.bind("leave"))

func copy(value: String) -> void:
	DisplayServer.clipboard_set(value)
	status.text = "Disalin   •   "+room.code

func send(type: String) -> void:
	peer.send({"type":type})

func on_packet(d: Dictionary) -> void:
	match d.type:
		"error":
			status.text = d.message
		"left":
			reset_room()
		"room":
			room = d
			if d.phase=="playing":
				if not game:
					start_round()
			elif d.phase=="lobby" or d.phase=="countdown":
				close_round()
				lobby()
		"frame":
			if game:
				game.frame(d)
		"result":
			close_round()
			result=d
			summary()

func start_round() -> void:
	menu.hide()
	camera.get_child(0).hide()
	game = Round.new()
	game.peer=peer
	game.sounds=sounds
	game.me.sensitivity=sensitivity
	add_child(game)
	leaving=button("Leave Room",send.bind("leave"),false,game.hud)
	leaving.position=Vector2(561,435)

func close_round() -> void:
	if game:
		game.queue_free()
		game=null
		camera.current=true
		camera.get_child(0).show()
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	menu.show()

func reset_room() -> void:
	close_round()
	room={}
	home()

func summary() -> void:
	clear_page("result")
	text_line("VICTORY" if result.victory else "DEFEAT",46)
	text_line("Waktu   %02d:%02d      •      Monster   %d"%[int(result.seconds)/60,int(result.seconds)%60,result.killed],20,GREEN)
	text_line("Tembakan   %d     Akurasi   %d%%     Revive   %d"%[result.shots,result.accuracy,result.revives])
	for p in result.players:
		text_line("%s    /    %d kill"%[p.name,p.kills])
	button("Play Again",send.bind("again"),true)
	button("Back to Lobby",send.bind("lobby"))
	button("Leave Room",send.bind("leave"))
