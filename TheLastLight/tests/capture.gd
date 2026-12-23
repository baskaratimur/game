extends SceneTree
const Match = preload("res://match.gd")

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game := Match.new()
	root.add_child(game)
	game.monster.set_physics_process(false)
	game.monster.position = Vector3(0.82,0,-11.6)
	game.player.set_physics_process(false)
	game.player.hands.animate(0,0,0)
	for i in 18:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../spawn.png")
	game.player.position.z = -5.4
	game.hud.controls.toggle()
	await create_timer(0.3).timeout
	game.monster.model.rotation.y = PI
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../root.png")
	game.player.position = Vector3(0.7,0,-1)
	game.player.rotation.y = -PI/2
	game.player.preview = 1
	game.player.physics_weapon(0)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../spray.png")
	game.player.preview = 0
	game.player.physics_weapon(0)
	game.player.position = Vector3(0,0,-1)
	game.player.rotation.y = -0.86
	game.player.beam.visible = false
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../dark.png")
	game.player.beam.visible = true
	game.player.position = Vector3(0,0,-5.7)
	game.player.rotation.y = 0
	game.player.camera.rotation.x = -0.2
	game.monster.hp = 1
	game.monster.feign_chance = 1
	game.monster.land()
	game.monster.set_pose(1)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../prone.png")
	game.queue_free()
	await create_timer(0.2).timeout
	quit()
