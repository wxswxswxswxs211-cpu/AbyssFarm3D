extends RefCounted

## 第 6 周场景搭建器（核心）：把灰盒方块替换为成型的废土场景。
## 所有静态几何按「分组|材质」合批成少量网格（世界坐标三平面贴图），
## 碰撞体单独收集，避免上千个 MeshInstance3D 拖慢渲染。

const FACES := [
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
	[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
	[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
]

var root: Node3D
var rng := RandomNumberGenerator.new()
var _batch: Dictionary = {}
var _bodies: Dictionary = {}
var _groups: Dictionary = {}
## 夜间才点亮的发光体分组（路灯灯头等），由 atmosphere.gd 控制显隐
var night_glow: Node3D
## 路灯点光源，供 atmosphere.gd 调整亮度
var lamp_lights: Array[OmniLight3D] = []

func _init(p_root: Node3D, seed_value: int = 20261213) -> void:
	root = p_root
	rng.seed = seed_value

# ---------------------------------------------------------------- 基础

static func T(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)

func group(group_name: String) -> Node3D:
	if _groups.has(group_name):
		return _groups[group_name]
	var node := Node3D.new()
	node.name = group_name
	root.add_child(node)
	_groups[group_name] = node
	return node

func _st(group_name: String, mat: String) -> SurfaceTool:
	var key := group_name + "|" + mat
	if not _batch.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batch[key] = st
	return _batch[key]

func _material(key: String) -> Material:
	if key.begins_with("#"):
		return ArtKit.flat(Color.html(key))
	if key.begins_with("glow:"):
		var color_name := key.substr(5)
		return ArtKit.glow(ArtKit.color(color_name), 2.6)
	return ArtKit.surface(key)

func _body(group_name: String) -> StaticBody3D:
	if _bodies.has(group_name):
		return _bodies[group_name]
	var body := StaticBody3D.new()
	body.name = "Body_" + group_name
	body.collision_layer = 1
	group(group_name).add_child(body)
	_bodies[group_name] = body
	return body

# ---------------------------------------------------------------- 几何

func box_b(group_name: String, mat: String, xform: Transform3D, size: Vector3) -> void:
	var st := _st(group_name, mat)
	var h := size * 0.5
	var b := xform.basis
	for f in FACES:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var c := Vector3(n.x * h.x, n.y * h.y, n.z * h.z)
		var hu := Vector3(absf(u.x) * h.x, absf(u.y) * h.y, absf(u.z) * h.z)
		var hv := Vector3(absf(v.x) * h.x, absf(v.y) * h.y, absf(v.z) * h.z)
		var p0 := c - hu - hv
		var p1 := c + hu - hv
		var p2 := c + hu + hv
		var p3 := c - hu + hv
		var wn := (b * n).normalized()
		for p: Vector3 in [p0, p2, p1, p0, p3, p2]:
			st.set_normal(wn)
			st.add_vertex(xform * p)

func box(group_name: String, mat: String, center: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	box_b(group_name, mat, Transform3D(Basis(Vector3.UP, rot_y), center), size)

## 任意朝向的盒子：basis 决定朝向
func box_rot(group_name: String, mat: String, center: Vector3, size: Vector3, basis: Basis) -> void:
	box_b(group_name, mat, Transform3D(basis, center), size)

func cyl(group_name: String, mat: String, base: Vector3, radius: float, height: float,
		sides: int = 8, top_radius: float = -1.0, basis: Basis = Basis.IDENTITY) -> void:
	var st := _st(group_name, mat)
	var rt := radius if top_radius < 0.0 else top_radius
	var xf := Transform3D(basis, base)
	var up := (basis * Vector3.UP).normalized()
	for i in range(sides):
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var b0 := xf * (d0 * radius)
		var b1 := xf * (d1 * radius)
		var t0 := xf * (d0 * rt + Vector3(0.0, height, 0.0))
		var t1 := xf * (d1 * rt + Vector3(0.0, height, 0.0))
		var n0 := (basis * d0).normalized()
		var n1 := (basis * d1).normalized()
		st.set_normal(n0)
		st.add_vertex(b0)
		st.set_normal(n1)
		st.add_vertex(t1)
		st.set_normal(n1)
		st.add_vertex(b1)
		st.set_normal(n0)
		st.add_vertex(b0)
		st.set_normal(n0)
		st.add_vertex(t0)
		st.set_normal(n1)
		st.add_vertex(t1)
		if radius > 0.001:
			var cb := xf * Vector3.ZERO
			st.set_normal(-up)
			st.add_vertex(cb)
			st.set_normal(-up)
			st.add_vertex(b1)
			st.set_normal(-up)
			st.add_vertex(b0)
		if rt > 0.001:
			var ct := xf * Vector3(0.0, height, 0.0)
			st.set_normal(up)
			st.add_vertex(ct)
			st.set_normal(up)
			st.add_vertex(t0)
			st.set_normal(up)
			st.add_vertex(t1)

## 两点之间的圆柱（电线杆斜撑、树枝、枪管等）
func beam(group_name: String, mat: String, a: Vector3, b: Vector3, radius: float, sides: int = 6,
		top_radius: float = -1.0) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.001:
		return
	cyl(group_name, mat, a, radius, length, sides, top_radius, Basis(Quaternion(Vector3.UP, dir / length)))

func tri_out(group_name: String, mat: String, a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> void:
	var st := _st(group_name, mat)
	var n := (b - a).cross(c - a).normalized()
	if n.dot(hint) < 0.0:
		var tmp := b
		b = c
		c = tmp
		n = -n
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_normal(n)
	st.add_vertex(c)

func quad_out(group_name: String, mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		hint: Vector3) -> void:
	tri_out(group_name, mat, a, b, c, hint)
	tri_out(group_name, mat, a, c, d, hint)

func collider_b(group_name: String, xform: Transform3D, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.transform = xform
	_body(group_name).add_child(shape)

func collider(group_name: String, center: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	collider_b(group_name, Transform3D(Basis(Vector3.UP, rot_y), center), size)

func commit() -> void:
	for key: String in _batch.keys():
		var parts := key.split("|")
		var mesh: ArrayMesh = _batch[key].commit()
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var inst := MeshInstance3D.new()
		inst.name = "Batch_%s_%s" % [parts[0], parts[1].replace("#", "").replace(":", "")]
		inst.mesh = mesh
		inst.material_override = _material(parts[1])
		group(parts[0]).add_child(inst)
	_batch.clear()
	night_glow = group("nightglow")

# ---------------------------------------------------------------- 墙体与门窗

func _wall_seg(group_name: String, mat: String, xf: Transform3D, x0: float, x1: float,
		y0: float, y1: float, thick: float, collide: bool) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01:
		return
	var xform := xf * T(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0.0))
	var size := Vector3(x1 - x0, y1 - y0, thick)
	box_b(group_name, mat, xform, size)
	if collide:
		collider_b(group_name, xform, size)

## 带门窗洞的墙。a→b 为墙中线两端（y 为墙脚高度），out_dir 为外侧方向。
## openings: [{t, w, y0, y1, kind, closed, boarded}]
func wall(group_name: String, mat: String, a: Vector3, b: Vector3, height: float, thick: float,
		openings: Array, collide: bool, out_dir: Vector3, trim: String = "wood_dark") -> void:
	var d := b - a
	var length := d.length()
	var dir := d / length
	var xf := Transform3D(Basis(Vector3.UP, atan2(-dir.z, dir.x)), a)
	var ops := openings.duplicate()
	ops.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
	var cursor := 0.0
	for op: Dictionary in ops:
		var half := float(op["w"]) * 0.5
		var t0 := maxf(0.0, float(op["t"]) - half)
		var t1 := minf(length, float(op["t"]) + half)
		_wall_seg(group_name, mat, xf, cursor, t0, 0.0, height, thick, collide)
		var y0 := float(op.get("y0", 0.0))
		var y1 := float(op.get("y1", 2.0))
		_wall_seg(group_name, mat, xf, t0, t1, 0.0, y0, thick, collide)
		_wall_seg(group_name, mat, xf, t0, t1, y1, height, thick, collide)
		if collide and String(op.get("kind", "window")) == "window":
			# 窗户不通行：补一块薄碰撞
			collider_b(group_name, xf * T(Vector3(float(op["t"]), (y0 + y1) * 0.5, 0.0)),
				Vector3(t1 - t0, y1 - y0, thick * 0.5))
		_dress_opening(group_name, xf, op, thick, trim)
		cursor = t1
	_wall_seg(group_name, mat, xf, cursor, length, 0.0, height, thick, collide)

func _dress_opening(group_name: String, xf: Transform3D, op: Dictionary, thick: float, trim: String) -> void:
	var kind := String(op.get("kind", "window"))
	var tc := float(op["t"])
	var w := float(op["w"])
	var y0 := float(op.get("y0", 0.0))
	var y1 := float(op.get("y1", 2.0))
	var zc := -(thick * 0.5 + 0.015)
	var f := 0.07
	if kind == "window":
		box_b(group_name, "glass_dark", xf * T(Vector3(tc, (y0 + y1) * 0.5, 0.0)), Vector3(w, y1 - y0, 0.04))
		box_b(group_name, trim, xf * T(Vector3(tc, y1 - f * 0.5, zc)), Vector3(w + f * 2.0, f, 0.08))
		box_b(group_name, trim, xf * T(Vector3(tc, y0 + f * 0.5, zc)), Vector3(w + f * 2.0 + 0.1, f, 0.12))
		box_b(group_name, trim, xf * T(Vector3(tc - w * 0.5, (y0 + y1) * 0.5, zc)), Vector3(f, y1 - y0, 0.08))
		box_b(group_name, trim, xf * T(Vector3(tc + w * 0.5, (y0 + y1) * 0.5, zc)), Vector3(f, y1 - y0, 0.08))
		box_b(group_name, trim, xf * T(Vector3(tc, (y0 + y1) * 0.5, zc)), Vector3(0.04, y1 - y0, 0.05))
		if bool(op.get("boarded", false)):
			var count := 2 + rng.randi() % 2
			for i in range(count):
				var yy := lerpf(y0 + 0.14, y1 - 0.14, (float(i) + 0.5) / float(count))
				var roll := rng.randf_range(-0.12, 0.12)
				box_b(group_name, "wood_old",
					xf * Transform3D(Basis(Vector3.BACK, roll), Vector3(tc, yy, zc - 0.03)),
					Vector3(w + 0.3, 0.17, 0.04))
	elif kind == "door":
		var f2 := 0.08
		box_b(group_name, trim, xf * T(Vector3(tc - w * 0.5 - f2 * 0.5, y1 * 0.5, 0.0)), Vector3(f2, y1, thick + 0.06))
		box_b(group_name, trim, xf * T(Vector3(tc + w * 0.5 + f2 * 0.5, y1 * 0.5, 0.0)), Vector3(f2, y1, thick + 0.06))
		box_b(group_name, trim, xf * T(Vector3(tc, y1 + f2 * 0.5, 0.0)), Vector3(w + f2 * 2.0, f2, thick + 0.06))
		if bool(op.get("closed", false)):
			box_b(group_name, "wood_dark", xf * T(Vector3(tc, y1 * 0.5, -0.02)), Vector3(w, y1, 0.07))
			box_b(group_name, "metal_dark", xf * T(Vector3(tc + w * 0.32, y1 * 0.48, -0.07)), Vector3(0.05, 0.14, 0.05))
		else:
			var ang := rng.randf_range(1.6, 2.1)
			var hinge := Transform3D(Basis(Vector3.UP, ang), Vector3(tc - w * 0.5, 0.0, -thick * 0.5))
			box_b(group_name, "wood_dark", xf * hinge * T(Vector3(w * 0.5, y1 * 0.5, 0.0)),
				Vector3(w, y1 - 0.04, 0.06))

# ---------------------------------------------------------------- 房屋

## 房屋外壳。o: wall/trim/roof/roof_mat/floors/door/door_offset/enterable/rise
func house(group_name: String, center: Vector3, w: float, d: float, h: float, o: Dictionary) -> void:
	var wall_mat: String = o.get("wall", "plaster")
	var trim: String = o.get("trim", "wood_dark")
	var enterable: bool = o.get("enterable", false)
	var door_side: String = o.get("door", "s")
	var roof_kind: String = o.get("roof", "gable")
	var roof_mat: String = o.get("roof_mat", "roof_tile")
	var floors: int = o.get("floors", 1)
	var thick := 0.22
	var hw := w * 0.5 - thick * 0.5
	var hd := d * 0.5 - thick * 0.5
	var c := Vector3(center.x, 0.0, center.z)
	box(group_name, "wood_old" if enterable else "concrete_dark", c + Vector3(0, 0.03, 0),
		Vector3(w - 0.05, 0.06, d - 0.05))
	for f in range(floors):
		var y := float(f) * h
		var nw := c + Vector3(-hw, y, -hd)
		var ne := c + Vector3(hw, y, -hd)
		var se := c + Vector3(hw, y, hd)
		var sw := c + Vector3(-hw, y, hd)
		var ex := Vector3(thick * 0.5, 0, 0)
		var ez := Vector3(0, 0, thick * 0.5)
		var sides := {
			"n": [nw - ex, ne + ex],
			"e": [ne + ez, se - ez],
			"s": [se + ex, sw - ex],
			"w": [sw - ez, nw + ez],
		}
		for side: String in sides.keys():
			var a: Vector3 = sides[side][0]
			var b: Vector3 = sides[side][1]
			var ops: Array = []
			var length := a.distance_to(b)
			if f == 0 and side == door_side:
				ops.append({
					"t": length * 0.5 + float(o.get("door_offset", 0.0)), "w": 1.15,
					"y0": 0.0, "y1": 2.1, "kind": "door", "closed": not enterable,
				})
			else:
				var count := 1 if length < 6.2 else 2
				for i in range(count):
					var tt := length * (float(i) + 0.5) / float(count) + rng.randf_range(-0.25, 0.25)
					ops.append({
						"t": tt, "w": 1.1, "y0": 0.95, "y1": 2.0, "kind": "window",
						"boarded": rng.randf() < 0.45,
					})
			var dir := (b - a).normalized()
			wall(group_name, wall_mat, a, b, h, thick, ops, enterable, Vector3(dir.z, 0.0, -dir.x), trim)
		if f < floors - 1:
			box(group_name, "wood_dark", c + Vector3(0, y + h, 0), Vector3(w, 0.14, d))
	var top := float(floors) * h
	match roof_kind:
		"gable":
			gable_roof(group_name, roof_mat, wall_mat, c + Vector3(0, top, 0), w, d, float(o.get("rise", 1.5)))
		"flat":
			flat_roof(group_name, c + Vector3(0, top, 0), w, d)
		"collapsed":
			collapsed_roof(group_name, c + Vector3(0, top, 0), w, d)
	if bool(o.get("chimney", false)):
		box(group_name, "brick", c + Vector3(w * 0.28, top + 1.5, d * 0.18), Vector3(0.55, 1.9, 0.55))
	# 转角立柱与勒脚：打破纯方盒轮廓（仅外观，不参与碰撞；可进入的房屋不做勒脚以免挡门）
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			box(group_name, trim, c + Vector3(sx * (w * 0.5 - 0.03), top * 0.5, sz * (d * 0.5 - 0.03)),
				Vector3(0.22, top, 0.22))
	if not enterable:
		box(group_name, "concrete_dark", c + Vector3(0, 0.26, 0), Vector3(w + 0.16, 0.52, d + 0.16))
	if not enterable:
		collider(group_name, c + Vector3(0, top * 0.5, 0), Vector3(w, top, d))
	else:
		collider(group_name, c + Vector3(0, top + 0.1, 0), Vector3(w, 0.2, d))
		if floors > 1:
			collider(group_name, c + Vector3(0, h, 0), Vector3(w, 0.14, d))
		interior(group_name, c, w, d, h)

func gable_roof(group_name: String, roof_mat: String, wall_mat: String, base: Vector3,
		w: float, d: float, rise: float) -> void:
	var along_x := w >= d
	var bw := w if along_x else d
	var bd := d if along_x else w
	var rot := Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5)
	var xf := Transform3D(rot, base)
	var half := bd * 0.5
	var slope_len := sqrt(half * half + rise * rise)
	var ang := atan2(rise, half)
	var over := 0.4
	for side: float in [-1.0, 1.0]:
		var slope := Vector3(0.0, -sin(ang), side * cos(ang))
		var center := Vector3(0.0, rise * 0.5, side * half * 0.5) + slope * (over * 0.5) + Vector3(0, 0.08, 0)
		box_b(group_name, roof_mat, xf * Transform3D(Basis(Vector3.RIGHT, ang * side), center),
			Vector3(bw + 0.5, 0.14, slope_len + over))
		# 屋顶积雪（略小于屋面，露出屋檐）
		var snow_center := Vector3(0.0, rise * 0.5, side * half * 0.5) + slope * (over * 0.2) + Vector3(0, 0.20, 0)
		box_b(group_name, "snow", xf * Transform3D(Basis(Vector3.RIGHT, ang * side), snow_center),
			Vector3(bw + 0.2, 0.10, slope_len * 0.9))
		var x := side * bw * 0.5
		tri_out(group_name, wall_mat, xf * Vector3(x, 0.0, -half), xf * Vector3(x, 0.0, half),
			xf * Vector3(x, rise, 0.0), rot * Vector3(side, 0, 0))
	box_b(group_name, roof_mat, xf * T(Vector3(0, rise + 0.12, 0)), Vector3(bw + 0.6, 0.16, 0.22))

func flat_roof(group_name: String, base: Vector3, w: float, d: float) -> void:
	box(group_name, "concrete_dark", base + Vector3(0, 0.09, 0), Vector3(w + 0.25, 0.18, d + 0.25))
	box(group_name, "snow", base + Vector3(0, 0.23, 0), Vector3(w + 0.05, 0.10, d + 0.05))
	var p := 0.3
	box(group_name, "concrete", base + Vector3(0, 0.18 + p * 0.5, -d * 0.5), Vector3(w + 0.25, p, 0.2))
	box(group_name, "concrete", base + Vector3(0, 0.18 + p * 0.5, d * 0.5), Vector3(w + 0.25, p, 0.2))
	box(group_name, "concrete", base + Vector3(-w * 0.5, 0.18 + p * 0.5, 0), Vector3(0.2, p, d))
	box(group_name, "concrete", base + Vector3(w * 0.5, 0.18 + p * 0.5, 0), Vector3(0.2, p, d))

func collapsed_roof(group_name: String, base: Vector3, w: float, d: float) -> void:
	for i in range(4):
		var z := lerpf(-d * 0.4, d * 0.4, float(i) / 3.0)
		box_rot(group_name, "wood_dark", base + Vector3(0, 0.1, z),
			Vector3(w + 0.3, 0.12, 0.12), Basis(Vector3.BACK, rng.randf_range(-0.06, 0.06)))
	box_rot(group_name, "roof_slate", base + Vector3(-w * 0.22, 0.2, 0),
		Vector3(w * 0.55, 0.1, d + 0.3), Basis(Vector3.BACK, 0.16))
	rubble(group_name, base + Vector3(w * 0.15, -0.02, 0), w * 0.3, 14, ["concrete_dark", "wood_dark"])

## 屋内陈设（仅可进入的房屋）：苏式公寓陈设——墙毯、衣柜、餐桌、瓷砖炉灶
func interior(group_name: String, c: Vector3, w: float, d: float, _h: float) -> void:
	var tx := c.x + w * 0.5 - 1.2
	var tz := c.z + d * 0.5 - 1.0
	# 餐桌 + 桌布
	box(group_name, "wood_old", Vector3(tx, 0.76, tz), Vector3(1.3, 0.06, 0.8))
	box(group_name, "cloth", Vector3(tx, 0.795, tz), Vector3(1.36, 0.02, 0.86))
	for sx: float in [-0.55, 0.55]:
		for sz: float in [-0.3, 0.3]:
			box(group_name, "wood_dark", Vector3(tx + sx, 0.38, tz + sz), Vector3(0.07, 0.72, 0.07))
	# 绿色苏式衣柜
	box(group_name, "soviet_green", Vector3(c.x - w * 0.5 + 0.45, 0.95, c.z - d * 0.2), Vector3(0.45, 1.9, 1.15))
	box(group_name, "wood_dark", Vector3(c.x - w * 0.5 + 0.69, 0.95, c.z - d * 0.2), Vector3(0.02, 1.8, 0.02))
	# 地毯与墙毯
	box(group_name, "rug", Vector3(c.x, 0.075, c.z + d * 0.1), Vector3(2.2, 0.02, 1.5), 0.2)
	box(group_name, "rug", Vector3(c.x - w * 0.5 + 0.24, 1.5, c.z + d * 0.25), Vector3(0.02, 1.1, 1.6))
	# 瓷砖炉灶 + 烟囱
	box(group_name, "tile", Vector3(c.x + w * 0.5 - 0.55, 0.45, c.z - d * 0.5 + 0.55), Vector3(0.8, 0.9, 0.8))
	box(group_name, "metal_dark", Vector3(c.x + w * 0.5 - 0.55, 2.0, c.z - d * 0.5 + 0.45), Vector3(0.16, 2.2, 0.16))
	# 翻倒的箱子
	box_rot(group_name, "wood_old", Vector3(c.x - w * 0.2, 0.16, c.z + d * 0.3),
		Vector3(0.5, 0.5, 0.5), Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.5))

# ---------------------------------------------------------------- 道具

func rubble(group_name: String, center: Vector3, radius: float, count: int, mats: Array) -> void:
	for i in range(count):
		var ang := rng.randf() * TAU
		var dist := sqrt(rng.randf()) * radius
		var size := Vector3(rng.randf_range(0.12, 0.5), rng.randf_range(0.06, 0.25), rng.randf_range(0.12, 0.45))
		var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
		var pos := center + Vector3(cos(ang) * dist, size.y * 0.4, sin(ang) * dist)
		box_rot(group_name, String(mats[rng.randi() % mats.size()]), pos, size, basis)

func plank(group_name: String, center: Vector3, length: float, yaw: float) -> void:
	box_rot(group_name, "wood_old", center + Vector3(0, 0.03, 0), Vector3(length, 0.04, 0.16),
		Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.08, 0.08)))

func dead_tree(group_name: String, base: Vector3, height: float, radius: float) -> void:
	var top := base + Vector3(rng.randf_range(-0.25, 0.25), height, rng.randf_range(-0.25, 0.25))
	beam(group_name, "bark", base, top, radius, 7, radius * 0.35)
	var branches := 3 + rng.randi() % 3
	for i in range(branches):
		var u := rng.randf_range(0.35, 0.9)
		var from := base.lerp(top, u)
		var yaw := rng.randf() * TAU
		var tilt := rng.randf_range(0.6, 1.2)
		var dir := Vector3(cos(yaw) * sin(tilt), cos(tilt), sin(yaw) * sin(tilt))
		var length := rng.randf_range(0.9, 2.4) * (1.15 - u * 0.5)
		var to := from + dir * length
		beam(group_name, "bark", from, to, radius * 0.35 * (1.1 - u * 0.5), 5, radius * 0.12)
		if rng.randf() < 0.7:
			var dir2 := (dir + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.0, 0.5), rng.randf_range(-0.6, 0.6))).normalized()
			beam(group_name, "bark", to, to + dir2 * length * 0.6, radius * 0.12, 4, radius * 0.04)

func rock(group_name: String, center: Vector3, size: float) -> void:
	var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
	box_rot(group_name, "stone", center + Vector3(0, size * 0.3, 0),
		Vector3(size, size * rng.randf_range(0.5, 0.8), size * rng.randf_range(0.6, 1.0)), basis)
	box_rot(group_name, "stone", center + Vector3(size * 0.4, size * 0.15, size * 0.2),
		Vector3(size * 0.5, size * 0.4, size * 0.5), basis * Basis(Vector3.UP, 0.8))

## 断墙残垣：L 形或直墙
func ruin_wall(group_name: String, base: Vector3, length: float, height: float, yaw: float, mat: String) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), base)
	var seg := 4
	for i in range(seg):
		var hh := height * rng.randf_range(0.35, 1.0)
		var w := length / float(seg)
		box_b(group_name, mat, xf * T(Vector3(-length * 0.5 + w * (float(i) + 0.5), hh * 0.5, 0)),
			Vector3(w - 0.02, hh, 0.24))
	collider_b(group_name, xf * T(Vector3(0, height * 0.3, 0)), Vector3(length, height * 0.6, 0.24))
	rubble(group_name, base + Vector3(0, 0, 0.6), length * 0.45, 8, [mat, "concrete_dark"])

func power_pole(group_name: String, base: Vector3, with_light: bool = false) -> void:
	cyl(group_name, "wood_post", base, 0.11, 8.0, 7, 0.08)
	box(group_name, "wood_post", base + Vector3(0, 7.3, 0), Vector3(1.9, 0.1, 0.1))
	for sx: float in [-0.8, 0.0, 0.8]:
		cyl(group_name, "metal_dark", base + Vector3(sx, 7.35, 0), 0.035, 0.14, 5)
	if with_light:
		box(group_name, "metal_dark", base + Vector3(0.0, 5.6, 0.6), Vector3(0.06, 0.06, 1.2))
		box(group_name, "metal_dark", base + Vector3(0.0, 5.55, 1.15), Vector3(0.22, 0.1, 0.34))
		box("nightglow", "glow:glow_warm", base + Vector3(0.0, 5.48, 1.15), Vector3(0.18, 0.04, 0.28))

func wires(group_name: String, a: Vector3, b: Vector3, sag: float) -> void:
	for sx: float in [-0.8, 0.0, 0.8]:
		var off := Vector3(sx, 0, 0)
		var prev := a + off
		var steps := 6
		for i in range(1, steps + 1):
			var u := float(i) / float(steps)
			var p := a.lerp(b, u) + off - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
			beam(group_name, "rubber", prev, p, 0.02, 4)
			prev = p

## 废弃车辆残骸（纯装饰）
func wreck_car(group_name: String, center: Vector3, yaw: float, paint: String) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), center)
	box_b(group_name, paint, xf * T(Vector3(0, 0.58, 0)), Vector3(1.8, 0.55, 4.2))
	box_b(group_name, paint, xf * T(Vector3(0, 1.08, 0.3)), Vector3(1.6, 0.5, 2.0))
	box_b(group_name, "glass_dark", xf * T(Vector3(0, 1.10, -0.72)), Vector3(1.5, 0.36, 0.04))
	box_b(group_name, "glass_dark", xf * T(Vector3(0, 1.10, 1.32)), Vector3(1.5, 0.36, 0.04))
	for sx: float in [-0.82, 0.82]:
		box_b(group_name, "glass_dark", xf * T(Vector3(sx, 1.10, 0.3)), Vector3(0.04, 0.36, 1.7))
	box_b(group_name, "metal_dark", xf * T(Vector3(0, 0.38, -2.12)), Vector3(1.7, 0.16, 0.08))
	box_b(group_name, "metal_dark", xf * T(Vector3(0, 0.38, 2.12)), Vector3(1.7, 0.16, 0.08))
	var wheel_basis := Basis(Quaternion(Vector3.UP, Vector3.RIGHT))
	for sx: float in [-0.9, 0.9]:
		for sz: float in [-1.35, 1.35]:
			if rng.randf() < 0.25:
				continue
			cyl(group_name, "rubber", xf * Vector3(sx - 0.12, 0.34, sz), 0.34, 0.24, 10, -1.0,
				xf.basis * wheel_basis)
	# 掀开的引擎盖
	box_b(group_name, paint, xf * Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0, 1.18, -1.55)),
		Vector3(1.6, 0.05, 1.1))
	box_b(group_name, "metal_dark", xf * T(Vector3(0, 0.72, -1.6)), Vector3(1.4, 0.3, 1.0))

func fence_run(group_name: String, a: Vector3, b: Vector3, missing: float = 0.2) -> void:
	var d := b - a
	var length := d.length()
	var dir := d / length
	var yaw := atan2(-dir.z, dir.x)
	var count := maxi(1, int(length / 2.2))
	var step := length / float(count)
	for i in range(count + 1):
		var p := a + dir * (step * float(i))
		var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.08, 0.08))
		box_rot(group_name, "wood_post", p + Vector3(0, 0.55, 0), Vector3(0.12, 1.1, 0.12), Basis(Vector3.UP, yaw) * lean)
		if i < count and rng.randf() > missing:
			var mid := p + dir * (step * 0.5)
			var tilt := rng.randf_range(-0.06, 0.06)
			box_rot(group_name, "wood_old", mid + Vector3(0, 0.85, 0), Vector3(step, 0.09, 0.04), Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt))
			box_rot(group_name, "wood_old", mid + Vector3(0, 0.45, 0), Vector3(step, 0.09, 0.04), Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt * 0.5))

func sandbags(group_name: String, a: Vector3, b: Vector3, rows: int = 3) -> void:
	var d := b - a
	var length := d.length()
	var dir := d / length
	var yaw := atan2(-dir.z, dir.x)
	var per_row := maxi(1, int(length / 0.62))
	var step := length / float(per_row)
	for r in range(rows):
		var shift := (step * 0.5) if r % 2 == 1 else 0.0
		for i in range(per_row):
			var p := a + dir * (step * (float(i) + 0.5) + shift)
			if p.distance_to(a) > length + 0.1:
				continue
			box_rot(group_name, "sandbag", p + Vector3(0, 0.11 + 0.21 * float(r), 0),
				Vector3(step * 0.96, 0.22, 0.34), Basis(Vector3.UP, yaw + rng.randf_range(-0.06, 0.06)))
	collider(group_name, (a + b) * 0.5 + Vector3(0, 0.11 * float(rows), 0),
		Vector3(length, 0.22 * float(rows), 0.36), yaw)

func barrel(group_name: String, base: Vector3, mat: String = "rust", lying: bool = false) -> void:
	if lying:
		cyl(group_name, mat, base + Vector3(-0.45, 0.29, 0), 0.29, 0.9, 10, -1.0,
			Basis(Quaternion(Vector3.UP, Vector3.RIGHT)))
	else:
		cyl(group_name, mat, base, 0.29, 0.9, 10)
		cyl(group_name, "metal_dark", base + Vector3(0, 0.28, 0), 0.30, 0.03, 10)
		cyl(group_name, "metal_dark", base + Vector3(0, 0.58, 0), 0.30, 0.03, 10)

func tire_stack(group_name: String, base: Vector3, count: int) -> void:
	for i in range(count):
		cyl(group_name, "rubber", base + Vector3(rng.randf_range(-0.05, 0.05), 0.12 + 0.22 * float(i),
			rng.randf_range(-0.05, 0.05)), 0.36, 0.2, 10)

func jersey_barrier(group_name: String, center: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), center)
	box_b(group_name, "concrete", xf * T(Vector3(0, 0.2, 0)), Vector3(2.4, 0.4, 0.6))
	box_b(group_name, "concrete", xf * T(Vector3(0, 0.6, 0)), Vector3(2.4, 0.45, 0.3))
	collider_b(group_name, xf * T(Vector3(0, 0.4, 0)), Vector3(2.4, 0.8, 0.5))

func road_sign(group_name: String, base: Vector3, yaw: float, board_mat: String = "hazard") -> void:
	cyl(group_name, "metal_dark", base, 0.04, 2.3, 6)
	var xf := Transform3D(Basis(Vector3.UP, yaw), base)
	box_b(group_name, board_mat, xf * T(Vector3(0, 2.0, 0.05)), Vector3(0.8, 0.8, 0.04))
	box_b(group_name, "metal_dark", xf * T(Vector3(0, 2.0, 0.03)), Vector3(0.9, 0.9, 0.03))

## 远景山丘与废墟天际线
func hill(group_name: String, center: Vector3, radius: float, height: float) -> void:
	var top_r := radius * rng.randf_range(0.08, 0.22)
	var basis := Basis(Vector3.UP, rng.randf() * TAU)
	cyl(group_name, "#2a2f33", center + Vector3(0, -2.0, 0), radius, height, 9, top_r, basis)
	# 山顶积雪（沿山体坡度放大 3%，避免与山体共面）
	var snow_r := lerpf(radius, top_r, 0.62) * 1.03
	cyl(group_name, "snow", center + Vector3(0, -2.0 + height * 0.62, 0), snow_r, height * 0.40, 9, top_r * 1.06, basis)

func skyline(group_name: String, base: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), base)
	var x := -14.0
	while x < 14.0:
		var w := rng.randf_range(3.0, 7.0)
		var h := rng.randf_range(8.0, 34.0)
		box_b(group_name, "#1f2224", xf * T(Vector3(x + w * 0.5, h * 0.5, rng.randf_range(-2.0, 2.0))),
			Vector3(w, h, rng.randf_range(3.0, 6.0)))
		x += w + rng.randf_range(0.5, 4.0)

# ---------------------------------------------------------------- 第 7 周新增构件

## 松树：树干 + 多层锥形树冠，枝叶上压着残雪
func pine_tree(group_name: String, base: Vector3, height: float) -> void:
	var trunk_h := height * 0.26
	cyl(group_name, "bark", base, height * 0.045, trunk_h + 0.5, 6, height * 0.03)
	var layers := 4
	var y := base.y + trunk_h
	var seg := (height - trunk_h) / float(layers)
	for i in range(layers):
		var u := float(i) / float(layers)
		var radius := lerpf(height * 0.27, height * 0.09, u)
		var yaw := rng.randf() * TAU
		cyl(group_name, "pine", Vector3(base.x, y, base.z), radius, seg * 1.75, 7, 0.0, Basis(Vector3.UP, yaw))
		cyl(group_name, "snow", Vector3(base.x, y + seg * 0.78, base.z), radius * 0.52, seg * 0.82, 7, 0.0,
			Basis(Vector3.UP, yaw + 0.4))
		y += seg * 0.70

## 尖桩栅栏（苏联乡间别墅样式），missing 为缺桩概率
func picket_fence(group_name: String, a: Vector3, b: Vector3, missing: float = 0.2) -> void:
	var d := b - a
	var length := d.length()
	var dir := d / length
	var yaw := atan2(-dir.z, dir.x)
	var count := maxi(1, int(length / 0.34))
	var step := length / float(count)
	for i in range(count + 1):
		if rng.randf() < missing:
			continue
		var p := a + dir * (step * float(i))
		var h := rng.randf_range(0.95, 1.15)
		var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06))
		box_rot(group_name, "wood_old", p + Vector3(0, h * 0.5, 0), Vector3(0.15, h, 0.035),
			Basis(Vector3.UP, yaw) * lean)
	for k: float in [0.35, 0.75]:
		box_rot(group_name, "wood_old", (a + b) * 0.5 + Vector3(0, k, 0), Vector3(length, 0.07, 0.05),
			Basis(Vector3.UP, yaw))

## 公交站：混凝土顶棚 + 侧墙 + 长椅
func bus_stop(group_name: String, c: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	box_b(group_name, "concrete", xf * T(Vector3(0, 2.45, 0)), Vector3(4.2, 0.16, 2.0))
	box_b(group_name, "snow", xf * T(Vector3(0, 2.58, 0)), Vector3(4.0, 0.10, 1.8))
	box_b(group_name, "concrete", xf * T(Vector3(-2.0, 1.2, 0)), Vector3(0.16, 2.4, 2.0))
	box_b(group_name, "concrete", xf * T(Vector3(0, 1.2, -0.95)), Vector3(4.0, 2.4, 0.14))
	box_b(group_name, "wood_old", xf * T(Vector3(0, 0.45, -0.55)), Vector3(3.2, 0.07, 0.42))
	for sx: float in [-1.4, 1.4]:
		box_b(group_name, "metal_dark", xf * T(Vector3(sx, 0.22, -0.55)), Vector3(0.07, 0.44, 0.36))
	collider_b(group_name, xf * T(Vector3(-2.0, 1.2, 0)), Vector3(0.16, 2.4, 2.0))
	collider_b(group_name, xf * T(Vector3(0, 1.2, -0.95)), Vector3(4.0, 2.4, 0.14))

## 面板楼（赫鲁晓夫卡）：窗格、入口雨棚、屋顶积雪
func panel_block(group_name: String, c: Vector3, w: float, d: float, floors: int, yaw: float = 0.0,
		collide: bool = true) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	var fh := 2.9
	var h := float(floors) * fh
	var cols := maxi(2, int(w / 2.6))
	# 主体 + 勒脚 + 楼层腰线 + 檐口 + 屋顶积雪（打破纯方盒轮廓）
	box_b(group_name, "panel", xf * T(Vector3(0, h * 0.5, 0)), Vector3(w, h, d))
	box_b(group_name, "concrete_dark", xf * T(Vector3(0, 0.32, 0)), Vector3(w + 0.24, 0.64, d + 0.24))
	for f in range(1, floors):
		box_b(group_name, "concrete_dark", xf * T(Vector3(0, float(f) * fh, 0)), Vector3(w + 0.16, 0.16, d + 0.16))
	box_b(group_name, "concrete", xf * T(Vector3(0, h + 0.16, 0)), Vector3(w + 0.36, 0.32, d + 0.36))
	box_b(group_name, "snow", xf * T(Vector3(0, h + 0.38, 0)), Vector3(w + 0.20, 0.14, d + 0.20))
	# 屋顶杂物：楼梯间、通风井、天线
	box_b(group_name, "concrete_dark", xf * T(Vector3(w * 0.18, h + 0.95, 0)), Vector3(w * 0.28, 1.3, d * 0.42))
	box_b(group_name, "snow", xf * T(Vector3(w * 0.18, h + 1.66, 0)), Vector3(w * 0.26, 0.12, d * 0.40))
	box_b(group_name, "metal_dark", xf * T(Vector3(-w * 0.28, h + 0.62, d * 0.12)), Vector3(1.1, 0.5, 0.9))
	cyl(group_name, "metal_dark", xf * Vector3(-w * 0.28, h + 0.5, -d * 0.14), 0.05, 3.2, 6)
	# 竖向壁柱（两个长立面）
	for i in range(cols + 1):
		var px := -w * 0.5 + w * float(i) / float(cols)
		for sz: float in [-1.0, 1.0]:
			box_b(group_name, "concrete", xf * T(Vector3(px, h * 0.5 + 0.3, sz * (d * 0.5 + 0.05))),
				Vector3(0.24, h - 0.6, 0.14))
	# 窗：窗洞 + 窗框 + 窗台积雪 + 封板 / 阳台
	for f in range(floors):
		for i in range(cols):
			var x := -w * 0.5 + w * (float(i) + 0.5) / float(cols)
			for sz: float in [-1.0, 1.0]:
				var z := sz * (d * 0.5 + 0.02)
				var y := float(f) * fh + 1.6
				var boarded := rng.randf() < 0.35
				box_b(group_name, "wood_dark" if boarded else "glass_dark",
					xf * T(Vector3(x, y, z)), Vector3(1.3, 1.2, 0.06))
				box_b(group_name, "paint_white", xf * T(Vector3(x, y + 0.64, z + sz * 0.02)),
					Vector3(1.46, 0.10, 0.10))
				box_b(group_name, "paint_white", xf * T(Vector3(x - 0.69, y, z + sz * 0.02)),
					Vector3(0.10, 1.28, 0.10))
				box_b(group_name, "paint_white", xf * T(Vector3(x + 0.69, y, z + sz * 0.02)),
					Vector3(0.10, 1.28, 0.10))
				box_b(group_name, "concrete_dark", xf * T(Vector3(x, y - 0.66, z + sz * 0.08)),
					Vector3(1.56, 0.10, 0.22))
				if rng.randf() < 0.5:
					box_b(group_name, "snow", xf * T(Vector3(x, y - 0.58, z + sz * 0.09)),
						Vector3(1.40, 0.06, 0.18))
				if boarded:
					for k in range(2):
						box_b(group_name, "wood_old",
							xf * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)),
								Vector3(x, y - 0.22 + float(k) * 0.44, z + sz * 0.06)),
							Vector3(1.42, 0.16, 0.05))
				elif f > 0 and rng.randf() < 0.28:
					var wall_xf := xf * Transform3D(Basis(Vector3.UP, 0.0 if sz > 0.0 else PI),
						Vector3(x, 0.0, sz * d * 0.5))
					balcony(group_name, wall_xf, float(f) * fh + 0.1)
	# 落水管
	for sx: float in [-1.0, 1.0]:
		cyl(group_name, "metal_dark", xf * Vector3(sx * (w * 0.5 + 0.08), 0.3, d * 0.5 + 0.08), 0.07, h - 0.3, 6)
	# 入口雨棚、台阶、门与立柱
	box_b(group_name, "concrete_dark", xf * T(Vector3(0, 2.5, d * 0.5 + 0.8)), Vector3(2.6, 0.14, 1.6))
	box_b(group_name, "snow", xf * T(Vector3(0, 2.62, d * 0.5 + 0.8)), Vector3(2.4, 0.10, 1.4))
	box_b(group_name, "wood_dark", xf * T(Vector3(0, 1.05, d * 0.5 + 0.03)), Vector3(1.2, 2.1, 0.06))
	box_b(group_name, "concrete", xf * T(Vector3(0, 0.12, d * 0.5 + 0.9)), Vector3(2.2, 0.24, 1.4))
	for sx: float in [-1.0, 1.0]:
		cyl(group_name, "metal_dark", xf * Vector3(sx * 1.15, 0.2, d * 0.5 + 1.5), 0.05, 2.3, 6)
	if collide:
		collider_b(group_name, xf * T(Vector3(0, h * 0.5, 0)), Vector3(w, h, d))

## 阳台：xf 为墙面位置（局部 +Z 朝外）
func balcony(group_name: String, xf: Transform3D, y: float) -> void:
	box_b(group_name, "concrete", xf * T(Vector3(0, y, 0.5)), Vector3(2.4, 0.12, 1.0))
	box_b(group_name, "paint_white", xf * T(Vector3(0, y + 0.55, 0.98)), Vector3(2.4, 0.9, 0.05))
	for sx: float in [-1.17, 1.17]:
		box_b(group_name, "paint_white", xf * T(Vector3(sx, y + 0.55, 0.5)), Vector3(0.05, 0.9, 1.0))
	box_b(group_name, "snow", xf * T(Vector3(0, y + 0.1, 0.5)), Vector3(2.2, 0.08, 0.8))

## 雷达天线（远景地标）：抛物面 + 支架
func radar_dish(group_name: String, c: Vector3, radius: float, yaw: float, tilt: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	beam(group_name, "metal_dark", c, c + Vector3(0, radius * 1.4, 0), radius * 0.12, 6)
	var basis := xf.basis * Basis(Vector3.RIGHT, tilt)
	cyl(group_name, "paint_white", c + Vector3(0, radius * 1.4, 0), radius * 0.18, radius * 0.42, 10, radius, basis)
	cyl(group_name, "metal_dark", c + Vector3(0, radius * 1.4, 0), radius * 0.05, radius * 0.9, 5, 0.0, basis)

## 路边雪堆
func snow_bank(group_name: String, a: Vector3, b: Vector3, width: float = 0.9) -> void:
	var d := b - a
	var length := d.length()
	var count := maxi(1, int(length / 2.4))
	var step := length / float(count)
	var yaw := atan2(-d.z, d.x)
	for i in range(count):
		var p := a + d / length * (step * (float(i) + 0.5))
		var w := width * rng.randf_range(0.7, 1.3)
		box_rot(group_name, "snow", p + Vector3(0, 0.08, 0),
			Vector3(step * 1.05, rng.randf_range(0.16, 0.34), w), Basis(Vector3.UP, yaw + rng.randf_range(-0.1, 0.1)))
