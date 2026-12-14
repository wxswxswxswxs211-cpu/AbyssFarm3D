extends CanvasLayer

## HUD（第 7 周重制）：MISERY 式废土工业皮肤，全部用单个 Control 的 draw 信号自绘。
## 铆钉金属面板 + 像素图标 + 钢印字 + 分段仪表条。
## 左下生存、左下状态图标、右下弹药盒、底部 5 格快捷栏、顶部罗盘、左上时间状态、右上目标、
## 准星与命中标记、消息、载具面板、受伤暗角。

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const PixelIcons = preload("res://scripts/ui/pixel_icons.gd")
const VIGNETTE_SHADER = preload("res://shaders/vignette.gdshader")

const COMPASS_NAMES := ["北", "东北", "东", "东南", "南", "西南", "西", "西北"]
const RELOAD_TIME := 1.4
const MAG_SIZE := 12

var player: Node
var canvas: Control
var vignette: ColorRect
var _vignette_mat: ShaderMaterial
var _messages: Array[Dictionary] = []
var _hit_time := 0.0
var _clock := 0.0

func _ready() -> void:
	add_to_group("hud")
	layer = 1
	var root := UITheme.root(self)
	vignette = ColorRect.new()
	vignette.name = "Vignette"
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = VIGNETTE_SHADER
	vignette.material = _vignette_mat
	root.add_child(vignette)
	canvas = Control.new()
	canvas.name = "HUDCanvas"
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_hud)
	root.add_child(canvas)

func show_message(text: String) -> void:
	for m in _messages:
		if String(m["text"]) == text:
			m["life"] = 3.6
			return
	_messages.append({"text": text, "life": 3.6})
	while _messages.size() > 4:
		_messages.pop_front()

## 命中标记（射击命中丧尸时由玩家调用）
func hit_marker() -> void:
	_hit_time = 0.18

func _process(delta: float) -> void:
	_clock += delta
	if _hit_time > 0.0:
		_hit_time = maxf(0.0, _hit_time - delta)
	for i in range(_messages.size() - 1, -1, -1):
		var life := float(_messages[i]["life"]) - delta
		if life <= 0.0:
			_messages.remove_at(i)
		else:
			_messages[i]["life"] = life
	if player != null and _vignette_mat != null:
		var strength := clampf(float(player.get("hit_flash")) / 0.35, 0.0, 1.0) * 0.6
		var ratio := clampf(float(player.get("health")) / maxf(1.0, float(player.get("max_health"))), 0.0, 1.0)
		var pulse := 0.0
		if ratio < 0.35:
			pulse = 0.22 + 0.12 * sin(_clock * 5.0)
		if Survival.bleeding:
			pulse += 0.08
		_vignette_mat.set_shader_parameter("strength", strength)
		_vignette_mat.set_shader_parameter("pulse", pulse)
	if canvas != null:
		canvas.queue_redraw()

# ---------------------------------------------------------------- 绘制工具

func _panel(rect: Rect2, hi: bool = false) -> void:
	UITheme.draw_metal(canvas, rect, hi)

func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	UITheme.draw_gauge(canvas, rect, ratio, color, 8.0)

## 带 1px 暗色投影的文字（雪地等亮背景上保持可读）
func _text(font: Font, pos: Vector2, text: String, size: int, col: Color, max_w: float = -1.0) -> void:
	canvas.draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, max_w, size,
		Color(0.0, 0.0, 0.0, col.a * 0.7))
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, max_w, size, col)

func _text_center(font: Font, cx: float, y: float, text: String, size: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(font, Vector2(cx - w * 0.5, y), text, size, col)

func _icon(pos: Vector2, px: float, icon: String, col: Color) -> void:
	PixelIcons.draw(canvas, pos, px, icon, col, col.darkened(0.45))

# ---------------------------------------------------------------- 绘制

func _draw_hud() -> void:
	if player == null or canvas == null:
		return
	var s := canvas.size
	var font := UITheme.font()
	_draw_vitals(font, s)
	_draw_weapon(font, s)
	_draw_quick_slots(font, s)
	_draw_compass(font, s)
	_draw_status(font, s)
	_draw_objective(font, s)
	_draw_crosshair(s)
	_draw_messages(font, s)
	if bool(player.get("driving")):
		_draw_vehicle(font, s)
	_draw_hints(font, s)

func _draw_vitals(font: Font, s: Vector2) -> void:
	var w := 304.0
	var h := 96.0
	var x := 16.0
	var y := s.y - h - 30.0
	_panel(Rect2(x, y, w, h))
	var hp := float(player.get("health"))
	var max_hp := maxf(1.0, float(player.get("max_health")))
	_icon(Vector2(x + 10, y + 9), 2.0, "heart", UITheme.HEALTH)
	var hp_rect := Rect2(x + 42, y + 11, w - 56.0, 18.0)
	_bar(hp_rect, hp / max_hp, UITheme.HEALTH)
	var shield := float(player.get("shield"))
	if shield > 0.0:
		canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * clampf(shield / 100.0, 0.0, 1.0), 4.0)),
			UITheme.WATER, true)
	var hp_label := "生命 %d / %d" % [int(hp), int(max_hp)]
	var hp_lw := font.get_string_size(hp_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	canvas.draw_rect(Rect2(hp_rect.position + Vector2(3, 3), Vector2(hp_lw + 8.0, 13.0)),
		Color(0.0, 0.0, 0.0, 0.5), true)
	_text(font, hp_rect.position + Vector2(6, 14), hp_label, 13, UITheme.TEXT)
	if Survival.bleeding and fmod(_clock, 0.8) < 0.5:
		_text(font, Vector2(hp_rect.end.x - 34, hp_rect.position.y + 14), "流血", 13, UITheme.BAD)
	var rows := [
		["饥饿", "food", Survival.hunger / 100.0, UITheme.ACCENT, "%d" % int(Survival.hunger)],
		["口渴", "drop", Survival.thirst / 100.0, UITheme.WATER, "%d" % int(Survival.thirst)],
		["体温", "thermo", clampf((Survival.temperature - 33.0) / 5.0, 0.0, 1.0), UITheme.GOOD, "%.1f" % Survival.temperature],
		["疲劳", "bolt", Survival.fatigue / 100.0, UITheme.FATIGUE, "%d" % int(Survival.fatigue)],
	]
	for i in range(rows.size()):
		var row: Array = rows[i]
		var cx := x + 10.0 + float(i % 2) * 148.0
		var cy := y + 42.0 + float(i / 2) * 26.0
		var col: Color = row[3]
		_icon(Vector2(cx, cy), 1.5, String(row[1]), col)
		_text(font, Vector2(cx + 22, cy + 14), String(row[0]), 12, UITheme.TEXT_DIM)
		_bar(Rect2(cx + 52, cy + 5, 54, 8), float(row[2]), col)
		_text(font, Vector2(cx + 110, cy + 14), String(row[4]), 12, UITheme.TEXT_DIM)

func _draw_weapon(font: Font, s: Vector2) -> void:
	var w := 214.0
	var h := 102.0
	var x := s.x - w - 16.0
	var y := s.y - h - 30.0
	var ammo := int(player.get("ammo"))
	var reserve := int(player.get("reserve_ammo"))
	_panel(Rect2(x, y, w, h), ammo == 0)
	_text(font, Vector2(x + 12, y + 22), "9MM 手枪", 13, UITheme.STAMP)
	var col := UITheme.TEXT if ammo > 3 else UITheme.BAD
	canvas.draw_string(font, Vector2(x + 13, y + 67), str(ammo), HORIZONTAL_ALIGNMENT_LEFT, -1, 40,
		Color(0, 0, 0, 0.7))
	canvas.draw_string(font, Vector2(x + 12, y + 66), str(ammo), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, col)
	_text(font, Vector2(x + 96, y + 66), "/ %d" % reserve, 20, UITheme.TEXT_DIM)
	var reload := float(player.get("reload_timer"))
	if reload > 0.0:
		_bar(Rect2(x + 12, y + 76, w - 24.0, 10.0), 1.0 - reload / RELOAD_TIME, UITheme.ACCENT)
		_text(font, Vector2(x + 12, y + 97), "换弹中…", 12, UITheme.ACCENT)
	else:
		# 弹匣逐发显示：已装填为锈橙实弹，空位为暗槽
		for i in range(MAG_SIZE):
			var bx := x + 13.0 + float(i) * 15.6
			var by := y + 76.0
			var filled := i < ammo
			var body := UITheme.ACCENT if filled else Color(0.16, 0.16, 0.15, 0.9)
			canvas.draw_rect(Rect2(bx, by + 5.0, 9.0, 12.0), body, true)
			canvas.draw_rect(Rect2(bx + 1.0, by + 1.0, 7.0, 4.0), body.darkened(0.2), true)
			canvas.draw_rect(Rect2(bx + 3.0, by - 2.0, 3.0, 3.0), body, true)
			canvas.draw_rect(Rect2(bx, by + 15.0, 9.0, 2.0), body.darkened(0.45), true)
		if ammo == 0 and reserve == 0:
			_text(font, Vector2(x + 12, y + 97), "弹药耗尽", 12, UITheme.BAD)

func _draw_quick_slots(font: Font, s: Vector2) -> void:
	var slot_w := 108.0
	var slot_h := 58.0
	var gap := 6.0
	var total := slot_w * 5.0 + gap * 4.0
	var x0 := (s.x - total) * 0.5
	var y := s.y - 92.0
	for i in range(5):
		var id := Inventory.quick_item(i)
		var count := Inventory.count(id)
		var rect := Rect2(x0 + float(i) * (slot_w + gap), y, slot_w, slot_h)
		_panel(rect, count > 0)
		var cat := String(ItemDB.get_def(id).get("category", ""))
		var col := UITheme.category_color(cat)
		_icon(rect.position + Vector2(8, 11), 3.0, PixelIcons.icon_for_category(cat),
			col if count > 0 else Color(0.34, 0.34, 0.32))
		_text(font, rect.position + Vector2(48, 16), "%d" % (i + 1), 12, UITheme.TEXT_DIM)
		_text(font, rect.position + Vector2(48, 52), "x%d" % count, 12,
			UITheme.TEXT if count > 0 else UITheme.TEXT_DIM)
		var name_col := UITheme.TEXT if count > 0 else UITheme.TEXT_DIM
		canvas.draw_multiline_string(font, rect.position + Vector2(62, 16), ItemDB.item_name(id),
			HORIZONTAL_ALIGNMENT_LEFT, slot_w - 66.0, 11, 2, name_col)

func _draw_compass(font: Font, s: Vector2) -> void:
	var w := 430.0
	var cx := s.x * 0.5
	var y := 12.0
	_panel(Rect2(cx - w * 0.5, y, w, 28.0))
	var heading := fposmod(-rad_to_deg(float(player.get("yaw"))), 360.0)
	var half := w * 0.5 - 14.0
	var span := 70.0
	for deg in range(0, 360, 15):
		var d := wrapf(float(deg) - heading, -180.0, 180.0)
		if absf(d) > span:
			continue
		var x := cx + d / span * half
		var major := deg % 45 == 0
		canvas.draw_line(Vector2(x, y + (15 if major else 20)), Vector2(x, y + 24), UITheme.TEXT_DIM, 1.0)
		if major:
			_text_center(font, x, y + 13, COMPASS_NAMES[deg / 45], 12, UITheme.TEXT)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 5, y + 2), Vector2(cx + 5, y + 2), Vector2(cx, y + 8),
	]), UITheme.ACCENT)
	# 方位标记：电台、撤离点、农场（标签按行错开，避免互相重叠）
	var origin: Vector3 = (player as Node3D).global_position
	var marks := [
		["电台", Vector3(22, 0, -46), ArtKit.color("glow_red")],
		["撤离", Vector3(0, 0, -118), ArtKit.color("glow_green")],
		["农场", Vector3(0, 0, 12), UITheme.ACCENT],
	]
	var rows: Array = [[], [], []]
	for m: Array in marks:
		var to: Vector3 = (m[1] as Vector3) - origin
		var bearing := fposmod(rad_to_deg(atan2(to.x, -to.z)), 360.0)
		var d2 := wrapf(bearing - heading, -180.0, 180.0)
		var clamped := clampf(d2, -span, span)
		var mx := cx + clamped / span * half
		var col: Color = m[2]
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(mx - 5, y + 32), Vector2(mx + 5, y + 32), Vector2(mx, y + 41),
		]), col)
		var label := "%s %dm" % [m[0], int(to.length())]
		var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var lx := clampf(mx - lw * 0.5, cx - half - 8.0, cx + half + 8.0 - lw)
		var row := 0
		for r in range(rows.size()):
			var free := true
			for used: Vector2 in rows[r]:
				if lx < used.y + 8.0 and lx + lw > used.x - 8.0:
					free = false
					break
			if free:
				row = r
				break
		rows[row].append(Vector2(lx, lx + lw))
		_text(font, Vector2(lx, y + 56.0 + row * 13.0), label, 11, col)

func _draw_status(font: Font, s: Vector2) -> void:
	var rect := Rect2(16, 12, 268, 78)
	_panel(rect)
	var hh := int(TimeManager.hour)
	var mm := int((TimeManager.hour - float(hh)) * 60.0)
	_text(font, rect.position + Vector2(12, 24),
		"第 %d 天  %02d:%02d  %s%s" % [TimeManager.day, hh, mm, TimeManager.weather_name(),
			"（夜）" if TimeManager.is_night() else ""], 15, UITheme.TEXT)
	_icon(rect.position + Vector2(12, 34), 1.5, "skull", UITheme.TEXT_DIM)
	_text(font, rect.position + Vector2(36, 49), "击杀 %d" % int(player.get("kills")), 13, UITheme.TEXT_DIM)
	_icon(rect.position + Vector2(128, 34), 1.5, "star", UITheme.ACCENT)
	_text(font, rect.position + Vector2(152, 49), "遗物 %d" % PerkManager.owned.size(), 13, UITheme.TEXT_DIM)
	_text(font, rect.position + Vector2(12, 70),
		"负重 %.1f / %.1f kg（移速 %.0f%%）" % [Inventory.total_weight(), Inventory.capacity,
			Inventory.speed_multiplier() * 100.0], 13, UITheme.TEXT_DIM)

func _draw_objective(font: Font, s: Vector2) -> void:
	var w := 344.0
	var rect := Rect2(s.x - w - 16, 12, w, 98)
	_panel(rect, LevelManager.is_active())
	_text(font, rect.position + Vector2(12, 20), "任 务", 12, UITheme.STAMP)
	canvas.draw_multiline_string(font, rect.position + Vector2(12, 40), LevelManager.objective_text(),
		HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 13, 2, UITheme.ACCENT)
	_text(font, rect.position + Vector2(12, 62),
		"播种：%s · 待收 %d（Z 切换）" % [FarmManager.crop_name(FarmManager.selected_crop),
			FarmManager.ready_count()], 12, UITheme.TEXT_DIM)
	_text(font, rect.position + Vector2(12, 78),
		"建筑 %d · 车辆装配 %d/6（G 建造）" % [BuildManager.placed.size(),
			BuildManager.vehicle_progress()], 12, UITheme.TEXT_DIM)
	var vehicle_line := "车辆：未拼装"
	if VehicleManager.assembled():
		vehicle_line = "车辆：油 %.0f/%.0f · 机油 %.0f%% · 冷却液 %.0f%% · 车况 %.0f%%" % [
			VehicleManager.fuel, VehicleManager.MAX_FUEL, VehicleManager.oil,
			VehicleManager.coolant, VehicleManager.condition]
	_text(font, rect.position + Vector2(12, 92), vehicle_line, 11, UITheme.TEXT_DIM, w - 24.0)

func _draw_crosshair(s: Vector2) -> void:
	if bool(player.get("driving")):
		return
	var c := s * 0.5
	var hs := 0.0
	if player is CharacterBody3D:
		var v: Vector3 = (player as CharacterBody3D).velocity
		hs = Vector2(v.x, v.z).length()
	var gap := 5.0 + Survival.aim_penalty() * 9.0 + hs * 0.7
	var col := Color(1, 1, 1, 0.9)
	var dark := Color(0, 0, 0, 0.55)
	var dirs := [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
	for d: Vector2 in dirs:
		canvas.draw_line(c + d * gap, c + d * (gap + 8.0), dark, 4.0)
		canvas.draw_line(c + d * gap, c + d * (gap + 8.0), col, 2.0)
	canvas.draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), dark, true)
	canvas.draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), col, true)
	if _hit_time > 0.0:
		var hc := Color(1.0, 0.35, 0.25, _hit_time / 0.18)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				canvas.draw_line(c + Vector2(sx * 6.0, sy * 6.0), c + Vector2(sx * 13.0, sy * 13.0), hc, 2.0)

func _draw_messages(font: Font, s: Vector2) -> void:
	var y := 96.0
	for m in _messages:
		var alpha := clampf(float(m["life"]) / 0.5, 0.0, 1.0)
		var text := String(m["text"])
		var rect := Rect2(s.x * 0.5 - 320.0, y, 640.0, 26.0 + 18.0 * float(text.count("\n")))
		canvas.draw_rect(rect, Color(UITheme.BG.r, UITheme.BG.g, UITheme.BG.b, 0.86 * alpha), true)
		canvas.draw_rect(Rect2(rect.position, Vector2(3.0, rect.size.y)), Color(UITheme.ACCENT, alpha), true)
		canvas.draw_rect(rect, Color(UITheme.BORDER.r, UITheme.BORDER.g, UITheme.BORDER.b, alpha), false, 1.0)
		canvas.draw_multiline_string(font, Vector2(rect.position.x + 10.0, y + 19.0), text,
			HORIZONTAL_ALIGNMENT_CENTER, 620.0, 15, -1, Color(UITheme.TEXT, alpha))
		y += rect.size.y + 4.0

func _draw_vehicle(font: Font, s: Vector2) -> void:
	var vehicle := get_tree().get_first_node_in_group("vehicle")
	if vehicle == null:
		return
	var w := 372.0
	var rect := Rect2(s.x * 0.5 - w * 0.5, s.y - 204.0, w, 100.0)
	_panel(rect, true)
	_text_center(font, s.x * 0.5, rect.position.y + 34.0,
		"%d km/h" % int(absf(float(vehicle.get("speed"))) * 3.6), 24, UITheme.TEXT)
	var items := [
		["油量", VehicleManager.fuel / VehicleManager.MAX_FUEL, UITheme.ACCENT],
		["机油", VehicleManager.oil / VehicleManager.MAX_OIL, UITheme.WARN],
		["冷却液", VehicleManager.coolant / VehicleManager.MAX_COOLANT, UITheme.WATER],
		["车况", VehicleManager.condition / VehicleManager.MAX_CONDITION, UITheme.GOOD],
	]
	var x := rect.position.x + 14.0
	for it: Array in items:
		_text(font, Vector2(x, rect.position.y + 56.0), it[0], 12, UITheme.TEXT_DIM)
		_bar(Rect2(x, rect.position.y + 62.0, 74.0, 8.0), it[1], it[2])
		x += 88.0
	var reason := VehicleManager.stall_reason()
	if not reason.is_empty():
		_text_center(font, s.x * 0.5, rect.position.y + 92.0, reason, 12, UITheme.BAD)

func _draw_hints(font: Font, s: Vector2) -> void:
	var text := "WASD 移动 · 左键射击 · V 视角 · R 换弹 · E 交互 · Z 换作物 · G 建造 · F 上下车 · H 尸潮 · B 背包 · 1-5 使用 · F5 存档 · F9 读档"
	_text_center(font, s.x * 0.5, s.y - 10.0, text, 12, Color(UITheme.TEXT_DIM, 0.85))
