extends SceneTree

## 临时截图工具：实例化主场景，等待渲染后保存画面。

func _init() -> void:
	var scene_res: PackedScene = load("res://scenes/main.tscn")
	var instance := scene_res.instantiate()
	root.add_child(instance)
	for i in range(30):
		await process_frame
	var texture := root.get_viewport().get_texture()
	if texture != null:
		var image := texture.get_image()
		image.save_png("res://tests/screenshot.png")
		print("SCREENSHOT_SAVED")
	quit()
