extends RefCounted

## 第 7 周低模网格工具（MISERY 式折面低模）。
## 全部按真实尺寸生成平直着色的多面体：每个面独立法线、不共享顶点，
## 配合统一像素着色器的三平面投影，得到"粗粝折面 + 像素贴图"的统一质感。
## 网格按参数缓存，避免同类部件重复生成。

static var _cache: Dictionary = {}

static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

## 三角形：按 outward 方向修正绕序（Godot 正面为顺时针），法线取朝外一侧
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 0.0000000001:
		return
	n = n.normalized()
	var face_n := -n
	if n.dot(outward) > 0.0:
		var tmp := b
		b = c
		c = tmp
		face_n = n
	st.set_normal(face_n)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
	_tri(st, a, b, c, outward)
	_tri(st, a, c, d, outward)

## 四棱台：底面 (bx,bz)、顶面 (tx,tz)，顶面可水平偏移 shift；y 从 y0 到 y0+height
static func frustum(bottom: Vector2, top: Vector2, height: float, y0: float = 0.0,
		shift: Vector2 = Vector2.ZERO) -> ArrayMesh:
	var key := "f|%.3f|%.3f|%.3f|%.3f|%.3f|%.3f|%.3f|%.3f" % [
		bottom.x, bottom.y, top.x, top.y, height, y0, shift.x, shift.y]
	if _cache.has(key):
		return _cache[key]
	var st := _begin()
	var hb := Vector3(bottom.x * 0.5, y0, bottom.y * 0.5)
	var ht := Vector3(top.x * 0.5, y0 + height, top.y * 0.5)
	var o := Vector3(shift.x, 0.0, shift.y)
	var b: Array[Vector3] = [
		Vector3(-hb.x, y0, -hb.z), Vector3(hb.x, y0, -hb.z),
		Vector3(hb.x, y0, hb.z), Vector3(-hb.x, y0, hb.z)]
	var t: Array[Vector3] = [
		Vector3(-ht.x, y0 + height, -ht.z) + o, Vector3(ht.x, y0 + height, -ht.z) + o,
		Vector3(ht.x, y0 + height, ht.z) + o, Vector3(-ht.x, y0 + height, ht.z) + o]
	var center := Vector3(0.0, y0 + height * 0.5, 0.0) + o * 0.5
	_quad(st, b[0], b[1], b[2], b[3], Vector3.DOWN)
	_quad(st, t[0], t[1], t[2], t[3], Vector3.UP)
	for i in range(4):
		var j := (i + 1) % 4
		var mid := (b[i] + b[j] + t[i] + t[j]) * 0.25
		_quad(st, b[i], b[j], t[j], t[i], mid - center)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh

## 放样体：沿 Y 轴串联若干椭圆截面，生成平直着色的折面低模（躯干、四肢、头、帽、背包）。
## sections 每项为 Vector4(rx, rz, y, oz)：椭圆半径（左右 / 前后）、所在高度、前后偏移（负值朝前）。
## 截面按高度递增或递减排列均可；相邻截面用平面四边形连接，首尾可封口。
static func loft(sections: Array, sides: int = 8, caps: bool = true) -> ArrayMesh:
	var key := "l|%d|%s|" % [sides, str(caps)]
	for i in range(sections.size()):
		var sv: Vector4 = sections[i]
		key += "%.3f,%.3f,%.3f,%.3f;" % [sv.x, sv.y, sv.z, sv.w]
	if _cache.has(key):
		return _cache[key]
	var st := _begin()
	var rings: Array = []
	for i in range(sections.size()):
		var sec: Vector4 = sections[i]
		var ring: Array[Vector3] = []
		for k in range(sides):
			var a := TAU * (float(k) + 0.5) / float(sides)
			ring.append(Vector3(cos(a) * sec.x, sec.z, sin(a) * sec.y + sec.w))
		rings.append(ring)
	for r in range(sections.size() - 1):
		var ra: Array = rings[r]
		var rb: Array = rings[r + 1]
		var sa: Vector4 = sections[r]
		var sb: Vector4 = sections[r + 1]
		var center := Vector3(0.0, (sa.z + sb.z) * 0.5, (sa.w + sb.w) * 0.5)
		for k in range(sides):
			var k2 := (k + 1) % sides
			var pa: Vector3 = ra[k]
			var pb: Vector3 = ra[k2]
			var pc: Vector3 = rb[k2]
			var pd: Vector3 = rb[k]
			_quad(st, pa, pb, pc, pd, (pa + pb + pc + pd) * 0.25 - center)
	if caps and sections.size() >= 2:
		var first: Vector4 = sections[0]
		var second: Vector4 = sections[1]
		var last: Vector4 = sections[sections.size() - 1]
		var prev: Vector4 = sections[sections.size() - 2]
		_cap(st, rings[0], Vector3(0.0, first.z, first.w), -1.0 if first.z < second.z else 1.0)
		_cap(st, rings[rings.size() - 1], Vector3(0.0, last.z, last.w),
			1.0 if last.z > prev.z else -1.0)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh

static func _cap(st: SurfaceTool, ring: Array, center: Vector3, dir: float) -> void:
	var out := Vector3(0.0, dir, 0.0)
	for k in range(ring.size()):
		var k2 := (k + 1) % ring.size()
		var pa: Vector3 = ring[k]
		var pb: Vector3 = ring[k2]
		_tri(st, center, pa, pb, out)

## 斜切四角，顶底各收一道倒角。极细的条材保留平面，避免退化三角形。
static func box(size: Vector3) -> ArrayMesh:
	var h := size * 0.5
	var r := minf(0.038, minf(h.x, h.z) * 0.19)
	var bevel := minf(r * 0.48, h.y * 0.22)
	if bevel < 0.0015:
		return frustum(Vector2(size.x, size.z), Vector2(size.x, size.z), size.y, -h.y)
	var key := "edge|" + str(size)
	if _cache.has(key):
		return _cache[key]
	var st := _begin()
	var prev: Array[Vector3] = []
	for layer in range(4):
		var inset := bevel if layer == 0 or layer == 3 else 0.0
		var y := (h.y - bevel + inset) * (-1.0 if layer < 2 else 1.0)
		var ring: Array[Vector3] = []
		for s: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var x_side := Vector3(s.x * (h.x - inset), y, s.y * (h.z - r))
			var z_side := Vector3(s.x * (h.x - r), y, s.y * (h.z - inset))
			if s.x * s.y > 0:
				ring.append(x_side)
				ring.append(z_side)
			else:
				ring.append(z_side)
				ring.append(x_side)
		if layer > 0:
			for i in range(8):
				var j := (i + 1) % 8
				_quad(st, prev[i], prev[j], ring[j], ring[i], prev[i] + ring[j])
		if layer == 0 or layer == 3:
			_cap(st, ring, Vector3(0,y,0), signf(y))
		prev = ring
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh

## 多棱柱 / 棱台：sides 边，底半径 rb、顶半径 rt，squash 可压扁成椭圆截面
static func prism(rb: float, rt: float, height: float, sides: int = 8, y0: float = 0.0,
		squash: Vector2 = Vector2.ONE, caps: bool = true) -> ArrayMesh:
	var key := "p|%.3f|%.3f|%.3f|%d|%.3f|%.3f|%.3f|%s" % [
		rb, rt, height, sides, y0, squash.x, squash.y, str(caps)]
	if _cache.has(key):
		return _cache[key]
	var st := _begin()
	var ring_b: Array[Vector3] = []
	var ring_t: Array[Vector3] = []
	for i in range(sides):
		var a := TAU * float(i) / float(sides)
		var dir := Vector3(cos(a) * squash.x, 0.0, sin(a) * squash.y)
		ring_b.append(dir * rb + Vector3(0.0, y0, 0.0))
		ring_t.append(dir * rt + Vector3(0.0, y0 + height, 0.0))
	var center := Vector3(0.0, y0 + height * 0.5, 0.0)
	for i in range(sides):
		var j := (i + 1) % sides
		var mid := (ring_b[i] + ring_b[j] + ring_t[i] + ring_t[j]) * 0.25
		_quad(st, ring_b[i], ring_b[j], ring_t[j], ring_t[i], mid - center)
	if caps:
		var cb := Vector3(0.0, y0, 0.0)
		var ct := Vector3(0.0, y0 + height, 0.0)
		for i in range(sides):
			var j := (i + 1) % sides
			_tri(st, cb, ring_b[i], ring_b[j], Vector3.DOWN)
			_tri(st, ct, ring_t[i], ring_t[j], Vector3.UP)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh

## 低模椭球：rings 圈、segs 段，中心在原点
static func blob(radius: Vector3, rings: int = 5, segs: int = 8) -> ArrayMesh:
	var key := "b|%.3f|%.3f|%.3f|%d|%d" % [radius.x, radius.y, radius.z, rings, segs]
	if _cache.has(key):
		return _cache[key]
	var st := _begin()
	var rows: Array = []
	for r in range(rings + 1):
		var phi := PI * float(r) / float(rings)
		var row: Array[Vector3] = []
		for s in range(segs):
			var th := TAU * float(s) / float(segs)
			row.append(Vector3(sin(phi) * cos(th) * radius.x, cos(phi) * radius.y,
				sin(phi) * sin(th) * radius.z))
		rows.append(row)
	for r in range(rings):
		var row_a: Array = rows[r]
		var row_b: Array = rows[r + 1]
		for s in range(segs):
			var s2 := (s + 1) % segs
			var a: Vector3 = row_a[s]
			var b: Vector3 = row_a[s2]
			var c: Vector3 = row_b[s2]
			var d: Vector3 = row_b[s]
			var mid := (a + b + c + d) * 0.25
			if r == 0:
				_tri(st, a, c, d, mid)
			elif r == rings - 1:
				_tri(st, a, b, d, mid)
			else:
				_quad(st, a, b, c, d, mid)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh
