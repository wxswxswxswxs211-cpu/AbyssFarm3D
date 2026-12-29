extends SceneTree
# The play build only needs the two finished RGB sheets per material.
# To author them use Godot 4.8 -s verify_weave.gd from an isolated copy.
# Writes previews to ../proof. Never changes packaged files or source art.
const LIB=preload("res://shore_materials.gd")
var view=SubViewport.new()
var panel=ColorRect.new()
var mat=ShaderMaterial.new()
var written=0
var errors=0
func _initialize():call_deferred("build")

func sample(phase):
	mat.set_shader_parameter("pass_id",phase)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var im=view.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im

func emit(im,name_):
	var path=ProjectSettings.globalize_path("res://../proof/"+name_+".png")
	var varied=false
	for x in 29:
		if im.get_pixel(x*7,13)!=im.get_pixel(0,1):varied=true;break
	if varied and im.save_png(path)==OK:
		print("PASS  ",name_);written+=1
	else:print("FAIL  ",name_);errors+=1

func sheets():
	return LIB.SHEETS

func study():
	return "res://verify_weave.gdshader"

func build():
	if DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://../proof")):
		panel.free();view.free();quit(1);return
	mat.shader=Shader.new()
	mat.shader.code=FileAccess.get_file_as_string(study())
	view.disable_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.transparent_bg=false
	root.add_child(view)
	view.add_child(panel)
	panel.material=mat
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var book=sheets()
	for kind in book:
		var spec=book[kind]
		view.size=Vector2i.ONE*int(spec[2])
		mat.set_shader_parameter("finish",spec[0])
		mat.set_shader_parameter("size_px",float(spec[2]))
		emit(await sample(0),kind)
		if spec[1]<=0.:continue
		var height=await sample(1)
		mat.set_shader_parameter("elevation",ImageTexture.create_from_image(height))
		emit(await sample(2),kind+"_nr")
	print("RESULT ",written+errors," checks, ",errors," failures")
	view.queue_free()
	await process_frame
	await process_frame
	quit(1 if errors else 0)
