extends Node3D
# Gà chạy tại chỗ, cả cái chợ trôi về phía nó.

const LANE := 2.0
const GOAL := 700.0
const DOG_TIME := 6.0
const Sound := preload("res://scripts/sound.gd")

static var muted := false
var sound: Sound

var rng := RandomNumberGenerator.new()
var items: Array = []     # {kind, lane, at, node, done}
var scenery: Array = []
var debris: Array = []    # {node, vel, life}

var dist := 0.0
var lane := 0
var x := 0.0
var y := 0.0
var vy := 0.0
var flapped := false
var duck := 0.0
var has_basket := false
var dog_left := 0.0
var safe := 0.0           # vài giây không va chạm sau khi được cứu
var hurt := 0.0           # còn > 0 thì vấp lần nữa là bị tóm
var state := "chay"       # chay, tom, thoat
var clock := 0.0

var chicken: Node3D
var dog: Node3D
var basket: Node3D
var chaser: Node3D
var camera: Camera3D
var info: Label
var banner: Label
var banner_time := 0.0

func _ready() -> void:
	_bind("trai", [KEY_A, KEY_LEFT])
	_bind("phai", [KEY_D, KEY_RIGHT])
	_bind("nhay", [KEY_SPACE, KEY_W, KEY_UP])
	_bind("cui", [KEY_S, KEY_DOWN])
	_bind("lai", [KEY_R])
	rng.randomize()
	_bind("tat_tieng", [KEY_M])
	sound = Sound.new()
	add_child(sound)
	AudioServer.set_bus_mute(0, muted)
	_world()
	chicken = Art.chicken()
	add_child(chicken)
	dog = Art.dog()
	add_child(dog)
	basket = Art.basket()
	add_child(basket)
	chaser = Art.vendor(Color("e53935"))
	chaser.position = Vector3(1.6, 0, 8.0)
	chaser.scale = Vector3.ONE * 0.85
	add_child(chaser)
	_hud()
	build(rng.randi())
	say("Sắp Tết rồi. Bạn là con gà. CHẠY!\nA/D đổi làn   Space nhảy (bấm nữa để đập cánh)   S cúi   M tắt tiếng", 4.0)

func _bind(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)

func _world() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8fd3f4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff3e0")
	env.environment.ambient_light_energy = 0.4
	env.environment.fog_enabled = true
	env.environment.fog_mode = Environment.FOG_MODE_DEPTH
	env.environment.fog_depth_begin = 35.0
	env.environment.fog_depth_end = 85.0
	env.environment.fog_light_color = Color("bfe6fa")
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	add_child(sun)
	camera = Camera3D.new()
	camera.position = Vector3(0, 3.3, 5.0)
	camera.rotation_degrees = Vector3(-19, 0, 0)
	camera.fov = 68.0
	add_child(camera)
	Art.box(self, Vector3(6.6, 0.2, 130), Vector3(0, -0.1, -50), Color("c8a57a"))
	for s in [-1.0, 1.0]:
		Art.box(self, Vector3(20, 0.2, 130), Vector3(s * 13.3, -0.12, -50), Color("a5c77a"))
	# hai dãy nhà và sạp, cờ Tết: trôi rồi quay vòng
	var walls := [Color("ffcc80"), Color("f8bbd0"), Color("c5e1a5"), Color("fff59d")]
	for i in 16:
		var seg := Node3D.new()
		for s in [-1.0, 1.0]:
			var h := 2.6 + ((i * 7 + int(s) * 3 + 9) % 5) * 0.45
			Art.box(seg, Vector3(3.0, h, 5.0), Vector3(s * 7.0, h / 2.0, 0), walls[(i + int(s) + 1) % 4])
			Art.box(seg, Vector3(3.5, 0.5, 5.4), Vector3(s * 7.0, h + 0.2, 0), Color("d98b6a"))
			Art.box(seg, Vector3(1.4, 0.8, 2.4), Vector3(s * 4.3, 0.4, 0), Color("8d5a2b"))
			Art.box(seg, Vector3(1.8, 0.12, 2.8), Vector3(s * 4.3, 2.1, 0), Color("e53935") if i % 2 == 0 else Color("1e88e5"))
			for k in 6:
				Art.ball(seg, 0.2, Vector3(s * 4.3, 0.95, -0.9 + k * 0.36), [Color("2e7d32"), Color("fb8c00"), Color("fdd835")][k % 3])
		for k in 9:
			var flag := Art.cyl(seg, 0.28, 0.0, 0.5, Vector3(-3.2 + k * 0.8, 4.6 - 0.02 * (16 - (k - 4) * (k - 4)), 0), Color("e53935") if k % 2 == 0 else Color("ffca28"))
			flag.scale.z = 0.15
		seg.position.z = -i * 6.0 + 6.0
		scenery.append(seg)
		add_child(seg)

func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	info = _label(layer, Vector2(20, 14), 28)
	banner = _label(layer, Vector2(0, 120), 36)
	banner.size.x = 1280
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _label(parent: Node, at: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = at
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color("3e2723"))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l

func say(text: String, seconds: float) -> void:
	banner.text = text
	banner_time = seconds

func add_item(kind: String, at_lane: int, at: float) -> Dictionary:
	var node: Node3D
	match kind:
		"thung_hang": node = Art.crate()
		"mai": node = Art.awning()
		"xe": node = Art.cart()
		"nguoi": node = Art.vendor([Color("1e88e5"), Color("8e24aa"), Color("00897b")][rng.randi() % 3])
		"mam": node = Art.altar()
		"thung": node = Art.basket()
		"cho": node = Art.dog()
	var it := {"kind": kind, "lane": at_lane, "at": at, "node": node, "done": false}
	add_child(node)
	node.position = Vector3(at_lane * LANE, 0, -(at - dist))
	node.visible = at - dist < 90.0
	items.append(it)
	return it

func clear_items() -> void:
	for it in items:
		it.node.queue_free()
	items.clear()

# Xếp đường đua. Mỗi hàng luôn chừa ít nhất một lối sống.
func build(seed_value: int) -> void:
	rng.seed = seed_value
	clear_items()
	var at := 30.0
	var row := 1
	while at < GOAL - 25.0:
		var lanes := [-1, 0, 1]
		for i in range(2, 0, -1):
			var j := rng.randi_range(0, i)
			var t: int = lanes[i]
			lanes[i] = lanes[j]
			lanes[j] = t
		if row % 9 == 0:
			# chốt soát gà: ba người chắn đường, một làn có mâm cúng phía trước
			add_item("mam", lanes[0], at - 2.0)
			for l in lanes:
				add_item("nguoi", l, at)
			at += 6.0
		elif row % 9 == 5:
			add_item("cho" if (row / 9) % 2 == 1 else "thung", lanes[0], at)
		else:
			var kinds := ["thung_hang", "mai", "xe", "nguoi"]
			var count := 1 if rng.randf() < 0.45 else 2
			for i in count:
				add_item(kinds[rng.randi() % 4], lanes[i], at)
		at += rng.randf_range(10.0, 13.0)
		row += 1
	var g := Art.gate()
	add_child(g)
	items.append({"kind": "cong", "lane": 0, "at": GOAL, "node": g, "done": false})
	g.position.z = -GOAL
	g.visible = false

func speed() -> float:
	if dog_left > 0.0:
		return 24.0
	return 10.0 + 5.0 * dist / GOAL

func move_lane(dir: int) -> void:
	var to := clampi(lane + dir, -1, 1)
	if to != lane:
		sound.play("lan")
	lane = to

func jump() -> void:
	duck = 0.0
	if y <= 0.01:
		vy = 8.0
		sound.play("nhay")
	elif not flapped:
		flapped = true
		vy = 6.5
		sound.play("canh")

func crouch() -> void:
	duck = 0.7
	sound.play("cui")
	if y > 0.01:
		vy = -12.0

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	banner_time -= delta
	banner.visible = banner_time > 0.0 or state != "chay"
	if Input.is_action_just_pressed("lai"):
		get_tree().reload_current_scene()
		return
	if Input.is_action_just_pressed("tat_tieng"):
		muted = not muted
		AudioServer.set_bus_mute(0, muted)
	_fly_debris(delta)
	if state != "chay":
		return
	if Input.is_action_just_pressed("trai"):
		move_lane(-1)
	if Input.is_action_just_pressed("phai"):
		move_lane(1)
	if Input.is_action_just_pressed("nhay"):
		jump()
	if Input.is_action_just_pressed("cui"):
		crouch()
	step_game(delta)

func step_game(delta: float) -> void:
	clock += delta
	var move := speed() * delta
	dist += move
	duck -= delta
	safe -= delta
	hurt -= delta
	if dog_left > 0.0:
		dog_left -= delta
		if dog_left <= 0.0:
			safe = 1.5
			say("Chó mệt, nó hất bạn xuống!", 1.5)
	x = move_toward(x, lane * LANE, 14.0 * delta)
	vy -= 24.0 * delta
	y = maxf(0.0, y + vy * delta)
	if y == 0.0:
		vy = 0.0
		flapped = false

	for seg in scenery:
		seg.position.z += move
		if seg.position.z > 12.0:
			seg.position.z -= scenery.size() * 6.0
	for it in items:
		var rel: float = it.at - dist
		it.node.position.z = -rel
		it.node.visible = rel < 90.0 and rel > -6.0
		if it.kind == "cong":
			if rel <= 0.0:
				_win()
		elif not it.done and absf(rel) < 0.7 and absf(x - it.lane * LANE) < 1.1:
			_touch(it)
		if state != "chay":
			break
	_pose()
	info.text = "Còn %d m tới cổng làng%s%s" % [maxi(0, int(GOAL - dist)), "    ĐANG CÓ THÚNG" if has_basket else "", "    CƯỠI CHÓ %d" % ceili(dog_left) if dog_left > 0.0 else ""]

func _touch(it: Dictionary) -> void:
	var kind: String = it.kind
	match kind:
		"thung":
			has_basket = true
			sound.play("thung")
			it.done = true
			it.node.position.y = -50.0
			say("Chui thúng! Qua mặt được một lần.", 1.5)
			return
		"cho":
			dog_left = DOG_TIME
			sound.play("cho")
			it.done = true
			it.node.position.y = -50.0
			say("CƯỠI CHÓ!", 1.2)
			return
		"mam":
			if y < 0.6:
				it.done = true
				safe = 1.0
				sound.play("cung")
				say("Gà cúng đứng im... không ai dám đụng.", 1.6)
			return
	if safe > 0.0:
		return
	if dog_left > 0.0:
		it.done = true
		_smash(it)
		return
	if kind == "thung_hang" and y > 0.75:
		return
	if kind == "mai" and (duck > 0.0 and y < 0.3):
		return
	if kind == "nguoi" and y > 2.3:
		return
	if kind == "xe" and y > 2.0:
		return
	it.done = true
	if has_basket:
		has_basket = false
		safe = 0.8
		sound.play("do")
		say("Cái thúng biết đi... rách mất rồi.", 1.5)
		return
	if kind == "nguoi":
		_caught("Lao thẳng vào tay cô bán gà!")
	elif hurt > 0.0:
		_caught("Vấp hai lần liền, bị tóm!")
	else:
		hurt = 5.0
		_smash(it)
		sound.play("vap")
		say("Úi! Cô bán gà sát đít rồi!", 1.5)

func _caught(why: String) -> void:
	sound.music.stop()
	sound.play("tom")
	state = "tom"
	say(why + "\nChạy được %d m.   R: chạy lại" % int(dist), 999.0)

func _win() -> void:
	sound.music.stop()
	sound.play("thoat")
	state = "thoat"
	say("THOÁT RỒI! Ò ó o o!\n%d giây.   R: chạy lại" % int(clock), 999.0)

# Đồ đạc bay tứ tung.
func _smash(it: Dictionary) -> void:
	sound.play("do")
	it.node.visible = false
	it.node.position.y = -50.0
	for i in 14:
		var n := Node3D.new()
		var col: Color = [Color("2e7d32"), Color("fb8c00"), Color("e53935"), Color("fdd835"), Color("8d5a2b")][i % 5]
		if i % 3 == 0:
			Art.box(n, Vector3(0.3, 0.12, 0.2), Vector3.ZERO, col)
		else:
			Art.ball(n, 0.18, Vector3.ZERO, col)
		n.position = Vector3(it.lane * LANE + rng.randf_range(-0.6, 0.6), rng.randf_range(0.3, 1.4), -0.5)
		add_child(n)
		debris.append({"node": n, "vel": Vector3(rng.randf_range(-6, 6), rng.randf_range(3, 9), rng.randf_range(-9, 1)), "life": 1.8})

func _fly_debris(delta: float) -> void:
	for d in debris.duplicate():
		d.vel.y -= 20.0 * delta
		d.node.position += d.vel * delta
		d.node.rotate(Vector3(1, 0.4, 0.2).normalized(), 8.0 * delta)
		if d.node.position.y < 0.15:
			d.node.position.y = 0.15
			d.vel.y = absf(d.vel.y) * 0.45
		d.life -= delta
		if d.life <= 0.0:
			d.node.queue_free()
			debris.erase(d)

func _pose() -> void:
	var riding := dog_left > 0.0
	dog.visible = riding
	dog.position = Vector3(x, y + absf(sin(clock * 14.0)) * 0.15, 0)
	chicken.position = Vector3(x, y + (0.75 + absf(sin(clock * 14.0)) * 0.2 if riding else 0.0), 0)
	var low := duck > 0.0 and y < 0.3
	chicken.scale = Vector3(1.15, 0.6, 1.15) if low else Vector3.ONE
	chicken.rotation.z = (lane * LANE - x) * -0.12 + (sin(clock * 30.0) * 0.2 if hurt > 4.0 else 0.0)
	var run := sin(clock * 22.0) if y == 0.0 and not riding else 0.0
	chicken.get_node("LegL").rotation.x = run * 0.9
	chicken.get_node("LegR").rotation.x = -run * 0.9
	var flap := absf(sin(clock * 25.0)) * 1.3 if y > 0.0 or riding else 0.15
	chicken.get_node("WingL").rotation.z = -flap
	chicken.get_node("WingR").rotation.z = flap
	basket.visible = has_basket
	basket.position = chicken.position + Vector3(0, 1.15 if not low else 0.65, 0.05)
	basket.scale = Vector3(0.62, 0.5, 0.62)
	# người đuổi: bình thường ở ngoài khung hình, vấp thì ló ra
	var near := 1.8 if hurt > 0.0 else 8.0
	chaser.position = Vector3(move_toward(chaser.position.x, x + (1.5 if x <= 0.5 else -1.5), 0.15), 0, move_toward(chaser.position.z, near, 0.2))
	chaser.rotation.y = PI
	camera.position.x = x * 0.5
