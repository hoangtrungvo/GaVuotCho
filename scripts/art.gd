# Mọi mô hình ghép từ khối cơ bản. Gốc nằm ở mặt đất, mặt quay về -Z.
class_name Art

static var _mats := {}

static func mat(col: Color) -> StandardMaterial3D:
	if not _mats.has(col):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.9
		_mats[col] = m
	return _mats[col]

static func mesh(parent: Node3D, m: Mesh, at: Vector3, col: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	n.material_override = mat(col)
	parent.add_child(n)
	return n

static func box(p: Node3D, size: Vector3, at: Vector3, col: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh(p, m, at, col)

static func ball(p: Node3D, r: float, at: Vector3, col: Color, squash := Vector3.ONE) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	var n := mesh(p, m, at, col)
	n.scale = squash
	return n

static func cyl(p: Node3D, top: float, bottom: float, h: float, at: Vector3, col: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 14
	return mesh(p, m, at, col)

static func chicken() -> Node3D:
	var g := Node3D.new()
	var yellow := Color("f7b733")
	var leg := Color("e0701b")
	for s in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.name = "LegL" if s < 0 else "LegR"
		hip.position = Vector3(s * 0.17, 0.4, 0)
		g.add_child(hip)
		box(hip, Vector3(0.07, 0.4, 0.07), Vector3(0, -0.2, 0), leg)
		box(hip, Vector3(0.14, 0.05, 0.26), Vector3(0, -0.38, -0.07), leg)
		var wing := Node3D.new()
		wing.name = "WingL" if s < 0 else "WingR"
		wing.position = Vector3(s * 0.36, 0.72, 0)
		g.add_child(wing)
		ball(wing, 0.26, Vector3(s * 0.05, -0.08, 0.05), Color("d98c1f"), Vector3(0.35, 0.8, 1.2))
	ball(g, 0.4, Vector3(0, 0.66, 0.02), yellow, Vector3(1.0, 0.9, 1.15))
	ball(g, 0.23, Vector3(0, 1.07, -0.3), yellow)
	ball(g, 0.1, Vector3(0, 1.33, -0.3), Color("e53935"), Vector3(0.5, 1.0, 1.3))
	var beak := cyl(g, 0.0, 0.09, 0.2, Vector3(0, 1.04, -0.57), leg)
	beak.rotation.x = -PI / 2
	for s in [-1.0, 1.0]:
		ball(g, 0.06, Vector3(s * 0.15, 1.13, -0.45), Color.WHITE)
		ball(g, 0.033, Vector3(s * 0.165, 1.13, -0.5), Color.BLACK)
	for k in 3:
		var tail := box(g, Vector3(0.09, 0.45, 0.08), Vector3((k - 1) * 0.12, 0.95, 0.47), Color("2f6b4f"))
		tail.rotation = Vector3(0.7, 0, (1 - k) * 0.3)
	return g

static func dog() -> Node3D:
	var g := Node3D.new()
	var fur := Color("b5651d")
	ball(g, 0.42, Vector3(0, 0.55, 0.1), fur, Vector3(0.85, 0.75, 1.6))
	ball(g, 0.3, Vector3(0, 0.85, -0.65), fur)
	ball(g, 0.15, Vector3(0, 0.78, -0.92), fur.lightened(0.3), Vector3(1.0, 0.8, 1.2))
	ball(g, 0.06, Vector3(0, 0.82, -1.09), Color.BLACK)
	for s in [-1.0, 1.0]:
		ball(g, 0.13, Vector3(s * 0.27, 0.98, -0.6), fur.darkened(0.35), Vector3(0.5, 1.4, 0.8))
		ball(g, 0.045, Vector3(s * 0.13, 0.95, -0.91), Color.BLACK)
		for z in [-0.35, 0.55]:
			box(g, Vector3(0.13, 0.5, 0.13), Vector3(s * 0.24, 0.25, z), fur.darkened(0.2))
	var tail := box(g, Vector3(0.1, 0.55, 0.1), Vector3(0, 0.95, 0.82), fur)
	tail.rotation.x = 0.6
	return g

static func basket() -> Node3D:
	var g := Node3D.new()
	cyl(g, 0.3, 0.68, 0.75, Vector3(0, 0.38, 0), Color("c9974f"))
	for y in [0.06, 0.34, 0.62]:
		var r: float = lerpf(0.69, 0.36, y / 0.7)
		cyl(g, r, r + 0.02, 0.07, Vector3(0, y, 0), Color("8d6330"))
	return g

static func vendor(shirt: Color) -> Node3D:
	var g := Node3D.new()
	var skin := Color("f1c27d")
	for s in [-1.0, 1.0]:
		box(g, Vector3(0.22, 0.8, 0.22), Vector3(s * 0.16, 0.4, 0), Color("37474f"))
		var arm := box(g, Vector3(0.16, 0.75, 0.16), Vector3(s * 0.5, 1.25, 0.25), skin)
		arm.rotation.x = -1.1
	box(g, Vector3(0.7, 0.85, 0.4), Vector3(0, 1.22, 0), shirt)
	ball(g, 0.28, Vector3(0, 1.93, 0), skin)
	for s in [-1.0, 1.0]:
		ball(g, 0.04, Vector3(s * 0.1, 1.96, 0.27), Color.BLACK)
	cyl(g, 0.0, 0.6, 0.35, Vector3(0, 2.22, 0), Color("f3e2a9"))
	return g

static func altar() -> Node3D:
	var g := Node3D.new()
	box(g, Vector3(1.6, 0.25, 1.0), Vector3(0, 0.12, 0), Color("b71c1c"))
	box(g, Vector3(1.7, 0.06, 1.1), Vector3(0, 0.27, 0), Color("ffca28"))
	for s in [-1.0, 1.0]:
		ball(g, 0.2, Vector3(s * 0.6, 0.42, -0.2), Color("ffb300"), Vector3(1.0, 0.7, 1.0))
		for k in 3:
			box(g, Vector3(0.025, 0.6, 0.025), Vector3(s * 0.65 + (k - 1) * 0.07, 0.6, 0.3), Color("8d6e63"))
			ball(g, 0.035, Vector3(s * 0.65 + (k - 1) * 0.07, 0.92, 0.3), Color("ff5722"))
	return g

static func crate() -> Node3D:
	var g := Node3D.new()
	box(g, Vector3(1.6, 0.6, 0.7), Vector3(0, 0.3, 0), Color("8d5a2b"))
	var cols := [Color("2e7d32"), Color("fb8c00"), Color("e53935")]
	for i in 8:
		ball(g, 0.19, Vector3(-0.6 + (i % 4) * 0.4, 0.68, -0.17 + (i / 4) * 0.34), cols[i % 3])
	return g

# Mái sạp thấp: phải cúi đầu chui qua.
static func awning() -> Node3D:
	var g := Node3D.new()
	for s in [-1.0, 1.0]:
		box(g, Vector3(0.1, 1.9, 0.1), Vector3(s * 0.9, 0.95, 0), Color("795548"))
	for i in 6:
		box(g, Vector3(0.3, 0.75, 0.15), Vector3(-0.75 + i * 0.3, 1.45, 0), Color("e53935") if i % 2 == 0 else Color.WHITE)
	return g

static func cart() -> Node3D:
	var g := Node3D.new()
	box(g, Vector3(1.5, 0.9, 1.4), Vector3(0, 0.95, 0), Color("00897b"))
	box(g, Vector3(1.6, 0.6, 1.2), Vector3(0, 1.7, 0), Color("fdd835"))
	for s in [-1.0, 1.0]:
		var w := cyl(g, 0.4, 0.4, 0.14, Vector3(s * 0.8, 0.4, 0), Color("37474f"))
		w.rotation.z = PI / 2
	return g

static func gate() -> Node3D:
	var g := Node3D.new()
	for s in [-1.0, 1.0]:
		box(g, Vector3(0.8, 4.5, 0.8), Vector3(s * 3.8, 2.25, 0), Color("a1887f"))
	box(g, Vector3(9.4, 1.1, 0.9), Vector3(0, 4.6, 0), Color("8d3b2a"))
	box(g, Vector3(10.2, 0.25, 1.4), Vector3(0, 5.3, 0), Color("d98b6a"))
	var l := Label3D.new()
	l.text = "CỔNG LÀNG"
	l.font_size = 120
	l.pixel_size = 0.006
	l.modulate = Color("ffe082")
	l.position = Vector3(0, 4.6, 0.47)
	g.add_child(l)
	return g
