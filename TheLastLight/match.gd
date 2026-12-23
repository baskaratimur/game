extends Node3D
const Forest = preload("res://world/forest.gd")
const Sounds = preload("res://audio/sounds.gd")
const HUD = preload("res://ui/hud.gd")
const Player = preload("res://actors/player.gd")
const Root = preload("res://actors/root.gd")
const R = preload("res://rules.gd")

var forest := Forest.new()
var sounds := Sounds.new()
var hud := HUD.new()
var player := Player.new()
var monster := Root.new()
var ended := false
var paused := false

func _ready() -> void:
	var bindings := {"left":KEY_A,"right":KEY_D,"forward":KEY_W,"back":KEY_S,"sprint":KEY_SHIFT,"crouch":KEY_CTRL}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var key := InputEventKey.new()
			key.physical_keycode = bindings[action]
			InputMap.action_add_event(action,key)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for child in [forest,sounds,hud,player,monster]:
		child.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(forest)
	add_child(sounds)
	add_child(hud)
	player.sounds = sounds
	player.position = R.START
	add_child(player)
	monster.player = player
	monster.forest = forest
	monster.sounds = sounds
	monster.position = R.ROOT_SPAWNS.pick_random()
	add_child(monster)
	player.noise.connect(monster.hear)
	player.fired.connect(resolve_hit)
	player.sprayed.connect(add_arrow)
	player.wounded.connect(hud.hit)
	monster.died.connect(finish)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func resolve_hit(hit: Dictionary) -> void:
	if hit and hit.collider==monster:
		player.confirm = 0.16
		monster.take_hit()

func add_arrow(at: Vector3, normal: Vector3, direction: int) -> void:
	Player.place(Player.mark(forest),at,normal,direction)

func finish() -> void:
	ended = true
	hud.message("SI AKAR TUMBANG\nF5   /   Ulangi arena")
	player.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func pause_game(value: bool) -> void:
	paused = value
	get_tree().paused = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	hud.message("JEDA\nEsc   /   Lanjut      F5   /   Ulangi" if value else "")
	player.preview = 0
	player.release = false
	player.trigger = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_H and not paused and not ended:
			hud.controls.toggle()
			return
		if event.keycode==KEY_F5:
			get_tree().paused = false
			get_tree().reload_current_scene.call_deferred()
			return
		if event.keycode==KEY_ESCAPE and not ended:
			pause_game(not paused)
			return
	if not paused and not ended:
		player.command(event)

func _process(dt: float) -> void:
	if not paused:
		hud.update(player,monster,dt)
		if not ended and not player.hp:
			ended = true
			hud.message("KAMU TERGELETAK\nF5   /   Ulangi arena")
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
