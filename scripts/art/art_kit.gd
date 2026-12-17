extends Node

## 第 7 周美术规范（autoload）：MISERY 式低分辨率像素贴图 + 苏式核灾废土配色。
## 所有贴图由代码生成（32×32，最近邻过滤），按固定纹素密度做三平面投影，
## 让全部表面呈现"粗粝低模 + 像素贴图"的统一质感，不依赖任何外部素材。

const PIXEL_SHADER := preload("res://shaders/pixel.gdshader")
const GROUND_SHADER := preload("res://shaders/ground.gdshader")
const MeshKit := preload("res://scripts/art/mesh_kit.gd")

## 像素贴图边长
const TS := 32
## 全游戏统一纹素密度（每米纹素数）。所有材质一律使用 TEX_SCALE，不再有逐材质缩放。
const TEXELS_PER_METER := 32.0
const TEX_SCALE := TEXELS_PER_METER / float(TS)
## —— 配色（冷灰低饱和，点缀锈红、警示黄、毒绿与雪白）——
const PALETTE := {
	"dirt": Color(0.17, 0.15, 0.13),
	"dead_grass": Color(0.21, 0.22, 0.15),
	"mud": Color(0.10, 0.09, 0.08),
	"snow": Color(0.81, 0.84, 0.85),
	"snow_shadow": Color(0.40, 0.45, 0.54),
	"concrete": Color(0.50, 0.50, 0.48),
	"concrete_dark": Color(0.30, 0.30, 0.29),
	"plaster": Color(0.60, 0.58, 0.50),
	"plaster_dirty": Color(0.44, 0.42, 0.36),
	"panel": Color(0.60, 0.59, 0.54),
	"tile": Color(0.68, 0.70, 0.66),
	"wallpaper": Color(0.50, 0.50, 0.40),
	"rug": Color(0.45, 0.13, 0.11),
	"brick": Color(0.42, 0.25, 0.19),
	"wood": Color(0.33, 0.25, 0.17),
	"wood_old": Color(0.30, 0.25, 0.19),
	"wood_dark": Color(0.15, 0.12, 0.10),
	"metal": Color(0.36, 0.37, 0.38),
	"metal_dark": Color(0.22, 0.23, 0.24),
	"rust": Color(0.35, 0.18, 0.10),
	"asphalt": Color(0.13, 0.13, 0.14),
	"asphalt_tint": Color(0.40, 0.40, 0.43),
	"road_line": Color(0.60, 0.56, 0.36),
	"roof_tile": Color(0.28, 0.21, 0.19),
	"roof_slate": Color(0.22, 0.23, 0.25),
	"roof_asbestos": Color(0.44, 0.44, 0.42),
	"glass_dark": Color(0.04, 0.06, 0.07),
	"rubber": Color(0.06, 0.06, 0.06),
	"tarp": Color(0.23, 0.29, 0.26),
	"cloth": Color(0.36, 0.34, 0.28),
	"sandbag": Color(0.42, 0.38, 0.29),
	"bark": Color(0.17, 0.14, 0.12),
	"pine": Color(0.10, 0.16, 0.12),
	"stone": Color(0.34, 0.34, 0.33),
	"soil": Color(0.15, 0.12, 0.09),
	"hazard": Color(0.80, 0.62, 0.10),
	"paint_red": Color(0.46, 0.12, 0.10),
	"paint_blue": Color(0.26, 0.35, 0.43),
	"paint_white": Color(0.58, 0.58, 0.55),
	"paint_green": Color(0.24, 0.33, 0.25),
	"soviet_green": Color(0.24, 0.32, 0.26),
	"khaki": Color(0.38, 0.36, 0.24),
	"skin": Color(0.72, 0.56, 0.46),
	"rotten": Color(0.42, 0.47, 0.36),
	"hazmat": Color(0.76, 0.76, 0.70),
	"blood": Color(0.28, 0.04, 0.03),
	"toxic": Color(0.55, 0.72, 0.18),
	"glow_red": Color(1.0, 0.15, 0.10),
	"glow_green": Color(0.3, 1.0, 0.45),
	"glow_warm": Color(1.0, 0.75, 0.45),
	"glow_cold": Color(0.6, 0.8, 1.0),
}

## —— 表面定义：tex 为像素贴图名，tint 为调色板键（缺省为白），scale 为每米重复次数 ——
const SURFACES := {
	"concrete": {"tex": "concrete", "wear": "concrete_dark", "wear_amount": 0.42, "rough": 0.95},
	"concrete_dark": {"tex": "generic", "tint": "concrete_dark", "wear": "mud", "wear_amount": 0.40, "rough": 0.95},
	"plaster": {"tex": "plaster", "wear": "plaster_dirty", "wear_amount": 0.45, "rough": 0.92},
	"plaster_dirty": {"tex": "plaster", "tint": "plaster_dirty", "wear": "mud", "wear_amount": 0.50, "rough": 0.93},
	"panel": {"tex": "panel", "wear": "concrete_dark", "wear_amount": 0.45, "rough": 0.93},
	"tile": {"tex": "tile", "wear": "mud", "wear_amount": 0.28, "rough": 0.55},
	"wallpaper": {"tex": "wallpaper", "wear": "plaster_dirty", "wear_amount": 0.38, "rough": 0.90},
	"rug": {"tex": "rug", "wear": "mud", "wear_amount": 0.22, "rough": 0.95},
	"brick": {"tex": "brick", "wear": "concrete_dark", "wear_amount": 0.32, "rough": 0.93},
	"wood": {"tex": "wood", "tint": "wood", "wear": "wood_dark", "wear_amount": 0.30, "rough": 0.88},
	"wood_old": {"tex": "wood", "tint": "wood_old", "wear": "wood_dark", "wear_amount": 0.42, "rough": 0.92},
	"wood_dark": {"tex": "wood", "tint": "wood_dark", "wear": "mud", "wear_amount": 0.35, "rough": 0.92},
	"wood_post": {"tex": "wood", "tint": "wood_old", "wear": "wood_dark", "wear_amount": 0.40, "rough": 0.92},
	"metal": {"tex": "metal", "tint": "metal", "wear": "rust", "wear_amount": 0.40, "rough": 0.55, "metallic": 0.55},
	"metal_dark": {"tex": "metal", "tint": "metal_dark", "wear": "rust", "wear_amount": 0.36, "rough": 0.6, "metallic": 0.5},
	"rust": {"tex": "rust", "wear": "wood_dark", "wear_amount": 0.45, "rough": 0.82, "metallic": 0.3},
	"asphalt": {"tex": "asphalt", "tint": "asphalt_tint", "wear": "concrete_dark", "wear_amount": 0.35, "rough": 0.9},
	"road_line": {"tex": "generic", "tint": "road_line", "wear": "asphalt", "wear_amount": 0.45, "rough": 0.85},
	"roof_tile": {"tex": "shingle", "tint": "roof_tile", "wear": "wood_dark", "wear_amount": 0.40, "rough": 0.9},
	"roof_slate": {"tex": "shingle", "tint": "roof_slate", "wear": "mud", "wear_amount": 0.40, "rough": 0.85},
	"roof_asbestos": {"tex": "corrugated", "tint": "roof_asbestos", "wear": "mud", "wear_amount": 0.45, "rough": 0.9},
	"snow": {"tex": "snow", "tint": "snow", "wear": "snow_shadow", "wear_amount": 0.25, "rough": 0.75},
	"glass_dark": {"tex": "glass", "tint": "glass_dark", "wear": "glass_dark", "wear_amount": 0.0, "rough": 0.15},
	"rubber": {"tex": "generic", "tint": "rubber", "wear": "mud", "wear_amount": 0.3, "rough": 0.9},
	"tarp": {"tex": "cloth", "tint": "tarp", "wear": "mud", "wear_amount": 0.35, "rough": 0.8},
	"cloth": {"tex": "cloth", "tint": "cloth", "wear": "mud", "wear_amount": 0.35, "rough": 0.95},
	"sandbag": {"tex": "cloth", "tint": "sandbag", "wear": "dirt", "wear_amount": 0.4, "rough": 0.95},
	"bark": {"tex": "bark", "wear": "wood_dark", "wear_amount": 0.45, "rough": 0.95},
	"pine": {"tex": "pine", "wear": "wood_dark", "wear_amount": 0.30, "rough": 0.95},
	"stone": {"tex": "generic", "tint": "stone", "wear": "mud", "wear_amount": 0.5, "rough": 0.95},
	"dirt": {"tex": "ground", "tint": "dirt", "wear": "mud", "wear_amount": 0.5, "rough": 0.97},
	"soil": {"tex": "ground", "tint": "soil", "wear": "mud", "wear_amount": 0.45, "rough": 0.98},
	"hazard": {"tex": "hazard", "wear": "metal_dark", "wear_amount": 0.5, "rough": 0.7, "metallic": 0.2},
	"paint_red": {"tex": "paint", "tint": "paint_red", "wear": "rust", "wear_amount": 0.5, "rough": 0.6, "metallic": 0.3},
	"paint_blue": {"tex": "paint", "tint": "paint_blue", "wear": "rust", "wear_amount": 0.5, "rough": 0.6, "metallic": 0.3},
	"paint_white": {"tex": "paint", "tint": "paint_white", "wear": "rust", "wear_amount": 0.45, "rough": 0.6, "metallic": 0.3},
	"paint_green": {"tex": "paint", "tint": "paint_green", "wear": "rust", "wear_amount": 0.5, "rough": 0.6, "metallic": 0.3},
	"soviet_green": {"tex": "paint", "tint": "soviet_green", "wear": "rust", "wear_amount": 0.4, "rough": 0.6, "metallic": 0.2},
	"khaki": {"tex": "cloth", "tint": "khaki", "wear": "mud", "wear_amount": 0.35, "rough": 0.95},
	"camo": {"tex": "camo", "wear": "mud", "wear_amount": 0.3, "rough": 0.95},
	"hazmat": {"tex": "cloth", "tint": "hazmat", "wear": "mud", "wear_amount": 0.35, "rough": 0.8},
	"skin": {"tex": "generic", "tint": "skin", "wear": "mud", "wear_amount": 0.2, "rough": 0.8},
	"rotten": {"tex": "rotten", "wear": "mud", "wear_amount": 0.3, "rough": 0.85},
}

var _surfaces: Dictionary = {}
var _char_mats: Dictionary = {}
var _glow_mats: Dictionary = {}
var _flat_mats: Dictionary = {}
var _textures: Dictionary = {}
var _pixels: Dictionary = {}
var _unit_box: BoxMesh
var _box_meshes: Dictionary = {}
var _ground_mat: ShaderMaterial
var _wet_mats: Array[ShaderMaterial] = []
var wetness := 0.0
## 地面积雪覆盖度（0—1），由 atmosphere.gd 按天气微调
var snow_amount := 0.66

func _ready() -> void:
	pass

func color(key: String) -> Color:
	return PALETTE.get(key, Color(0.5, 0.5, 0.5))

# ---------------------------------------------------------------- 噪声贴图（云层/磨损遮罩）

func _make_noise(seed_value: int, freq: float, octaves: int, as_normal: bool, lo: float, hi: float) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = freq
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = octaves
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	tex.as_normal_map = as_normal
	tex.bump_strength = 5.0
	if not as_normal:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(lo, lo, lo))
		ramp.set_color(1, Color(hi, hi, hi))
		tex.color_ramp = ramp
	return tex

## 共享噪声贴图：wear（低频磨损遮罩）、cloud（云层）等
func texture(kind: String) -> NoiseTexture2D:
	if _textures.has(kind):
		return _textures[kind]
	var tex: NoiseTexture2D
	match kind:
		"detail":
			tex = _make_noise(11, 0.035, 5, false, 0.25, 0.75)
		"wear":
			tex = _make_noise(23, 0.018, 4, false, 0.0, 1.0)
		"normal":
			tex = _make_noise(37, 0.045, 5, true, 0.0, 1.0)
		"cloud":
			tex = _make_noise(53, 0.012, 5, false, 0.0, 1.0)
		_:
			tex = _make_noise(71, 0.03, 4, false, 0.0, 1.0)
	_textures[kind] = tex
	return tex

# ---------------------------------------------------------------- 像素贴图

func _hash2(x: int, y: int, s: int = 0) -> float:
	var v := sin(float(x) * 12.9898 + float(y) * 78.233 + float(s) * 37.719) * 43758.5453
	return v - floor(v)

## 可平铺噪声：cells×cells 随机格点，双线性插值并环绕
func _noise_grid(rng: RandomNumberGenerator, cells: int) -> PackedFloat32Array:
	var g := PackedFloat32Array()
	g.resize(cells * cells)
	for i in range(cells * cells):
		g[i] = rng.randf()
	var out := PackedFloat32Array()
	out.resize(TS * TS)
	for y in range(TS):
		for x in range(TS):
			var fx := float(x) / float(TS) * float(cells)
			var fy := float(y) / float(TS) * float(cells)
			var x0 := int(floor(fx))
			var y0 := int(floor(fy))
			var tx := fx - float(x0)
			var ty := fy - float(y0)
			var x1 := (x0 + 1) % cells
			var y1 := (y0 + 1) % cells
			x0 = x0 % cells
			y0 = y0 % cells
			var a := g[y0 * cells + x0]
			var b := g[y0 * cells + x1]
			var c := g[y1 * cells + x0]
			var d := g[y1 * cells + x1]
			out[y * TS + x] = lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)
	return out

## 取（或生成）像素贴图。kind 见 _pattern。
func pixel(kind: String) -> Texture2D:
	if _pixels.has(kind):
		return _pixels[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var lo := _noise_grid(rng, 4)
	var hi := _noise_grid(rng, 16)
	var img := Image.create(TS, TS, false, Image.FORMAT_RGBA8)
	for y in range(TS):
		for x in range(TS):
			var index := y * TS + x
			var painted := _pattern(kind,x,y,lo[index],hi[index])
			var fiber := _hash2(x,y,kind.hash()%97)
			var amplitude := .095 if kind in ["glass","snow","skin"] else .22
			painted *= 1. + amplitude * ((fiber-.5)*1.28 + (hi[index]-.5)*.85)
			painted.a = 1.
			img.set_pixel(x,y,painted)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_pixels[kind] = tex
	return tex

func _pattern(kind: String, x: int, y: int, lo: float, hi: float) -> Color:
	var r := _hash2(x, y, 7)
	match kind:
		"concrete":
			var v := 0.52 * (0.80 + 0.40 * lo) * (0.88 + 0.24 * hi)
			if r < 0.05:
				v *= 0.70
			elif r > 0.96:
				v *= 1.16
			return Color(v, v, v * 0.98)
		"plaster":
			if lo > 0.66:
				return Color(0.34, 0.33, 0.30) * (0.82 + 0.36 * hi)
			var v2 := 0.64 * (0.84 + 0.30 * lo)
			if r < 0.04:
				v2 *= 0.78
			return Color(v2, v2 * 0.98, v2 * 0.91)
		"panel":
			if x == 0 or y == 0:
				return Color(0.26, 0.26, 0.25)
			var streak := _hash2(x, 0, 5) * 0.12
			var v3 := 0.62 * (0.86 + 0.26 * lo) * (0.92 + 0.16 * hi) - streak
			if r < 0.04:
				v3 *= 0.76
			return Color(v3, v3 * 0.99, v3 * 0.94)
		"brick":
			var row := y >> 3
			var off := 8 if row % 2 == 1 else 0
			var bx := (x + off) % 16
			var by := y % 8
			if by == 0 or bx == 0:
				return Color(0.30, 0.29, 0.27) * (0.85 + 0.3 * hi)
			var bi := _hash2((x + off) >> 4, row, 3)
			var bc := Color(0.42, 0.28, 0.22).lerp(Color(0.33, 0.23, 0.18), bi)
			return bc * (0.84 + 0.32 * hi) * (0.90 + 0.2 * lo)
		"tile":
			var tx := x % 8
			var ty := y % 8
			if tx == 0 or ty == 0:
				return Color(0.22, 0.23, 0.22)
			var ti := _hash2(x >> 3, y >> 3, 11)
			var tc := Color(0.70, 0.72, 0.68).lerp(Color(0.52, 0.60, 0.55), ti * 0.6)
			if ti > 0.9:
				tc = Color(0.40, 0.42, 0.38)
			return tc * (0.92 + 0.14 * hi)
		"wallpaper":
			var dx := absf(float(x % 16) - 8.0)
			var dy := absf(float(y % 16) - 8.0)
			var motif := dx + dy
			var base := Color(0.52, 0.52, 0.42) * (0.86 + 0.26 * lo)
			if motif > 6.0 and motif < 8.0:
				base = Color(0.40, 0.42, 0.33)
			elif motif < 2.5:
				base = Color(0.58, 0.50, 0.36)
			if lo > 0.70:
				return Color(0.36, 0.35, 0.31) * (0.85 + 0.3 * hi)
			return base * (0.93 + 0.12 * hi)
		"rug":
			var ax := absf(float(x) - 15.5)
			var ay := absf(float(y) - 15.5)
			var diamond := ax + ay
			var star := maxf(maxf(ax,ay),diamond*.71)
			var petal := Vector2(ax-7,ay-7).length()
			var ink := Color("36282a")
			var gold := Color("c8a87c")
			var yarn := Color("712f2b")
			if star < 5 or diamond > 23:
				yarn = ink
			if int(star) in [2,5,12] or int(petal) in [1,4] or int(diamond) in [16,22]:
				yarn = gold
			if (x+y)%2 == 1 and (int(star)==10 or int(petal)==3):
				yarn = Color("ddd4b0")
			return yarn * (.68+.38*hi+.24*r)
		"wood":
			var plank := y >> 3
			var groove := y % 8
			var knots := Vector2((x+plank*7)%32-16,(groove-4)*2).length()
			var grain := .08*sin(knots*2.6+lo*5)+.14*(_hash2(0,y)-.5)
			var v := .56 + grain + .14*(hi-.5) + .16*(lo-.5)
			if groove == 0 or knots < 1.7:
				v *= .59
			if groove == 1:
				v *= 1.2
			return Color(v*1.025,v,v*.96)
		"metal":
			var mv := 0.56 * (0.90 + 0.18 * _hash2(0, y, 2)) * (0.92 + 0.14 * hi)
			if (x % 16 == 2 or x % 16 == 13) and (y % 16 == 2 or y % 16 == 13):
				mv *= 0.62
			elif x % 16 == 0 or y % 16 == 0:
				mv *= 0.86
			return Color(mv, mv, mv * 1.02)
		"rust":
			var rv := lo * 0.6 + hi * 0.4
			var rc := Color(0.34, 0.17, 0.10).lerp(Color(0.46, 0.26, 0.13), rv)
			if r < 0.10:
				rc = Color(0.18, 0.11, 0.08)
			return rc * (0.86 + 0.26 * hi)
		"paint":
			var pv := 0.62 * (0.90 + 0.18 * lo)
			if hi > 0.80 or r < 0.025:
				return Color(0.30, 0.17, 0.11) * (0.8 + 0.4 * hi)
			return Color(pv, pv, pv)
		"asphalt":
			var av := 0.46 * (0.84 + 0.30 * hi)
			if r < 0.08:
				av *= 0.66
			elif r > 0.93:
				av *= 1.22
			return Color(av, av, av * 1.03)
		"shingle":
			var row2 := y >> 3
			var so := 4 if row2 % 2 == 1 else 0
			var sx := (x + so) % 8
			if y % 8 == 0:
				return Color(0.36, 0.35, 0.34)
			var sv := 0.60 * (0.84 + 0.28 * _hash2((x + so) >> 3, row2, 9)) * (0.9 + 0.2 * hi)
			if sx == 0:
				sv *= 0.78
			return Color(sv, sv, sv)
		"corrugated":
			var stripe := 0.58 + 0.20 * sin(float(x) / float(TS) * TAU * 8.0)
			var cv := stripe * (0.86 + 0.26 * lo)
			if _hash2(x, 0, 4) > 0.86:
				cv *= 0.72
			return Color(cv, cv, cv * 0.98)
		"snow":
			var snv := 0.84 * (0.92 + 0.14 * lo) * (0.96 + 0.08 * hi)
			if r > 0.97:
				snv = 1.0
			elif r < 0.05:
				snv *= 0.88
			return Color(snv, snv * 1.01, snv * 1.04)
		"glass":
			var gv := 0.55 + 0.25 * (float(x + y) / float(TS * 2))
			return Color(gv * 0.5, gv * 0.62, gv * 0.68)
		"cloth":
			# 斜纹织物：细斜线 + 噪声，避免出现棋盘格
			var twill := 0.035 * (float((x + y * 2) % 4) - 1.5)
			var clv := (0.58 + twill) * (0.88 + 0.22 * lo) * (0.94 + 0.12 * hi)
			return Color(clv, clv, clv)
		"canvas":
			# 粗帆布：斜纹 + 2×2 像素颗粒 + 污渍 + 缝线（不做奇偶交替，避免棋盘格）
			var cw := 0.56 + 0.04 * (float((x + y * 2) % 4) - 1.5) \
				+ 0.10 * (_hash2(x >> 1, y >> 1, 21) - 0.5) + 0.12 * (lo - 0.5) + 0.06 * (hi - 0.5)
			if lo > 0.66:
				cw *= 0.72
			if y % 16 == 5:
				cw *= 0.82
			if r < 0.04:
				cw *= 0.80
			return Color(cw, cw * 0.98, cw * 0.92)
		"fur":
			var fv := 0.52 + 0.28 * _hash2(x, y >> 1, 13)
			if x % 3 == 0:
				fv *= 0.76
			if lo > 0.70:
				fv *= 0.80
			return Color(fv, fv * 0.95, fv * 0.88)
		"leather":
			var lv := 0.54 * (0.84 + 0.30 * lo)
			if r < 0.06:
				lv *= 0.68
			elif r > 0.95:
				lv *= 1.18
			return Color(lv, lv * 0.94, lv * 0.86)
		"bark":
			var bv := 0.50 * (0.70 + 0.50 * _hash2(x, y >> 3, 6))
			if x % 4 == 0:
				bv *= 0.62
			return Color(bv, bv * 0.95, bv * 0.88)
		"pine":
			var pn := lo * 0.55 + hi * 0.45
			var pc := Color(0.09, 0.15, 0.11).lerp(Color(0.18, 0.26, 0.17), pn)
			if r < 0.12:
				pc = Color(0.05, 0.08, 0.06)
			return pc
		"ground":
			var gvv := 0.52 * (0.80 + 0.36 * lo) * (0.88 + 0.24 * hi)
			if r < 0.07:
				gvv *= 0.68
			elif r > 0.95:
				gvv *= 1.2
			return Color(gvv, gvv * 0.97, gvv * 0.92)
		"hazard":
			if ((x + y) >> 2) % 2 == 0:
				return Color(0.82, 0.64, 0.10) * (0.86 + 0.24 * hi)
			return Color(0.09, 0.09, 0.09) * (0.9 + 0.2 * hi)
		"camo":
			var cn := lo * 0.6 + hi * 0.4
			var cc := Color(0.30, 0.31, 0.22)
			if cn > 0.62:
				cc = Color(0.16, 0.19, 0.14)
			elif cn < 0.36:
				cc = Color(0.44, 0.42, 0.30)
			return cc * (0.9 + 0.2 * hi)
		"skin":
			# 皮肤：斑驳 + 色素点 + 暗沉区域
			var sk := 0.58 * (0.78 + 0.36 * lo) * (0.92 + 0.16 * hi)
			if lo > 0.70:
				sk *= 0.80
			if r < 0.05:
				sk *= 0.78
			return Color(sk, sk * 0.92, sk * 0.86)
		"jacket":
			# 外套：竖向衣褶 + 缝线 + 磨损
			var fold := 0.10 * sin(float(x) / float(TS) * TAU * 5.0 + lo * 2.2)
			var jv := (0.55 + fold) * (0.72 + 0.46 * lo) * (0.90 + 0.20 * hi)
			if x % 16 == 0:
				jv *= 0.62
			if lo > 0.72:
				jv *= 0.70
			if r < 0.06:
				jv *= 0.70
			return Color(jv, jv, jv * 0.96)
		"pants":
			# 裤子：横向皱褶 + 侧缝
			var wr := 0.09 * sin(float(y) / float(TS) * TAU * 6.0 + hi * 3.0)
			var ptv := (0.54 + wr) * (0.72 + 0.46 * lo) * (0.90 + 0.20 * hi)
			if x % 16 == 8:
				ptv *= 0.64
			if lo > 0.72:
				ptv *= 0.70
			if r < 0.06:
				ptv *= 0.70
			return Color(ptv, ptv, ptv * 0.96)
		"stripes":
			# 横条纹汗衫
			var row3 := y % 6
			var sv2 := 0.66 if row3 < 3 else 0.34
			return Color(sv2, sv2, sv2) * (0.84 + 0.28 * lo) * (0.92 + 0.14 * hi)
		"plaid":
			# 格子衬衫
			var gx := x % 8
			var gy := y % 8
			var pv2 := 0.52
			if gx < 2 or gy < 2:
				pv2 = 0.30
			elif gx == 4 or gy == 4:
				pv2 = 0.72
			return Color(pv2, pv2, pv2) * (0.86 + 0.24 * lo) * (0.93 + 0.12 * hi)
		"knit":
			# 针织毛衣：纵向罗纹
			var rib := 0.10 * sin(float(x) / float(TS) * TAU * 8.0)
			var kv := (0.56 + rib) * (0.84 + 0.28 * lo) * (0.93 + 0.12 * hi)
			if y % 8 == 0:
				kv *= 0.80
			return Color(kv, kv, kv)
		"rags":
			# 破烂衣物：破洞 + 污渍
			var rg := 0.52 * (0.66 + 0.52 * lo) * (0.88 + 0.24 * hi)
			if lo > 0.66:
				rg *= 0.52
			if r < 0.10:
				rg *= 0.60
			elif r > 0.95:
				rg *= 1.15
			return Color(rg, rg * 0.95, rg * 0.88)
		"rotten":
			var rt := lo * 0.5 + hi * 0.5
			var rtc := Color(.5,.477,.43).lerp(Color(.252,.229,.213),rt)
			if lo > 0.70:
				rtc = rtc.darkened(0.35)
			if r < 0.026:
				rtc = Color(0.26, 0.07, 0.06)
			return rtc
		_:
			var dv := 0.56 * (0.88 + 0.22 * lo) * (0.94 + 0.12 * hi)
			if r < 0.05:
				dv *= 0.80
			return Color(dv, dv, dv)

# ---------------------------------------------------------------- 材质
# 全部材质都由 _pixel_material 产出：同一套着色器、同一纹素密度、同一过滤与投影规则。
# 区别只有贴图种类、底色、磨损色与是否世界坐标——不再有逐材质的缩放或第二套着色器。

func _pixel_material(tex_kind: String, albedo_col: Color, wear_col: Color, wear_amt: float,
		rough: float, metal: float, world_space: bool, vshade: float = 0.0, rim: float = 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_SHADER
	mat.set_shader_parameter("tex", pixel(tex_kind))
	mat.set_shader_parameter("tex_scale", TEX_SCALE)
	# 底图分为本色和灰度调制两组，调制图在线性空间归一化。
	var intrinsic := tex_kind in ["concrete","plaster","panel","brick","tile","wallpaper","rug","rust","bark","pine","hazard","camo","rotten"]
	var gain := 1.18 if intrinsic else 3.65
	if tex_kind in ["camo","rotten"] and vshade > 0.0:
		gain = 6.8
	mat.set_shader_parameter("enamel",tex_kind in ["paint","metal","corrugated"])
	mat.set_shader_parameter("gain",gain)
	mat.set_shader_parameter("albedo",albedo_col)
	mat.set_shader_parameter("flaking",tex_kind in ["plaster","paint","metal","panel","tile","corrugated"])
	mat.set_shader_parameter("snow",tex_kind == "snow")
	mat.set_shader_parameter("wear_color", wear_col)
	mat.set_shader_parameter("wear_amount", wear_amt)
	mat.set_shader_parameter("roughness", rough)
	mat.set_shader_parameter("metallic", metal)
	mat.set_shader_parameter("world_space", world_space)
	mat.set_shader_parameter("vshade", vshade)
	mat.set_shader_parameter("rim", rim)
	mat.set_shader_parameter("wear_tex", texture("wear"))
	mat.set_shader_parameter("wetness", wetness)
	_wet_mats.append(mat)
	return mat

## 场景表面材质（世界坐标三平面像素贴图）。key 见 SURFACES。
func surface(key: String) -> ShaderMaterial:
	return _surface_impl(key, true)

## 会动物体（车辆、掉落物、门窗扇等）使用的局部坐标版本
func surface_local(key: String) -> ShaderMaterial:
	# 道具与载具体量小、贴近镜头，底色额外提亮一档，避免在雪地与雾里塌成黑色剪影
	return _surface_impl(key + "|local", false, key, 1.07)

func _surface_impl(cache_key: String, world_space: bool, def_key: String = "", bright: float = 1.0) -> ShaderMaterial:
	if _surfaces.has(cache_key):
		return _surfaces[cache_key]
	var key := def_key if not def_key.is_empty() else cache_key
	var def: Dictionary = SURFACES.get(key, {})
	if def.is_empty():
		push_warning("ArtKit: 未知表面 '%s'，回退到 concrete" % key)
		def = SURFACES["concrete"]
	var tint := color(String(def.get("tint", ""))) if def.has("tint") else Color.WHITE
	var mat := _pixel_material(String(def.get("tex", "generic")), tint * bright,
		color(String(def["wear"])), float(def.get("wear_amount", 0.3)) * 0.79,
		float(def.get("rough", 0.9)), float(def.get("metallic", 0.0)), world_space)
	_surfaces[cache_key] = mat
	return mat

## 任意颜色的平涂表面（零散道具），带通用像素颗粒，按颜色缓存
func flat(col: Color, rough: float = 0.9, metallic: float = 0.0) -> ShaderMaterial:
	var cache_key := "%s|%.2f|%.2f" % [col.to_html(false), rough, metallic]
	if _flat_mats.has(cache_key):
		return _flat_mats[cache_key]
	var mat := _pixel_material("generic", col, col.darkened(0.45), 0.35, rough, metallic, true)
	_flat_mats[cache_key] = mat
	return mat

## 指定像素贴图的材质（道具自建模型时使用）。scale 参数保留兼容，统一密度后不再生效。
func pixel_mat(kind: String, tint: Color = Color.WHITE, _scale: float = 1.0, local: bool = false) -> ShaderMaterial:
	var cache_key := "px|%s|%s|%s" % [kind, tint.to_html(false), str(local)]
	if _surfaces.has(cache_key):
		return _surfaces[cache_key]
	var mat := _pixel_material(kind, tint, tint.darkened(0.5), 0.3, 0.9, 0.0, not local)
	_surfaces[cache_key] = mat
	return mat

## 角色与生物材质：与场景同一套着色器与纹素密度，底色不做增益补偿（角色底色按增益后亮度给定）
func char_mat(col: Color, rough: float = 0.85, rim: float = 0.0, tex: String = "cloth") -> ShaderMaterial:
	var cache_key := "%s|%.2f|%.2f|%s" % [col.to_html(false), rough, rim, tex]
	if _char_mats.has(cache_key):
		return _char_mats[cache_key]
	var mat := _pixel_material(tex, col.lightened(0.075), col.darkened(0.4), 0.26, rough, 0.0, false, 1.0, rim * 0.14)
	mat.set_shader_parameter("fabric",true)
	_char_mats[cache_key] = mat
	return mat

## 自发光材质（指示灯、眼睛、枪口火焰等）
func glow(col: Color, energy: float = 2.0) -> StandardMaterial3D:
	var cache_key := "%s|%.2f" % [col.to_html(false), energy]
	if _glow_mats.has(cache_key):
		return _glow_mats[cache_key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.4
	_glow_mats[cache_key] = mat
	return mat

## 地面材质（像素泥土 + 积雪斑块 + 雨天积水）；纹素密度与其它材质一致
func ground() -> ShaderMaterial:
	if _ground_mat == null:
		_ground_mat = ShaderMaterial.new()
		_ground_mat.shader = GROUND_SHADER
		_ground_mat.set_shader_parameter("dirt_color", color("dirt"))
		_ground_mat.set_shader_parameter("grass_color", color("dead_grass"))
		_ground_mat.set_shader_parameter("mud_color", color("mud"))
		_ground_mat.set_shader_parameter("snow_color", color("snow"))
		_ground_mat.set_shader_parameter("snow_amount", snow_amount)
		_ground_mat.set_shader_parameter("tex_scale", TEX_SCALE)
		_ground_mat.set_shader_parameter("ground_tex", pixel("ground"))
		_ground_mat.set_shader_parameter("snow_tex", pixel("snow"))
		_ground_mat.set_shader_parameter("patch_tex", texture("wear"))
		_ground_mat.set_shader_parameter("wetness", wetness)
	return _ground_mat

## 雨天湿润度：统一驱动所有表面与地面
func set_wetness(value: float) -> void:
	wetness = clampf(value, 0.0, 1.0)
	for mat in _wet_mats:
		mat.set_shader_parameter("wetness", wetness)
	if _ground_mat != null:
		_ground_mat.set_shader_parameter("wetness", wetness)

## 积雪覆盖度：雨天略微消融
func set_snow(value: float) -> void:
	snow_amount = clampf(value, 0.0, 1.0)
	if _ground_mat != null:
		_ground_mat.set_shader_parameter("snow_amount", snow_amount)

## 共享的单位立方体网格（仅用于自发光等无贴图部件，配合缩放使用）
func unit_box() -> BoxMesh:
	if _unit_box == null:
		_unit_box = BoxMesh.new()
		_unit_box.size = Vector3.ONE
	return _unit_box

## 按真实尺寸生成方块网格（带缓存）。所有带像素贴图的部件都必须用它，
## 否则缩放单位立方体会让局部坐标投影的纹素密度失真。
func box_mesh(size: Vector3) -> ArrayMesh:
	return MeshKit.box(size)

## 折面低模部件：棱台 / 多棱柱 / 椭球（按真实尺寸生成并缓存）
func frustum_mesh(bottom: Vector2, top: Vector2, height: float, y0: float = 0.0,
		shift: Vector2 = Vector2.ZERO) -> ArrayMesh:
	return MeshKit.frustum(bottom, top, height, y0, shift)

func prism_mesh(rb: float, rt: float, height: float, sides: int = 8, y0: float = 0.0,
		squash: Vector2 = Vector2.ONE) -> ArrayMesh:
	return MeshKit.prism(rb, rt, height, sides, y0, squash)

func blob_mesh(radius: Vector3, rings: int = 5, segs: int = 8) -> ArrayMesh:
	return MeshKit.blob(radius, rings, segs)

## 放样体网格：sections 每项 Vector4(rx, rz, y, oz)，用于躯干 / 四肢 / 头 / 帽 / 背包等有机形体
func loft_mesh(sections: Array, sides: int = 8, caps: bool = true) -> ArrayMesh:
	return MeshKit.loft(sections, sides, caps)
