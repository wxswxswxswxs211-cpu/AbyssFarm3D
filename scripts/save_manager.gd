extends Node

## 存档系统（autoload，D13）。临时文件写入、校验、备份与主档替换。
## 保存：生存数值、背包、位置、时间、设置。版本化以兼容后续结构变化。

const SAVE_PATH := "user://abyss_save.json"
const TEMP_PATH := "user://abyss_save.tmp"
const BACKUP_PATH := "user://abyss_save.bak"
const SETTINGS_PATH := "user://abyss_settings.json"
const TEST_SAVE_PATH := "user://selftest_save.json"
const TEST_TEMP_PATH := "user://selftest_save.tmp"
const TEST_BACKUP_PATH := "user://selftest_save.bak"
const TEST_SETTINGS_PATH := "user://selftest_settings.json"
const SAVE_VERSION := 4

signal saved
signal loaded

var save_path := SAVE_PATH
var temp_path := TEMP_PATH
var backup_path := BACKUP_PATH
var settings_path := SETTINGS_PATH

## 自检/测试用隔离存档，避免覆盖正式存档（工程约定：测试不得写正式存档）。
func set_test_mode(enabled: bool) -> void:
	save_path = TEST_SAVE_PATH if enabled else SAVE_PATH
	temp_path = TEST_TEMP_PATH if enabled else TEMP_PATH
	backup_path = TEST_BACKUP_PATH if enabled else BACKUP_PATH
	settings_path = TEST_SETTINGS_PATH if enabled else SETTINGS_PATH

func _ready() -> void:
	pass

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func save_game() -> bool:
	var data := collect_data()
	var json := JSON.stringify(data)
	# 临时文件写入
	var f := FileAccess.open(temp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json)
	f.close()
	# 重新读取校验
	var parsed := _read_json(temp_path)
	if parsed.is_empty() or int(parsed.get("version", -1)) != SAVE_VERSION:
		return false
	# 备份上一份有效主档
	if FileAccess.file_exists(save_path):
		var dir := DirAccess.open("user://")
		if dir != null:
			dir.remove(backup_path.trim_prefix("user://"))
			dir.rename(save_path.trim_prefix("user://"), backup_path.trim_prefix("user://"))
	# 临时文件转主档
	var dir2 := DirAccess.open("user://")
	if dir2 == null:
		return false
	if FileAccess.file_exists(save_path):
		dir2.remove(save_path.trim_prefix("user://"))
	var err := dir2.rename(temp_path.trim_prefix("user://"), save_path.trim_prefix("user://"))
	if err != OK:
		return false
	_save_settings(data.get("settings", {}))
	saved.emit()
	return true

func load_game() -> bool:
	var data := _read_json(save_path)
	if data.is_empty():
		data = _read_json(backup_path)
		if data.is_empty():
			return false
	var version := int(data.get("version", -1))
	# 兼容旧档：V1（第 2 周）缺农场/时间字段，用默认值补齐；不接受未知版本
	if version < 1 or version > SAVE_VERSION:
		return false
	apply_data(data)
	loaded.emit()
	return true

func collect_data() -> Dictionary:
	var player := get_tree().get_first_node_in_group("player")
	var position := Vector3(0, 1.2, 8)
	var health := 100.0
	var ammo := 12
	var reserve := 48
	if player != null:
		position = player.global_position
		health = float(player.get("health"))
		ammo = int(player.get("ammo"))
		reserve = int(player.get("reserve_ammo"))
	var buffs := {}
	if player != null:
		buffs = {
			"shield": float(player.get("shield")),
			"fire_rate_buff": float(player.get("fire_rate_buff")),
			"regen_buff": float(player.get("regen_buff")),
			"max_health": float(player.get("max_health")),
		}
	return {
		"version": SAVE_VERSION,
		"player": {
			"position": [position.x, position.y, position.z],
			"health": health, "ammo": ammo, "reserve_ammo": reserve,
		},
		"survival": Survival.to_dict(),
		"inventory": Inventory.to_dict(),
		"farm": FarmManager.to_dict(),
		"time": TimeManager.to_dict(),
		"buildings": BuildManager.to_dict(),
		"vehicle": VehicleManager.to_dict(),
		"perks": PerkManager.to_dict(),
		"level": LevelManager.to_dict(),
		"buffs": buffs,
		"settings": _load_settings(),
	}

func apply_data(data: Dictionary) -> void:
	Survival.from_dict(data.get("survival", {}))
	Inventory.from_dict(data.get("inventory", {}))
	# 旧档缺字段时 from_dict 已提供默认值
	FarmManager.from_dict(data.get("farm", {}))
	TimeManager.from_dict(data.get("time", {}))
	BuildManager.from_dict(data.get("buildings", {}))
	VehicleManager.from_dict(data.get("vehicle", {}))
	PerkManager.from_dict(data.get("perks", {}))
	LevelManager.from_dict(data.get("level", {}))
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var p: Dictionary = data.get("player", {})
		var pos: Array = p.get("position", [0, 1.2, 8])
		if pos.size() >= 3:
			player.global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		player.set("health", float(p.get("health", 100.0)))
		player.set("ammo", int(p.get("ammo", 12)))
		player.set("reserve_ammo", int(p.get("reserve_ammo", 48)))
		var buffs: Dictionary = data.get("buffs", {})
		player.set("shield", float(buffs.get("shield", 0.0)))
		player.set("fire_rate_buff", float(buffs.get("fire_rate_buff", 0.0)))
		player.set("regen_buff", float(buffs.get("regen_buff", 0.0)))
		var saved_max := float(buffs.get("max_health", 100.0))
		if saved_max > 0.0:
			player.set("max_health", saved_max)

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}

func _load_settings() -> Dictionary:
	return _read_json(settings_path)

func _save_settings(settings: Dictionary) -> void:
	var f := FileAccess.open(settings_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings))
		f.close()

## 手动存档快捷键（F5 保存 / F9 读取）
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F5:
			var ok := save_game()
			_notify("已保存" if ok else "保存失败")
		elif event.keycode == KEY_F9:
			var ok := load_game()
			_notify("已读取" if ok else "读取失败")

func _notify(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_message"):
		hud.call("show_message", text)
