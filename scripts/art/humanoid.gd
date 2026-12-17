extends Node3D

## 第 7 周：程序化折面低模人形（MISERY 式 PS1 低模 + 像素贴图 + 装备细节）。
## 躯干 / 四肢 / 头 / 帽 / 背包用多截面放样体（有机的收分与鼓出），关节与五官用低模椭球，
## 手指与靴底用多棱柱——身上不使用纯方块。
## 关节层级（髋/脊柱/颈/肩/肘/腿/膝）+ 正弦步态 + 状态动作（攻击/受击/死亡/特殊）。
## 审核角色为幸存者及三类感染者，关节由节点层级驱动。

const BASE := {
	"height": 1.0,        # 身高系数
	"bulk": 1.0,          # 躯干粗细
	"limb": 1.0,          # 四肢粗细
	"arm_len": 1.0,       # 手臂长度
	"head": 1.0,          # 头部大小
	"hunch": 0.0,         # 驼背（弧度）
	"arm_raise": 0.0,     # 手臂前伸角度（丧尸）
	"limp": 0.0,          # 跛行程度
	"head_tilt": 0.0,     # 歪头
	"crouch": 0.0,        # 屈膝下蹲
	"skin": Color(0.62, 0.50, 0.42),
	"shirt": Color(0.34, 0.36, 0.27),
	"pants": Color(0.20, 0.21, 0.23),
	"shoes": Color(0.13, 0.11, 0.09),
	"hair": Color(0.14, 0.11, 0.09),
	"gear": Color(0.26, 0.25, 0.19),
	"vest_color": Color(0.30, 0.32, 0.22),
	"eyes": Color(0, 0, 0, 0),   # 发光眼睛（丧尸），alpha 为 0 表示没有
	"backpack": false,
	"pack": false,
	"hat": false,
	"hat_kind": "none",   # none / ushanka / cap / hood / helmet / bald
	"mask": false,        # 防毒面具
	"vest": false,        # 战术背心
	"gloves": false,
	"gun": false,
	"rifle": false,       # 背后斜挎步枪
	"wounds": false,
	"belly": false,
	"armor": false,
	"jaw": false,
	"style": "survivor",  # survivor / zombie
}

## 外观预设
const LOOKS := {
	"survivor": {
		"style": "survivor", "pack": true, "hat_kind": "bald", "mask": true, "vest": true,
		"gloves": true, "gun": false, "rifle": false, "limb": 1.16, "bulk": 1.05, "shirt_tex":"jacket",
		"shirt": Color("1a273b"), "pants": Color("352f39"), "vest_color":Color("747774"), "gear":Color("535750"),
	},
	"crawler":{"style":"zombie","hat_kind":"bald","limb":.88,"wounds":true,"arm_len":1.05,"shirt":Color("67654e"),"pants":Color("454437"),"skin":Color("928476")},
	"walker": {
		"style": "zombie", "hunch": 0.30, "arm_raise": 1.15, "limp": 0.45, "head_tilt": 0.22,
		"skin": Color(.59,.55,.51), "shirt": Color(0.40, 0.37, 0.32),
		"pants": Color(0.24, 0.25, 0.28), "eyes": Color(0.85, 0.80, 0.35, 1), "wounds": true,
		"hat_kind": "bald",
	},
	"runner": {
		"style": "zombie", "hunch": 0.50, "arm_raise": 0.35, "limp": 0.1, "head_tilt": -0.1,
		"limb": 0.85, "bulk": 0.85,
		"skin": Color(0.50, 0.42, 0.38), "shirt": Color(0.52, 0.16, 0.14),
		"pants": Color(0.18, 0.18, 0.20), "eyes": Color(1.0, 0.45, 0.15, 1), "wounds": true,
		"hat_kind": "bald",
	},

}

var cfg: Dictionary = {}
var joints: Dictionary = {}
var parts: Array[MeshInstance3D] = []

var phase := 0.0
var move_speed := 0.0
## 自动从父节点（CharacterBody3D）读取水平速度
var auto_velocity := true
var style := "survivor"
var state := "idle"
var state_time := 0.0
## 瞄准权重与俯仰（玩家第三人称 / 同伴）
var aim_weight := 0.0
var aim_pitch := 0.0
var flash_value := 0.0
var dead_dir := 1.0

var _time := 0.0
var _seed := 0.0
var _hips_y := 0.94
var _hunch := 0.0
var _arm_raise := 0.0
var _limp := 0.0
var _head_tilt := 0.0
var _crouch := 0.0
var _flash_applied := false

func setup(config: Dictionary = {}) -> void:
	cfg = BASE.duplicate(true)
	for key in config.keys():
		cfg[key] = config[key]
	style = String(cfg["style"])
	_hunch = float(cfg["hunch"])
	_arm_raise = float(cfg["arm_raise"])
	_limp = float(cfg["limp"])
	_head_tilt = float(cfg["head_tilt"])
	_crouch = float(cfg["crouch"])
	_seed = randf() * 100.0
	_time = randf() * 10.0
	_build()

## 按预设名称创建人形
static func create(look: String, extra: Dictionary = {}) -> Node3D:
	var script: GDScript = load("res://scripts/art/humanoid.gd")
	var node: Node3D = script.new()
	var config: Dictionary = {}
	if LOOKS.has(look):
		config = LOOKS[look].duplicate(true)
	for key in extra.keys():
		config[key] = extra[key]
	config["look"] = look
	node.call("setup", config)
	return node

func _tint(col: Color) -> Color:
	# 角色底色整体提亮（配合统一着色器的贴图增益），保证在雪地与阴天下仍能看清造型
	var k := randf_range(1.19, 1.27)
	return Color(clampf(col.r * k, 0.0, 1.0), clampf(col.g * k, 0.0, 1.0), clampf(col.b * k, 0.0, 1.0))

## 折面低模部件：网格按真实尺寸生成（保证像素贴图纹素密度一致），平直着色。
## 角色身上不使用纯方块：躯干与四肢用椭圆截面棱台，关节与头用低模椭球。
func _mesh(parent: Node3D, mesh: Mesh, offset: Vector3, col: Color, tex: String = "cloth",
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	mi.rotation = rot
	mi.material_override = ArtKit.char_mat(col, 0.85, 0.46, tex)
	parent.add_child(mi)
	parts.append(mi)
	return mi

func _box(parent: Node3D, size: Vector3, offset: Vector3, col: Color, tex: String = "cloth",
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _mesh(parent, ArtKit.box_mesh(size), offset, col, tex, rot)

## 棱台：底面 / 顶面尺寸不同，用于口袋、弹袋、枪身等有收分的小部件
func _frustum(parent: Node3D, bottom: Vector2, top: Vector2, height: float, offset: Vector3, col: Color,
		tex: String = "cloth", rot: Vector3 = Vector3.ZERO, y0: float = 0.0) -> MeshInstance3D:
	return _mesh(parent, ArtKit.frustum_mesh(bottom, top, height, y0), offset, col, tex, rot)

## 多棱柱 / 棱台：squash 压扁成椭圆截面，用于躯干、四肢、滤毒罐、铺盖卷
func _prism(parent: Node3D, rb: float, rt: float, height: float, sides: int, offset: Vector3, col: Color,
		tex: String = "cloth", rot: Vector3 = Vector3.ZERO, y0: float = 0.0,
		squash: Vector2 = Vector2.ONE) -> MeshInstance3D:
	return _mesh(parent, ArtKit.prism_mesh(rb, rt, height, sides, y0, squash), offset, col, tex, rot)

## 低模椭球：头、下巴、肩、肘、膝、手、靴头、兜帽、毛帽
func _blob(parent: Node3D, radius: Vector3, offset: Vector3, col: Color, tex: String = "cloth",
		rot: Vector3 = Vector3.ZERO, rings: int = 6, segs: int = 10) -> MeshInstance3D:
	return _mesh(parent, ArtKit.blob_mesh(radius, rings, segs), offset, col, tex, rot)

## 放样体：sections 每项 Vector4(rx, rz, y, oz)，用于躯干 / 四肢 / 头 / 帽 / 背包等有机形体
func _loft(parent: Node3D, sections: Array, sides: int, offset: Vector3, col: Color,
		tex: String = "cloth", rot: Vector3 = Vector3.ZERO, caps: bool = true) -> MeshInstance3D:
	var form:=ArtKit.loft_mesh(sections,sides,caps)
	if tex in ["jacket","pants","cloth","rags","knit"] and parent.name not in ["arm_l","arm_r"]:
		form=_fabric_form(form)
	return _mesh(parent, form, offset, col, tex, rot)

# 法线按共享位置和原始面夹角加权，分离端盖和深褶硬边。
static var _cached_fabric:Dictionary={}
func _fabric_form(form:ArrayMesh,side:=0.)->ArrayMesh:
	var key:=str(form.get_instance_id())+"_"+str(side)
	if _cached_fabric.has(key):
		return _cached_fabric[key]
	var data:=form.surface_get_arrays(0)
	var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var nn:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var groups:Dictionary={}
	for i in verts.size():
		var v:=verts[i]
		if side!=0.:
			var shoulder:=smoothstep(-.105,.063,v.y)
			v.y-=side*v.x*(.26*shoulder+.19*(1.-smoothstep(-.20,-.14,v.y)))
			v.x-=side*.055*shoulder
			verts[i]=v
		if i%3==2:
			var norm:=(verts[i]-verts[i-2]).cross(verts[i-1]-verts[i-2]).normalized()
			for j in range(i-2,i+1):
				var p:=verts[j]
				if not groups.has(p): groups[p]=[]
				groups[p].append(norm)
				nn[j]=norm
	for i in verts.size():
		var normal:=nn[i]
		var total:=Vector3.ZERO
		for other:Vector3 in groups[verts[i]]:
			if normal.dot(other)>.51: total+=other
		nn[i]=normal.lerp(total.normalized(),.76).normalized()
	data[Mesh.ARRAY_NORMAL]=nn
	data[Mesh.ARRAY_VERTEX]=verts
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	_cached_fabric[key]=mesh
	return mesh

func _glow_part(parent: Node3D, size: Vector3, offset: Vector3, col: Color, energy: float = 2.4) -> MeshInstance3D:
	# 发光部件用低模椭球（不再用方块）
	var mesh := MeshInstance3D.new()
	mesh.mesh = ArtKit.blob_mesh(size * 0.5, 4, 6)
	mesh.position = offset
	mesh.material_override = ArtKit.glow(col, energy)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh

func _joint(joint_name: String, parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = joint_name
	node.position = pos
	parent.add_child(node)
	joints[joint_name] = node
	return node

func _build() -> void:
	var bulk := float(cfg["bulk"])
	var limb := float(cfg["limb"])
	var arm_len := float(cfg["arm_len"])
	var head_s := float(cfg["head"])
	var zombie := style == "zombie"
	var survivor := not zombie
	var skin := _tint(cfg["skin"])
	var shirt := _tint(cfg["shirt"])
	var pants := _tint(cfg["pants"])
	var shoes := _tint(cfg["shoes"])
	var hair := _tint(cfg["hair"])
	var gear := _tint(cfg["gear"])
	var vest_col := _tint(cfg["vest_color"])
	var skin_tex := "rotten" if zombie else "skin"
	var cloth_tex := String(cfg.get("shirt_tex", "rags" if zombie else "jacket"))
	var pants_tex := "rags" if zombie else "pants"
	var hat_kind := String(cfg["hat_kind"])
	var has_mask := bool(cfg["mask"])
	var hs := head_s * 1.025
	var fur := _tint(Color(0.30, 0.25, 0.20))
	var look := String(cfg.get("look",""))
	var rubber := Color("c0baa5") if look in ["survivor","fat"] else Color("383b37")
	var strap := Color(0.13, 0.13, 0.12)
	var belt_col := Color(0.17, 0.14, 0.10)
	var metal_col := Color(0.36, 0.37, 0.38)
	var blood := Color(0.34, 0.06, 0.05)
	var gloved := bool(cfg["gloves"])
	var glove_col := Color(0.18, 0.17, 0.15) if gloved else skin
	var glove_tex := "leather" if gloved else skin_tex

	var body := Node3D.new()
	body.name = "Body"
	body.scale = Vector3.ONE * float(cfg["height"])
	add_child(body)

	# —— 骨盆与腰带 ——
	var hips := _joint("hips", body, Vector3(0, _hips_y, 0))
	_loft(hips, [
		Vector4(0.150 * bulk, 0.112 * bulk, -0.15, 0.0),
		Vector4(0.176 * bulk, 0.128 * bulk, -0.06, 0.0),
		Vector4(0.182 * bulk, 0.132 * bulk, 0.04, 0.0),
		Vector4(0.174 * bulk, 0.126 * bulk, 0.11, 0.0)], 10, Vector3.ZERO, pants, pants_tex)
	_loft(hips, [
		Vector4(.203*bulk,.159*bulk,.046,.004),
		Vector4(.206*bulk,.162*bulk,.094,.004)], 10, Vector3.ZERO, belt_col, "leather")
	_prism(hips, 0.022, 0.022, 0.02, 6, Vector3(0, .068, -.157 * bulk), metal_col, "metal",
		Vector3(-PI * 0.5, 0, 0))
	if survivor and bool(cfg.get("accessories",true)):
		_loft(hips, [
			Vector4(0.050, 0.030, -0.03, 0.0),
			Vector4(0.058, 0.036, 0.02, 0.0),
			Vector4(0.052, 0.032, 0.07, 0.0)], 6, Vector3(0.18 * bulk, .022, -0.02), gear, "canvas")
		_loft(hips, [
			Vector4(0.046, 0.028, -0.03, 0.0),
			Vector4(0.054, 0.034, 0.02, 0.0),
			Vector4(0.048, 0.030, 0.06, 0.0)], 6, Vector3(-0.18 * bulk, .022, 0.02), gear.darkened(0.2),
			"canvas")

	# —— 躯干：下摆 → 腰 → 胸 → 肩 → 斜方肌 → 颈根（放样，肩线自然下斜，不再是倒梯形）——
	hips.rotation.y = -.045
	var spine := _joint("spine", hips, Vector3(0, 0.10, 0))
	var torso := [
		Vector4(.156*bulk,.115*bulk,-.042,.0),
		Vector4(.173*bulk,.124*bulk,-.024,.004),
		Vector4(.177*bulk,.13*bulk,-.013,.002),
		Vector4(.194*bulk,.145*bulk,.023,-.006),
		Vector4(.181*bulk,.136*bulk,.051,-.004),
		Vector4(0.184 * bulk, 0.134 * bulk, 0.14, -0.010),
		Vector4(0.202 * bulk, 0.144 * bulk, 0.25, -0.014),
		Vector4(0.206 * bulk, 0.140 * bulk, 0.33, -0.010),
		Vector4(0.180 * bulk, 0.120 * bulk, 0.41, 0.0),
		Vector4(0.114 * bulk, 0.096 * bulk, 0.46, 0.004),
		Vector4(0.070, 0.072, 0.50, 0.006)]
	if bool(cfg["belly"]):
		# 腹部并入躯干轮廓（向前鼓出），不再额外贴一个球
		var bulge := [1.04,1.06,1.08,1.10, 1.12, 1.16, 1.08, 1.02, 1.0, 1.0, 1.0]
		var push := [0.005,.01,.012,.016, 0.020, 0.028, 0.016, 0.005, 0.0, 0.0, 0.0]
		for i in range(torso.size()):
			var tv: Vector4 = torso[i]
			torso[i] = Vector4(tv.x * (1.0 + (float(bulge[i]) - 1.0) * 0.30) * (1.10 if i >= 4 else 1.0),
				tv.y * float(bulge[i]),
				tv.z, tv.w - float(push[i]))
	_loft(spine, torso, 12, Vector3.ZERO, shirt, cloth_tex)
	# 衣领
	_loft(spine, [
		Vector4(0.084, 0.086, 0.468, 0.004),
		Vector4(0.076, 0.078, 0.518, 0.006)], 10, Vector3.ZERO, shirt.darkened(0.18), cloth_tex)
	if bool(cfg["vest"]):
		# 战术背心：贴着胸腔的放样壳 + 肩带 + 前胸弹袋
		_loft(spine, [
			Vector4(0.196 * bulk, 0.146 * bulk, 0.08, -0.006),
			Vector4(0.214 * bulk, 0.156 * bulk, 0.20, -0.012),
			Vector4(0.222 * bulk, 0.158 * bulk, 0.32, -0.010),
			Vector4(0.196 * bulk, 0.136 * bulk, 0.40, -0.002)], 12, Vector3.ZERO, vest_col, "camo")
		for sx: float in [-1.0, 1.0]:
			_prism(spine, 0.030, 0.028, 0.10, 6, Vector3(sx * 0.105 * bulk, 0.34, -0.116 * bulk),
				vest_col.darkened(0.1), "camo", Vector3.ZERO, 0.0, Vector2(1.0, 0.4))
			_prism(spine, 0.030, 0.028, 0.10, 6, Vector3(sx * 0.105 * bulk, 0.34, 0.11 * bulk),
				vest_col.darkened(0.1), "camo", Vector3.ZERO, 0.0, Vector2(1.0, 0.4))
		for sx: float in [-0.115, 0.0, 0.115]:
			_prism(spine, 0.046, 0.042, 0.12, 6, Vector3(sx * bulk, 0.15, -0.158 * bulk - 0.018),
				vest_col.darkened(0.22), "camo", Vector3.ZERO, 0.0, Vector2(1.0, 0.5))
	if bool(cfg["pack"]) or bool(cfg["backpack"]):
		var pz := 0.135 * bulk + 0.085
		_loft(spine, [
			Vector4(0.140, 0.080, 0.02, 0.0),
			Vector4(0.166, 0.098, 0.14, 0.0),
			Vector4(0.170, 0.102, 0.32, 0.0),
			Vector4(0.150, 0.090, 0.43, 0.0)], 10, Vector3(0, 0, pz), gear, "canvas")
		_loft(spine, [
			Vector4(0.158, 0.098, 0.40, 0.0),
			Vector4(0.120, 0.074, 0.475, 0.0)], 10, Vector3(0, 0, pz), gear.darkened(0.15), "canvas")
		# 顶部铺盖卷（横放）
		_prism(spine, 0.066, 0.066, 0.42, 8, Vector3(-0.21, 0.53, pz), Color(0.44, 0.40, 0.30), "canvas",
			Vector3(0, 0, -PI * 0.5))
		for sx: float in [-1.0, 1.0]:
			_loft(spine, [
				Vector4(0.040, 0.052, 0.08, 0.0),
				Vector4(0.046, 0.058, 0.17, 0.0),
				Vector4(0.040, 0.052, 0.26, 0.0)], 6, Vector3(sx * 0.176, 0.0, pz), gear.darkened(0.18), "canvas")
			_prism(spine, 0.022, 0.022, 0.30, 6, Vector3(sx * 0.10 * bulk, 0.16, -0.146 * bulk - 0.012),
				gear.darkened(0.1), "canvas", Vector3.ZERO, 0.0, Vector2(1.0, 0.4))
		# 水壶
		_prism(spine, 0.048, 0.044, 0.14, 8, Vector3(0.20, 0.02, pz - 0.03), Color(0.30, 0.33, 0.26), "paint")
	if survivor:
		# 风帽接缝、层叠围脖、帆布包横向织带及旧黄铜扣
		_loft(spine,[Vector4(.153,.124,.392,-.008),Vector4(.16,.137,.44,.002),Vector4(.124,.124,.483,.002),Vector4(.12,.107,.502,.006)],10,Vector3.ZERO,shirt.darkened(.12),"knit")
		if bool(cfg['pack']):
			for s: float in [-1.,1.]:
				_box(spine,Vector3(.032,.36,.022),Vector3(s*.088,.235,.30),strap,"leather")
				_box(spine,Vector3(.041,.041,.015),Vector3(s*.087,.27,.315),Color("827254"),"metal")
				_prism(spine,.071,.071,.024,9,Vector3(s*.117,.53,.135*bulk+.085),strap,"leather",Vector3(0,0,-PI/2))
		for s:float in [-1.,1.] if bool(cfg["vest"]) else []:
			for y: float in [.195,.235,.30,.34]:
				_box(spine,Vector3(.137,.017,.017),Vector3(s*.088,y,-.166*bulk),gear,"canvas",Vector3(0,-s*.32,0))
			_box(spine,Vector3(.05,.045,.014),Vector3(.106*s,.355,-.151*bulk),Color("847660"),"metal")
			_box(spine,Vector3(.036,.024,.016),Vector3(.106*s,.355,-.159*bulk),strap,"canvas")
		for i in range(3 if bool(cfg["vest"]) else 0):
			_box(spine,Vector3(.087,.036,.044),Vector3(float(i-1)*.115*bulk,.26,-.19*bulk),gear,"canvas")
			_blob(spine,Vector3(.009,.009,.006),Vector3(float(i-1)*.115*bulk,.255,-.214*bulk),metal_col,"metal")
	elif look in ["walker","vomiter","screamer"]:
		for side: float in [-1.,1.]:
			_box(spine,Vector3(.05,.22,.022),Vector3(.108*side*bulk,.33,-.126*bulk),shirt.darkened(.28),"rags",Vector3(-.1,side*-.46,side*.23))
		for i in range(11):
			var a := TAU*i/11.
			_prism(spine,.006,.042,.07+.115*absf(sin(i*6.81)),5,Vector3(.158*cos(a)*bulk,-.06,.117*sin(a)*bulk),shirt.darkened(.13),"rags",Vector3.ZERO,-.105)
	if bool(cfg["rifle"]):
		# 背后斜挎步枪：枪身沿 (-0.52, 0.85) 方向斜置，枪口朝左上、枪托朝右下
		var rz := 0.135 * bulk + 0.21
		_frustum(spine, Vector2(0.045, 0.05), Vector2(0.04, 0.045), 0.60, Vector3(0.06, 0.30, rz),
			Color(0.13, 0.13, 0.14), "paint", Vector3(0.0, 0.0, 0.55), -0.30)
		_frustum(spine, Vector2(0.05, 0.06), Vector2(0.04, 0.05), 0.18, Vector3(0.216, 0.045, rz + 0.01),
			Color(0.30, 0.21, 0.13), "wood", Vector3(0.0, 0.0, 0.55), -0.18)
		_prism(spine, 0.012, 0.012, 0.30, 6, Vector3(-0.096, 0.555, rz), Color(0.11, 0.11, 0.12), "paint",
			Vector3(0.0, 0.0, 0.55))
	if bool(cfg["wounds"]):
		_blob(spine, Vector3(0.06, 0.07, 0.012), Vector3(randf_range(-0.08, 0.08), randf_range(0.16, 0.34),
			-0.145 * bulk - 0.005), blood, "rotten")
		_blob(spine, Vector3(0.045, 0.04, 0.012), Vector3(randf_range(-0.1, 0.1), randf_range(0.1, 0.4),
			0.145 * bulk + 0.005), blood, "rotten")

	# —— 头与头部装备 ——
	var neck := _joint("neck", spine, Vector3(0, 0.50, 0))
	_loft(neck, [
		Vector4(0.058, 0.062, -0.04, 0.0),
		Vector4(0.054, 0.058, 0.07, 0.0)], 8, Vector3.ZERO, skin, skin_tex)
	# 头：下巴 → 下颌 → 脸颊 → 太阳穴 → 头顶（放样卵形，不再是球）
	var head_rings := [
		Vector4(0.058, 0.070, 0.036, -0.008),
		Vector4(0.080, 0.094, 0.070, -0.014),
		Vector4(0.092, 0.108, 0.115, -0.008),
		Vector4(0.098, 0.116, 0.165, 0.0),
		Vector4(0.096, 0.114, 0.215, 0.004),
		Vector4(0.078, 0.094, 0.256, 0.006),
		Vector4(0.042, 0.050, 0.274, 0.006)]
	for i in range(head_rings.size()):
		var hr: Vector4 = head_rings[i]
		head_rings[i] = Vector4(hr.x * hs, hr.y * hs, hr.z * hs, hr.w * hs)
	if has_mask and hat_kind=="bald":
		_loft(neck,[Vector4(.054,.069,.035,.002),Vector4(.087,.104,.098,.01),Vector4(.103,.119,.166,.006),Vector4(.102,.123,.218,.003),Vector4(.082,.092,.262,.004),Vector4(.019,.037,.296,-.007)],9,Vector3.ZERO,rubber,"canvas")
	else:
		_loft(neck, head_rings, 10, Vector3.ZERO, skin, skin_tex)
		if not has_mask:
			_blob(neck,Vector3(.016,.028,.024)*hs,Vector3(0,.14,-.11)*hs,skin,skin_tex,Vector3.ZERO,4,6)
		for sx:float in [-1.,1.]:
			_blob(neck, Vector3(.014,.028,.02)*hs,Vector3(sx*.094,.15,.004)*hs,skin,skin_tex,Vector3.ZERO,4,6)
	match hat_kind:
		"ushanka":
			# 乌尚卡毛帽：放样帽顶 + 前檐 + 护耳 + 后帘
			_loft(neck, [
				Vector4(0.110 * hs, 0.122 * hs, 0.180 * hs, 0.004),
				Vector4(0.116 * hs, 0.128 * hs, 0.225 * hs, 0.004),
				Vector4(0.100 * hs, 0.112 * hs, 0.262 * hs, 0.004),
				Vector4(0.056 * hs, 0.064 * hs, 0.284 * hs, 0.004)], 10, Vector3.ZERO, fur, "fur")
			_blob(neck, Vector3(0.098, 0.034, 0.028) * hs, Vector3(0, 0.212, -0.118) * hs, fur.lightened(0.1),
				"fur", Vector3.ZERO, 4, 8)
			for sx: float in [-1.0, 1.0]:
				_loft(neck, [
					Vector4(0.024 * hs, 0.058 * hs, 0.080 * hs, 0.008),
					Vector4(0.030 * hs, 0.066 * hs, 0.145 * hs, 0.008),
					Vector4(0.026 * hs, 0.060 * hs, 0.195 * hs, 0.008)], 6, Vector3(sx * 0.106 * hs, 0, 0),
					fur, "fur")
			_blob(neck, Vector3(0.098, 0.055, 0.028) * hs, Vector3(0, 0.150, 0.112) * hs, fur, "fur",
				Vector3.ZERO, 4, 8)
		"cap":
			_loft(neck, [
				Vector4(0.104 * hs, 0.118 * hs, 0.200 * hs, 0.002),
				Vector4(0.100 * hs, 0.114 * hs, 0.245 * hs, 0.002),
				Vector4(0.070 * hs, 0.080 * hs, 0.275 * hs, 0.002),
				Vector4(0.030 * hs, 0.034 * hs, 0.285 * hs, 0.002)], 10, Vector3.ZERO,
				Color(0.30, 0.34, 0.27), "canvas")
			_frustum(neck, Vector2(0.17, 0.10) * hs, Vector2(0.15, 0.09) * hs, 0.016,
				Vector3(0, 0.205, -0.145) * hs, Color(0.26, 0.30, 0.24), "canvas")
		"hood":
			# 兜帽：整体后移，脸部露出
			_loft(neck, [
				Vector4(0.160 * bulk, 0.140 * hs, -0.06 * hs, 0.040),
				Vector4(0.120 * hs, 0.128 * hs, 0.100 * hs, 0.040),
				Vector4(0.112 * hs, 0.126 * hs, 0.190 * hs, 0.036),
				Vector4(0.098 * hs, 0.112 * hs, 0.250 * hs, 0.030),
				Vector4(0.052 * hs, 0.062 * hs, 0.288 * hs, 0.024)], 10, Vector3.ZERO,
				shirt.darkened(0.12), cloth_tex)
		"helmet":
			_loft(neck, [
				Vector4(0.116 * hs, 0.128 * hs, 0.165 * hs, 0.004),
				Vector4(0.120 * hs, 0.132 * hs, 0.215 * hs, 0.004),
				Vector4(0.100 * hs, 0.112 * hs, 0.262 * hs, 0.004),
				Vector4(0.050 * hs, 0.058 * hs, 0.288 * hs, 0.004)], 10, Vector3.ZERO,
				Color(0.22, 0.23, 0.24), "paint")
			_prism(neck, 0.128 * hs, 0.128 * hs, 0.018, 10, Vector3(0, 0.158, 0.004) * hs,
				Color(0.18, 0.19, 0.20), "paint", Vector3.ZERO, 0.0, Vector2(1.0, 1.08))
			_blob(neck, Vector3(0.098, 0.030, 0.016) * hs, Vector3(0, 0.172, -0.124) * hs,
				Color(0.10, 0.13, 0.14), "glass", Vector3.ZERO, 4, 8)
		"bald":
			if look == "runner":
				_loft(neck, [
					Vector4(0.097 * hs, 0.115 * hs, 0.185 * hs, 0.006),
					Vector4(0.095 * hs, 0.113 * hs, 0.225 * hs, 0.006),
					Vector4(0.074 * hs, 0.090 * hs, 0.258 * hs, 0.006),
					Vector4(0.036 * hs, 0.044 * hs, 0.275 * hs, 0.006)], 10, Vector3.ZERO, hair, "fur")
		_:
			_loft(neck, [
				Vector4(0.097 * hs, 0.115 * hs, 0.185 * hs, 0.006),
				Vector4(0.095 * hs, 0.113 * hs, 0.225 * hs, 0.006),
				Vector4(0.074 * hs, 0.090 * hs, 0.258 * hs, 0.006),
				Vector4(0.036 * hs, 0.044 * hs, 0.275 * hs, 0.006)], 10, Vector3.ZERO, hair, "fur")

	if has_mask:
		# 旧橡胶罩，金属包边，凹入镜片及滤筒
		_loft(neck,[Vector4(.048,.053,.021,-.068),Vector4(.069,.097,.079,-.053),Vector4(.106,.125,.163,-.016),Vector4(.101,.118,.219,0)],10,Vector3.ZERO,rubber,"canvas")
		for s: float in [-1.,1.]:
			var lens := Vector3(s*.045,.156,-.119)*hs
			var rot := Vector3(-PI/2,-s*.19,0)
			_prism(neck,.039,.038,.020,10,lens,rubber.darkened(.32),"metal",rot)
			_prism(neck,.031,.030,.021,10,lens,Color("343e40"),"glass",rot)
			_blob(neck,Vector3(.016,.003,.004),lens+Vector3(.005*s,.015,-.020),Color("939a90"),"metal")
			_box(neck,Vector3(.014,.03,.159),Vector3(s*.097,.134,.012),strap,"leather")
		for i in range(5):
			var radius := .046 if i%2==0 else .05
			_prism(neck,radius,radius,.015,12,Vector3(0,.069-i*.003,-.14-i*.014),Color("424230") if i%2==0 else Color("69694e"),"paint",Vector3(-1.77,0,0))
		_prism(neck,.033,.032,.007,10,Vector3(0,.055,-.208),strap,"metal",Vector3(-1.77,0,0))
		if hat_kind == "ushanka":
			_prism(neck,.018,.013,.012,6,Vector3(0,.216,-.146),Color("b69969"),"metal",Vector3(-PI/2,0,0))
	elif survivor:
		# 幸存者：眉弓、眼窝、嘴
		_blob(neck, Vector3(0.072, 0.013, 0.014) * hs, Vector3(0, 0.188, -0.098) * hs, hair.darkened(0.1), "fur",
			Vector3.ZERO, 4, 8)
		for sx: float in [-1.0, 1.0]:
			_blob(neck, Vector3(0.016, 0.010, 0.008) * hs, Vector3(sx * 0.043, 0.162, -0.102) * hs,
				Color(0.07, 0.07, 0.08), "glass", Vector3.ZERO, 4, 6)
		_blob(neck, Vector3(0.030, 0.008, 0.008) * hs, Vector3(0, 0.088, -0.100) * hs, Color(0.42, 0.24, 0.22),
			"generic", Vector3.ZERO, 4, 6)
	else:
		# 丧尸：凹陷眼窝 + 嘴部血污
		for sx: float in [-1.0, 1.0]:
			_blob(neck, Vector3(0.026, 0.020, 0.012) * hs, Vector3(sx * 0.043, 0.162, -0.098) * hs,
				Color(0.05, 0.04, 0.04), "rotten", Vector3.ZERO, 4, 6)
		_blob(neck, Vector3(0.040, 0.014, 0.010) * hs, Vector3(0, 0.086, -0.098) * hs, blood, "rotten",
			Vector3.ZERO, 4, 6)

	if zombie and not has_mask:
		var gape := .038 if bool(cfg["jaw"]) else .015
		var bone := Color("c2b79a")
		for side: float in [-1.,1.]:
			_blob(neck,Vector3(.037,.027,.018)*hs,Vector3(side*.041,.156,-.102)*hs,Color("211e1d"),"rags",Vector3(0,-side*.23,side*.19))
			_blob(neck,Vector3(.044,.013,.018)*hs,Vector3(side*.041,.183,-.094)*hs,skin,"skin",Vector3(0,-side*.25,side*.21))
			_blob(neck,Vector3(.03,.029,.021)*hs,Vector3(side*.057,.119,-.085)*hs,skin.darkened(.08),"skin")
			if side < 0 or look == "runner":
				_blob(neck,Vector3(.006,.006,.004)*hs,Vector3(side*.042,.155,-.12)*hs,bone,"generic")
		_blob(neck,Vector3(.055,gape,.026)*hs,Vector3(0,.082,-.108)*hs,Color("260f0d"),"rags")
		_blob(neck,Vector3(.052,.02,.032)*hs,Vector3(.004,.071-gape,-.093)*hs,skin,"skin")
		for i in range(-4,5):
			if i == 2: continue
			var x := float(i)*.010
			_box(neck,Vector3(.009,.009+absf(sin(i*2.1))*.006,.008)*hs,Vector3(x,.079+gape+.006*absf(float(i)/4.),-.131+x*x*5)*hs,bone,"generic")
		if look == "screamer":
			_loft(spine,[Vector4(.134,.087,.07,.0),Vector4(.193,.115,.255,.0),Vector4(.228,.108,.362,.0)],9,Vector3.ZERO,Color("a39983"),"rags")

	# —— 手臂：放样上臂（三角肌→肱二头→肘）+ 放样前臂 + 袖口 + 手掌与四指 ——
	for side: float in [-1.0, 1.0]:
		var tag := "l" if side < 0.0 else "r"
		var arm := _joint("arm_" + tag, spine, Vector3(side * (0.177 * bulk + 0.043), 0.385, 0))
		# 肩峰内收，肘后留量，肘窝两道不对称褶。
		var sleeve:=_loft(arm, [
			Vector4(.047*limb,.059*limb,.054,.002),
			Vector4(.069*limb,.077*limb,.024,.002),
			Vector4(.077*limb,.084*limb,-.045,.0),
			Vector4(.07*limb,.074*limb,-.122,.004),
			Vector4(.064*limb,.066*limb,-.185*arm_len,.008),
			Vector4(.07*limb,.067*limb,-.212*arm_len,.01),
			Vector4(.06*limb,.058*limb,-.229*arm_len,.016),
			Vector4(.069*limb,.071*limb,-.257*arm_len,.013),
			Vector4(.052*limb,.052*limb,-.304*arm_len,.018)], 10, Vector3.ZERO, shirt, cloth_tex)
		sleeve.mesh=_fabric_form(sleeve.mesh,side)
		if bool(cfg["armor"]):
			_loft(arm, [
				Vector4(0.070 * limb, 0.070 * limb, -0.03, 0.0),
				Vector4(0.086 * limb, 0.084 * limb, -0.10, 0.0),
				Vector4(0.070 * limb, 0.068 * limb, -0.18, 0.0)], 8, Vector3.ZERO,
				Color(0.22, 0.23, 0.24), "paint")
		var fore := _joint("fore_" + tag, arm, Vector3(0, -0.29 * arm_len, 0))
		if survivor or look in ["runner","brute"]:
			if side<0 and bool(cfg.get("accessories",true)):
				_loft(arm,[Vector4(.08*limb,.086*limb,-.087,.002),Vector4(.079*limb,.084*limb,-.128,.004)],10,Vector3(-side*.005,0,0),Color("823e2d"),"canvas")
			_loft(fore,[Vector4(.042*limb,.049*limb,.041,.019),Vector4(.063*limb,.068*limb,.003,.013),Vector4(.067*limb,.063*limb,-.034,.008),Vector4(.055*limb,.058*limb,-.066,.004)],9,Vector3.ZERO,shirt,"jacket",Vector3(-.10,0,.09*side))
		# 丧尸小臂裸露（袖子破烂），幸存者有袖
		_loft(fore, [
			Vector4(0.054 * limb, 0.052 * limb, 0.02, 0.0),
			Vector4(.065*limb,.061*limb,-.069*arm_len,.002),
			Vector4(.055*limb,.054*limb,-.171*arm_len,-.006),
			Vector4(.057*limb,.053*limb,-.208*arm_len,.001),
			Vector4(.046*limb,.043*limb,-.219*arm_len,.002),
			Vector4(.052*limb,.05*limb,-.238*arm_len,.004),
			Vector4(0.038 * limb, 0.036 * limb, -0.27 * arm_len, 0.0)], 8, Vector3.ZERO,
			skin if zombie else shirt, skin_tex if zombie else cloth_tex)
		_loft(fore, [
			Vector4(0.044 * limb, 0.042 * limb, -0.255 * arm_len, 0.0),
			Vector4(0.044 * limb, 0.042 * limb, -0.285 * arm_len, 0.0)], 8, Vector3.ZERO,
			glove_col.darkened(0.15), "leather")
		# 手掌 + 四指 + 拇指
		_loft(fore, [
			Vector4(0.030, 0.018, -0.375 * arm_len, 0.0),
			Vector4(0.040, 0.021, -0.325 * arm_len, 0.0),
			Vector4(0.034, 0.021, -0.285 * arm_len, 0.0)], 6, Vector3.ZERO, glove_col, glove_tex)
		for fx: float in [-0.028, -0.0095, 0.0095, 0.028]:
			_prism(fore, 0.0085, 0.0105, 0.058, 5, Vector3(fx, -0.430 * arm_len, 0.004), glove_col, glove_tex,
				Vector3(0.18, 0, 0), 0.0)
		_prism(fore, 0.010, 0.012, 0.055, 5, Vector3(-side * 0.034, -0.335 * arm_len, -0.018), glove_col,
			glove_tex, Vector3(-1.9, 0, 0), 0.0)
		if bool(cfg["wounds"]) and randf() < 0.5:
			_blob(fore, Vector3(0.052 * limb, 0.045, 0.052 * limb),
				Vector3(0, -randf_range(0.05, 0.2) * arm_len, 0), blood, "rotten", Vector3.ZERO, 4, 8)

	# —— 腿与靴子：放样大腿 / 小腿 + 放样靴筒 + 放样靴面 + 多棱柱鞋底 ——
	for side: float in [-1.0, 1.0]:
		var tag2 := "l" if side < 0.0 else "r"
		var leg := _joint("leg_" + tag2, hips, Vector3(side * 0.094 * bulk, -0.03, 0))
		_loft(leg, [
			Vector4(0.102 * limb, 0.108 * limb, 0.05, 0.0),
			Vector4(0.098 * limb, 0.104 * limb, -0.08, 0.0),
			Vector4(.091*limb,.092*limb,-.26,.0),
			Vector4(.088*limb,.09*limb,-.34,.002),
			Vector4(.081*limb,.074*limb,-.355,.0),
			Vector4(.084*limb,.085*limb,-.37,-.003),
			Vector4(0.070 * limb, 0.072 * limb, -0.44, 0.0)], 8, Vector3.ZERO, pants, pants_tex)
		if bool(cfg["vest"]) or bool(cfg["pack"]):
			_blob(leg, Vector3(0.056 * limb, 0.071, 0.027), Vector3(0, -0.44, -0.072 * limb),
				gear.darkened(0.2), "camo", Vector3.ZERO, 4, 8)
		var shin := _joint("shin_" + tag2, leg, Vector3(0, -0.44, 0))
		_loft(shin, [
			Vector4(.068*limb,.081*limb,.062,.003),
			Vector4(.078*limb,.081*limb,.014,.001),
			Vector4(.084*limb,.087*limb,-.091,.015),
			Vector4(.074*limb,.078*limb,-.184,.01),
			Vector4(.082*limb,.084*limb,-.221,.006),
			Vector4(.071*limb,.071*limb,-.234,.003),
			Vector4(.079*limb,.083*limb,-.254,-.002),
			Vector4(.077*limb,.08*limb,-.271,-.002),
			Vector4(.063*limb,.067*limb,-.283,.004),
			Vector4(0.054 * limb, 0.056 * limb, -0.34, 0.0)], 8, Vector3.ZERO, pants, pants_tex)
		_loft(shin, [
			Vector4(0.068 * limb, 0.072 * limb, -0.26, 0.0),
			Vector4(0.066 * limb, 0.072 * limb, -0.36, 0.0),
			Vector4(0.068, 0.076, -0.445, -0.004)], 8, Vector3.ZERO, shoes, "leather")
		if survivor or look == "brute":
			if bool(cfg.get("accessories",true)):
				_box(leg,Vector3(.051,.167,.142),Vector3(.083*side*limb,-.202,.0),pants.lightened(.07),"canvas")
				_box(leg,Vector3(.061,.044,.161),Vector3(.087*side*limb,-.145,.0),pants,"pants")
			for y: float in [-.31,-.345,-.38]:
				_box(shin,Vector3(.079,.009,.014),Vector3(0,y,-.07*limb),gear,"leather")
		var foot:=_joint("foot_"+tag2,shin,Vector3(0,-.428,0))
		# 靴面：放样体绕 X 轴旋转 -90°，截面高度方向朝前（-Z）
		_loft(foot, [
			Vector4(0.052, 0.040, -0.075, 0.0),
			Vector4(0.060, 0.050, -0.010, 0.0),
			Vector4(0.064, 0.046, 0.060, -0.004),
			Vector4(0.058, 0.036, 0.120, -0.012),
			Vector4(0.038, 0.024, 0.160, -0.020)], 8, Vector3(0, .003, 0), shoes, "leather",
			Vector3(-PI * 0.5, 0, 0))
		_prism(foot, 0.070, 0.070, 0.024, 8, Vector3(0, 0, -0.06), Color(0.07, 0.07, 0.07), "leather",
			Vector3.ZERO, -0.042, Vector2(1.0, 2.3))

	if survivor and bool(cfg["vest"]):
		# 大腿枪套 + 肩部护片 + 胸前对讲机（打破平涂躯干）
		_loft(joints["leg_r"], [
			Vector4(0.030, 0.050, -0.10, 0.0),
			Vector4(0.036, 0.058, -0.19, 0.0),
			Vector4(0.030, 0.050, -0.28, 0.0)], 6, Vector3(0.108 * limb, 0.0, -0.01), strap, "leather")
		_prism(spine, 0.046, 0.040, 0.03, 8, Vector3(-0.185 * bulk, 0.395, 0.0), gear.darkened(0.1), "camo",
			Vector3.ZERO, 0.0, Vector2(1.0, 1.1))
		_prism(spine, 0.046, 0.040, 0.03, 8, Vector3(0.185 * bulk, 0.395, 0.0), gear.darkened(0.1), "camo",
			Vector3.ZERO, 0.0, Vector2(1.0, 1.1))
		_frustum(spine, Vector2(0.045, 0.028), Vector2(0.040, 0.024), 0.085,
			Vector3(-0.075 * bulk, 0.30, -0.158 * bulk - 0.016), Color(0.14, 0.15, 0.14), "paint")
		_prism(spine, 0.006, 0.005, 0.07, 5, Vector3(-0.060 * bulk, 0.385, -0.158 * bulk - 0.016),
			Color(0.10, 0.10, 0.10), "paint")

	var suit:=String(cfg.get("outfit",""))
	if suit=="chef":
		_prism(neck,.118,.115,.075,11,Vector3(0,.197,0),shirt,"cloth")
		for j in 7:
			_blob(neck,Vector3(.071,.076,.072),Vector3(.074*cos(j*.898),.299,.074*sin(j*.898)),shirt,"cloth")
		_box(spine,Vector3(.326,.45,.026),Vector3(0,.125,-.142),Color("e4dac5"),"cloth")
		for j in 5:
			for x:float in [-.061,.061]:
				_blob(spine,Vector3(.01,.01,.008),Vector3(x,.335-.053*j,-.164),strap,"metal")
	if suit in ["fire","hazmat","police","medic"]:
		var band:=Color("f8de61") if suit=="fire" else Color("d9dbcc") if suit=="police" else Color("403e38")
		if suit=="fire":
			_prism(neck,.164,.159,.031,11,Vector3(0,.184,0),Color("b03018"),"paint")
			_blob(neck,Vector3(.127,.097,.134),Vector3(0,.25,0),Color("bb4829"),"paint")
		for s in ["l","r"]:
			_prism(joints["arm_"+s],.087,.087,.044,9,Vector3(0,-.201,0),band,"cloth")
			if suit=="fire":
				for k in 2:
					_prism(joints["shin_"+s],.094,.094,.032,9,Vector3(0,-.20-.061*k,0),band,"cloth")
		for k in 2:
			_box(spine,Vector3(.36,.027,.018),Vector3(0,.123+k*.055,-.144),band,"cloth")
		_box(spine,Vector3(.083,.057,.024),Vector3(.089,.31,-.149),Color("edead6"),"cloth")
		if suit=="medic":
			for d in [Vector3(.015,.047,.014),Vector3(.055,.015,.014)]:
				_box(spine,d,Vector3(.089,.31,-.166),Color("397a6d"),"cloth")
		elif suit=="police":
			_box(spine,Vector3(.271,.071,.032),Vector3(0,.326,.132),Color("243349"),"cloth")
			for i in 7:
				_box(spine,Vector3(.014,.036,.014),Vector3(-.09+.03*i,.326,.15),band,"paint")
	if cfg.get("shades",false) and not has_mask:
		for s:float in [-1.,1.]:
			_blob(neck,Vector3(.049,.032,.013),Vector3(s*.046,.158,-.12),Color("161e24"),"glass")
			_box(neck,Vector3(.009,.012,.144),Vector3(s*.093,.162,-.048),strap,"metal")
		_box(neck,Vector3(.059,.009,.011),Vector3(0,.165,-.126),strap,"metal")
	if bool(cfg["gun"]):
		# 手枪：沿右前臂方向伸出
		var fore_r: Node3D = joints["fore_r"]
		_frustum(fore_r, Vector2(0.034, 0.058), Vector2(0.030, 0.052), 0.20,
			Vector3(0, -0.44, -0.03), Color(0.12, 0.12, 0.13), "paint", Vector3.ZERO, -0.10)
		_prism(fore_r, 0.011, 0.011, 0.09, 6, Vector3(0, -0.54, -0.03), Color(0.10, 0.10, 0.11), "paint",
			Vector3.ZERO, 0.0)

# ---------------------------------------------------------------- 动作接口

func play_attack() -> void:
	if state == "dead":
		return
	state = "attack"
	state_time = 0.0

func play_hit() -> void:
	if state == "dead":
		return
	if state != "attack" and state != "special":
		state = "hit"
		state_time = 0.0
	flash(1.0)

func play_special(kind: String) -> void:
	if state == "dead":
		return
	state = "special"
	state_time = 0.0
	set_meta("special_kind", kind)

func play_death(dir: float = 0.0) -> void:
	if state == "dead":
		return
	state = "dead"
	state_time = 0.0
	dead_dir = dir if dir != 0.0 else (1.0 if randf() < 0.6 else -1.0)
	flash(0.8)

func flash(amount: float) -> void:
	flash_value = maxf(flash_value, amount)

func is_busy() -> bool:
	return state != "idle"

func _apply_flash() -> void:
	for mesh in parts:
		mesh.set_instance_shader_parameter("flash", flash_value)
	_flash_applied = flash_value > 0.0

# ---------------------------------------------------------------- 动画

func _process(delta: float) -> void:
	_time += delta
	state_time += delta
	if auto_velocity:
		var parent := get_parent()
		if parent is CharacterBody3D:
			var vel: Vector3 = (parent as CharacterBody3D).velocity
			move_speed = Vector2(vel.x, vel.z).length()
	if flash_value > 0.0:
		flash_value = maxf(0.0, flash_value - delta * 5.5)
		_apply_flash()
	elif _flash_applied:
		_apply_flash()
	if state == "dead":
		_animate_dead()
		return
	_animate_live()

func _animate_live() -> void:
	var zombie := style == "zombie"
	var spd := move_speed
	phase += spd * get_process_delta_time() * (2.9 if zombie else 2.4)
	if cfg.get("look","")=="crawler":
		var stride:=sin(phase*1.8+.5)
		joints.hips.position.y=.235
		joints.spine.rotation=Vector3(-1.02,.13*stride,.026)
		joints.neck.rotation.x=.92
		for tag in ["r","l"]:
			var s:=1. if tag=="r" else -1.
			joints["leg_"+tag].rotation=Vector3(-1.35+.17*s*stride,0,.41*s)
			joints["shin_"+tag].rotation.x=-.32-.27*s*stride
			joints["arm_"+tag].rotation=Vector3(1.77+.22*s*stride,0,.17*s)
			joints["fore_"+tag].rotation.x=.03+.12*s*stride
		return
	var amp := clampf(spd / 2.2, 0.0, 1.0)
	var run := clampf((spd - 4.5) / 3.5, 0.0, 1.0)
	var swing := lerpf(0.42, 0.85, run) * amp
	var bend := lerpf(0.75, 1.25, run) * amp
	var s := sin(phase)
	var c := cos(phase)
	var r_amp := 1.0 - _limp * 0.65

	# —— 腿 ——
	joints["leg_l"].rotation.x = swing * s + _crouch
	joints["shin_l"].rotation.x = -(0.10 * amp + bend * maxf(0.0, c)) - _crouch * 1.8
	joints["leg_r"].rotation.x = -swing * s * r_amp + _crouch
	joints["shin_r"].rotation.x = -(0.10 * amp + bend * maxf(0.0, -c) * r_amp) - _crouch * 1.8
	joints["hips"].position.y = _hips_y - 0.035 * amp * (0.5 - 0.5 * cos(phase * 2.0)) - _crouch * 0.36
	joints["hips"].rotation.z = _limp * 0.10 * s * amp

	# —— 躯干与头 ——
	var breathe := sin(_time * 1.7) * 0.012
	if not zombie:
		joints["leg_l"].rotation.z = -.094
		joints["leg_r"].rotation.z = .096
		joints["shin_l"].rotation.x -= .08
		joints["leg_r"].rotation.x -= .095
	var spine_rot := Vector3(
		-_hunch - 0.05 * amp - 0.12 * run + breathe + aim_pitch * 0.35 * aim_weight,
		0.10 * s * amp,
		-_limp * 0.08 * s * amp + 0.03 * sin(_time * 0.6) * (1.0 - amp))
	var look := sin(_time * 0.45 + _seed) * 0.22 * (1.0 - amp)
	var neck_rot := Vector3(
		_hunch * 0.55 + aim_pitch * 0.25 * aim_weight
			+ (0.10 * sin(_time * 0.8 + _seed) if zombie else 0.0),
		look * (0.6 if zombie else 0.25),
		_head_tilt + 0.06 * sin(_time * 0.7 + _seed) * (1.0 if zombie else 0.3))

	# —— 手臂 ——
	var al: Vector3
	var ar: Vector3
	var fl: float
	var fr: float
	if zombie:
		var wob := sin(_time * 1.3 + _seed) * 0.12
		al = Vector3(_arm_raise + wob - 0.25 * s * amp, 0.0, -0.10 - 0.05 * sin(_time * 0.9))
		ar = Vector3(_arm_raise + 0.6 * wob + 0.25 * s * amp, 0.0, 0.10 + 0.05 * sin(_time * 1.1 + 1.0))
		fl = 0.35 + 0.20 * sin(_time * 1.1 + _seed)
		fr = 0.30 + 0.20 * sin(_time * 0.9 + _seed * 1.3)
	else:
		var arm_swing := lerpf(0.35, 0.9, run) * amp
		var aw := aim_weight * (1.0 - run)
		var base := PI * 0.5 + aim_pitch * 0.65
		al = Vector3(.18-arm_swing * s, -.15, -.125).lerp(Vector3(base - 0.04, 0.0, 0.42), aw)
		ar = Vector3(.16+arm_swing * s, .14, .13).lerp(Vector3(base, 0.0, -0.12), aw)
		fl = lerpf(0.22 + 0.7 * run + 0.2 * maxf(0.0, -s) * amp, 0.55, aw)
		fr = lerpf(0.22 + 0.7 * run + 0.2 * maxf(0.0, s) * amp, 0.08, aw)

	# —— 状态叠加 ——
	match state:
		"attack":
			var u := clampf(state_time / 0.5, 0.0, 1.0)
			var k := sin(u * PI)
			if zombie:
				al.x += k * 0.95
				ar.x += k * 0.80
				spine_rot.x -= k * 0.38
				neck_rot.x -= k * 0.20
			else:
				ar.x += k * 0.18
				spine_rot.x += k * 0.06
			if u >= 1.0:
				state = "idle"
		"hit":
			var u2 := clampf(state_time / 0.28, 0.0, 1.0)
			var k2 := sin(u2 * PI)
			spine_rot.x += k2 * 0.40
			neck_rot.x += k2 * 0.35
			al.x -= k2 * 0.5
			ar.x -= k2 * 0.4
			if u2 >= 1.0:
				state = "idle"
		"special":
			var kind := String(get_meta("special_kind", "scream"))
			if kind == "scream":
				var u3 := clampf(state_time / 1.3, 0.0, 1.0)
				var k3 := sin(u3 * PI)
				neck_rot.x += k3 * 0.65
				al = al.lerp(Vector3(0.2, 0.0, -1.2), k3)
				ar = ar.lerp(Vector3(0.2, 0.0, 1.2), k3)
				spine_rot.x += k3 * 0.20 + 0.03 * sin(_time * 40.0) * k3
				if u3 >= 1.0:
					state = "idle"
			else:
				var u4 := clampf(state_time / 0.7, 0.0, 1.0)
				var k4 := sin(u4 * PI)
				spine_rot.x -= k4 * 0.75
				neck_rot.x -= k4 * 0.30
				al.x -= k4 * 0.5
				ar.x -= k4 * 0.5
				if u4 >= 1.0:
					state = "idle"

	joints["spine"].rotation = spine_rot
	joints["neck"].rotation = neck_rot
	joints["arm_l"].rotation = al
	joints["arm_r"].rotation = ar
	joints["fore_l"].rotation.x = fl
	joints["fore_r"].rotation.x = fr

func _animate_dead() -> void:
	var u := clampf(state_time / 0.75, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 3.0)
	rotation.x = e * (PI * 0.5) * dead_dir
	position.y = e * 0.14
	joints["leg_l"].rotation.x = lerpf(joints["leg_l"].rotation.x, 0.25, e)
	joints["leg_r"].rotation.x = lerpf(joints["leg_r"].rotation.x, -0.10, e)
	joints["shin_l"].rotation.x = lerpf(joints["shin_l"].rotation.x, -0.55, e)
	joints["shin_r"].rotation.x = lerpf(joints["shin_r"].rotation.x, -0.20, e)
	joints["arm_l"].rotation = joints["arm_l"].rotation.lerp(Vector3(0.3, 0.0, -1.15), e)
	joints["arm_r"].rotation = joints["arm_r"].rotation.lerp(Vector3(-0.2, 0.0, 0.95), e)
	joints["fore_l"].rotation.x = lerpf(joints["fore_l"].rotation.x, 0.5, e)
	joints["fore_r"].rotation.x = lerpf(joints["fore_r"].rotation.x, 0.3, e)
	joints["spine"].rotation.x = lerpf(joints["spine"].rotation.x, 0.0, e)
	joints["neck"].rotation.x = lerpf(joints["neck"].rotation.x, 0.2, e)
	joints["hips"].position.y = lerpf(joints["hips"].position.y, _hips_y - 0.05, e)
