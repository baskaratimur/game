extends SceneTree
const Main = preload("res://online/main.gd")

func _initialize() -> void:
	call_deferred("run")

func screenshot(name: String) -> void:
	for i in 12:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../"+name+".png")

func run() -> void:
	var packets: Array = JSON.parse_string(FileAccess.get_file_as_string("res://../.local/packets.json"))
	var m := Main.new()
	root.add_child(m)
	for i in 5:
		await process_frame
	m.peer.set_process(false)
	m.peer.id = "a"
	m.connection.text = "Replay   •   Paket server lokal"
	await screenshot("menu")
	m.on_packet(packets[0])
	await screenshot("lobby")
	m.on_packet(packets[1])
	m.on_packet(packets[2])
	m.game.screen.hide()
	m.game.hud.message("")
	await screenshot("online")
	if m.game.actors.size()!=5 or m.game.me.hp!=3:
		quit(1)
		return
	m.on_packet(packets[3])
	await process_frame
	m.on_packet(packets[4])
	await screenshot("summary")
	m.queue_free()
	await create_timer(.3).timeout
	print("Godot replay complete")
	quit()
