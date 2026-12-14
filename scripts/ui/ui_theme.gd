extends RefCounted

## 第 7 周 UI 规范：MISERY 式废土工业皮肤。
## 枪灰铆钉金属面板 + 锈橙强调色 + 骨白打字机字体 + 12px 像素图标。
## 所有界面通过 UITheme.root(canvas_layer) 取得带主题的根节点。

const PixelIcons = preload("res://scripts/ui/pixel_icons.gd")

# —— 金属面板 ——
const BG := Color(0.085, 0.09, 0.085, 0.92)
const BG_LIGHT := Color(0.155, 0.16, 0.145, 0.95)
const BORDER := Color(0.30, 0.31, 0.28, 1.0)
const BORDER_HI := Color(0.80, 0.53, 0.20, 1.0)
const METAL_HI := Color(0.36, 0.37, 0.33, 0.9)
const METAL_LO := Color(0.02, 0.02, 0.02, 0.9)
const RIVET := Color(0.50, 0.50, 0.45, 1.0)
const STAMP := Color(0.62, 0.60, 0.52, 1.0)

# —— 文字 ——
const TEXT := Color(0.84, 0.81, 0.71)
const TEXT_DIM := Color(0.57, 0.56, 0.50)
const ACCENT := Color(0.80, 0.55, 0.20)

# —— 状态色 ——
const GOOD := Color(0.46, 0.70, 0.36)
const WARN := Color(0.84, 0.60, 0.18)
const BAD := Color(0.78, 0.22, 0.16)
const WATER := Color(0.30, 0.53, 0.78)
const FATIGUE := Color(0.56, 0.44, 0.72)
const HEALTH := Color(0.74, 0.22, 0.18)

const CATEGORY_COLORS := {
	"food": Color(0.80, 0.55, 0.28),
	"water": Color(0.33, 0.56, 0.82),
	"medical": Color(0.80, 0.31, 0.28),
	"material": Color(0.62, 0.62, 0.57),
	"ammo": Color(0.86, 0.72, 0.32),
	"weapon": Color(0.72, 0.40, 0.33),
	"part": Color(0.46, 0.62, 0.72),
	"seed": Color(0.58, 0.72, 0.36),
	"crop": Color(0.52, 0.76, 0.42),
	"tool": Color(0.62, 0.57, 0.46),
}
const CATEGORY_TAGS := {
	"food": "食", "water": "水", "medical": "医", "material": "材", "ammo": "弹",
	"weapon": "武", "part": "件", "seed": "种", "crop": "果", "tool": "具",
}

static var _theme: Theme
static var _font: Font

## 宋体点阵 + 等宽数字：打字机/说明书式的冷硬排版
static func font() -> Font:
	if _font == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray([
			"SimSun", "NSimSun", "FangSong", "Microsoft YaHei UI", "Microsoft YaHei",
			"SimHei", "Noto Sans CJK SC", "PingFang SC", "Sans-Serif",
		])
		_font = sf
	return _font

static func box(bg: Color, border: Color, width: int = 2, radius: int = 0, margin: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = false
	return sb

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 15
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", box(BG, BORDER, 2, 0, 14))
	t.set_stylebox("panel", "Panel", box(BG, BORDER, 2, 0, 14))
	t.set_stylebox("normal", "Button", box(BG_LIGHT, BORDER, 2, 0, 8))
	t.set_stylebox("hover", "Button", box(Color(0.20, 0.19, 0.15, 0.97), BORDER_HI, 2, 0, 8))
	t.set_stylebox("pressed", "Button", box(Color(0.26, 0.21, 0.12, 0.97), BORDER_HI, 2, 0, 8))
	t.set_stylebox("disabled", "Button", box(Color(0.09, 0.09, 0.09, 0.7), Color(0.2, 0.2, 0.19, 0.6), 2, 0, 8))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), BORDER_HI, 2, 0, 8))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.85))
	t.set_color("font_pressed_color", "Button", BORDER_HI)
	t.set_color("font_disabled_color", "Button", Color(0.42, 0.42, 0.40))
	t.set_stylebox("background", "ProgressBar", box(Color(0.04, 0.04, 0.04, 0.85), Color(0.22, 0.23, 0.21), 1, 0, 0))
	t.set_stylebox("fill", "ProgressBar", box(ACCENT, ACCENT, 0, 0, 0))
	t.set_constant("separation", "VBoxContainer", 6)
	t.set_constant("separation", "HBoxContainer", 8)
	_theme = t
	return t

## 在 CanvasLayer 下创建带主题的全屏根节点
static func root(layer: CanvasLayer) -> Control:
	var ctrl := Control.new()
	ctrl.name = "UIRoot"
	ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.theme = theme()
	layer.add_child(ctrl)
	return ctrl

static func label(text: String, size: int = 15, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func title(text: String) -> Label:
	return label(text, 22, TEXT)

static func section(text: String) -> Label:
	return label(text, 14, ACCENT)

static func category_color(category: String) -> Color:
	return CATEGORY_COLORS.get(category, TEXT_DIM)

static func category_tag(category: String) -> String:
	return CATEGORY_TAGS.get(category, "·")

## 铆钉金属面板：底板 + 斜面高光/暗边 + 外框 + 四角铆钉
static func draw_metal(ci: CanvasItem, rect: Rect2, hi: bool = false) -> void:
	ci.draw_rect(rect, BG, true)
	# 斜面：上/左高光，下/右暗边
	ci.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 2.0), METAL_HI, true)
	ci.draw_rect(Rect2(rect.position.x, rect.position.y, 2.0, rect.size.y), METAL_HI, true)
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - 2.0, rect.size.x, 2.0), METAL_LO, true)
	ci.draw_rect(Rect2(rect.end.x - 2.0, rect.position.y, 2.0, rect.size.y), METAL_LO, true)
	ci.draw_rect(rect, BORDER_HI if hi else BORDER, false, 1.0)
	if rect.size.x < 40.0 or rect.size.y < 24.0:
		return
	for corner: Vector2 in [
		rect.position + Vector2(5, 5),
		Vector2(rect.end.x - 8, rect.position.y + 5),
		Vector2(rect.position.x + 5, rect.end.y - 8),
		rect.end - Vector2(8, 8),
	]:
		ci.draw_rect(Rect2(corner + Vector2(1, 1), Vector2(3, 3)), METAL_LO, true)
		ci.draw_rect(Rect2(corner, Vector2(3, 3)), RIVET, true)

## 分段式进度条（工业仪表感），seg 为每段宽度
static func draw_gauge(ci: CanvasItem, rect: Rect2, ratio: float, color: Color, seg: float = 8.0) -> void:
	ci.draw_rect(rect, Color(0.03, 0.03, 0.03, 0.9), true)
	var fill := rect.size.x * clampf(ratio, 0.0, 1.0)
	var x := 1.0
	while x < rect.size.x - 1.0:
		var w := minf(seg - 1.0, rect.size.x - 1.0 - x)
		if x < fill:
			ci.draw_rect(Rect2(rect.position.x + x, rect.position.y + 1.0, w, rect.size.y - 2.0), color, true)
		x += seg
	ci.draw_rect(rect, BORDER, false, 1.0)

static func icon(ci: CanvasItem, pos: Vector2, px: float, name: String, main: Color) -> void:
	PixelIcons.draw(ci, pos, px, name, main, main.darkened(0.45))

## 带分类色标签的按钮文本（需开启 bbcode）
static func item_bbcode(id: String, display: String, count: int = -1, weight: String = "") -> String:
	var def: Dictionary = ItemDB.get_def(id)
	var cat := String(def.get("category", ""))
	var col := category_color(cat)
	var text := "[color=#%s][%s][/color] %s" % [col.to_html(false), category_tag(cat), display]
	if count >= 0:
		text += "  [color=#9a988e]x%d[/color]" % count
	if not weight.is_empty():
		text += "  [color=#7d7b72]%s[/color]" % weight
	return text
