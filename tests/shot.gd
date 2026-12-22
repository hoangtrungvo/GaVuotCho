extends SceneTree
# Chụp vài cảnh: godot --path . -s tests/shot.gd -- <thư mục>

func _init() -> void:
	_run()

func _run() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	for shot in ["chay", "chot", "cho", "thung", "cong", "vap"]:
		var game = load("res://main.tscn").instantiate()
		root.add_child(game)
		await process_frame
		game.set_process(false)
		game.build(3)
		match shot:
			"chay":
				game.dist = 22.0
			"chot":
				for it in game.items:
					if it.kind == "mam":
						game.dist = it.at - 7.0
						break
			"cho":
				game.dist = 60.0
				game.dog_left = 5.0
			"thung":
				game.dist = 45.0
				game.has_basket = true
			"vap":
				game.dist = 22.0
				game.hurt = 5.0
				game.safe = 9.0
			"cong":
				game.dist = game.GOAL - 12.0
				game.has_basket = false
		for i in 50:
			game.step_game(1.0 / 60.0)
		for i in 4:
			await process_frame
		root.get_texture().get_image().save_png(dir + "/3d_" + shot + ".png")
		game.free()
	quit()
