extends SceneTree
# Kiểm tra luật chơi, rồi cho bot chạy hết đường đua.

var game
var fails := 0

func _init() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "SAI  ") + what)
	if not ok:
		fails += 1

func fresh() -> void:
	if game:
		game.free()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)

# một chướng ngại cách 8 m, có thể bấm phím khi còn cách 'when' mét
func one(kind: String, act := "", when := 3.0) -> void:
	await fresh()
	game.clear_items()
	game.add_item(kind, 0, 8.0)
	var used := false
	while game.dist < 11.0 and game.state == "chay":
		if not used and act != "" and 8.0 - game.dist <= when:
			game.call(act)
			used = true
		game.step_game(1.0 / 60.0)

func _run() -> void:
	await one("nguoi")
	check(game.state == "tom", "đâm vào người thì bị tóm")
	await one("thung_hang")
	check(game.state == "chay" and game.hurt > 0.0, "đâm sạp thì vấp")
	await one("thung_hang", "jump")
	check(game.hurt <= 0.0, "nhảy qua sạp")
	await one("mai")
	check(game.hurt > 0.0, "không cúi thì đụng mái")
	await one("mai", "crouch")
	check(game.hurt <= 0.0, "cúi chui qua mái")
	await one("thung")
	check(game.has_basket, "nhặt được thúng")
	game.add_item("nguoi", 0, game.dist + 5.0)
	for i in 60:
		game.step_game(1.0 / 60.0)
	check(game.state == "chay" and not game.has_basket, "thúng cứu một lần")
	await one("cho")
	game.add_item("xe", 0, game.dist + 10.0)
	for i in 60:
		game.step_game(1.0 / 60.0)
	check(game.state == "chay" and game.debris.size() > 0, "cưỡi chó húc bay xe")
	await one("mam")
	game.add_item("nguoi", 0, game.dist + 0.5)
	for i in 30:
		game.step_game(1.0 / 60.0)
	check(game.state == "chay", "gà cúng qua được chốt")

	await one("nguoi")
	check(game.sound.last == "tom" and not game.sound.music.playing, "bị tóm thì kêu và tắt nhạc")
	await fresh()
	game.jump()
	check(game.sound.last == "nhay" and game.sound.music.playing, "nhảy có tiếng, có nhạc nền")
	var empty: Array = game.sound.sounds.keys().filter(func(k): return game.sound.sounds[k].data.size() < 1000)
	check(empty.is_empty(), "mọi âm thanh đều có dữ liệu")

	# bot chỉ đổi làn, nhảy, cúi: đường nào sinh ra cũng phải qua được
	var won := 0
	for s in 20:
		await fresh()
		game.build(s)
		for i in 60 * 90:
			bot()
			game.step_game(1.0 / 60.0)
			if game.state != "chay":
				break
		if game.state == "thoat":
			won += 1
		else:
			print("     seed %d chết ở %d m" % [s, int(game.dist)])
			for it in game.items:
				if absf(it.at - game.dist) < 14.0 and it.kind != "cong":
					print("       %s làn %d cách %.1f xong=%s" % [it.kind, it.lane, it.at - game.dist, it.done])
			print("       gà làn %d x=%.2f" % [game.lane, game.x])
	check(won == 20, "bot về đích %d/20 đường" % won)
	print("Số lỗi: %d" % fails)
	quit(1 if fails > 0 else 0)

func bot() -> void:
	var cost := {-1: 0.0, 0: 0.0, 1: 0.0}
	var next := {}
	var first := INF
	for it in game.items:
		var rel: float = it.at - game.dist
		if it.done or rel < -0.7 or rel > 9.0 or it.kind == "cong":
			continue
		if it.kind == "mam":
			cost[it.lane] -= 20.0
			continue
		if it.kind in ["cho", "thung"]:
			continue
		cost[it.lane] += {"xe": 10.0, "nguoi": 9.0, "thung_hang": 1.0, "mai": 1.0}[it.kind]
		if not next.has(it.lane):
			next[it.lane] = it
	var best: int = game.lane
	for l in [-1, 0, 1]:
		if cost[l] < cost[best]:
			best = l
	var step: int = game.lane + signi(best - game.lane)
	var blocked := false
	for other in game.items:
		var r: float = other.at - game.dist
		if not other.done and other.lane == step and other.kind in ["xe", "nguoi", "thung_hang", "mai"] and r > -0.8 and r < 1.2:
			blocked = true
	if best != game.lane and not blocked:
		game.move_lane(signi(best - game.lane))
	var it = next.get(game.lane)
	if it and it.at - game.dist < 2.5:
		if it.kind == "thung_hang" and game.y <= 0.01:
			game.jump()
		elif it.kind == "mai" and game.duck <= 0.0:
			game.crouch()
