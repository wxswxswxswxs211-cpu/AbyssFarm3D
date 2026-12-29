extends CanvasLayer
# A root layer survives the change of scene. The world reports completed
# setup passes, and only the packed scene definition survives a return.
const Route=preload("res://demo_routes.gd")
const Steel=preload("res://north_steel.gd")
const Pixel=preload("res://pixel.gd")
const STEPS=["读取场景","铺设街道","布置店面","准备装备","摆放物资","准备人物","生成地表","准备环境声","确定位置","进入街区"]
const SILVER=Color("c6c9cd")
const PAPER=Color("f1f0eb")
var picture:Texture2D
var select=0
var step=0
var continuing=false
var gallery=false
var panel=Control.new()
var shade=GradientTexture2D.new()

func begin(root,choice,photo,saved):
	continuing=saved
	layer=100
	select=choice
	picture=photo
	root.add_child(self)
	add_to_group(Route.LOADER)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.focus_mode=Control.FOCUS_NONE
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	panel.draw.connect(paint)
	shade.gradient=Gradient.new()
	shade.gradient.offsets=PackedFloat32Array([0.,.45,.74,.97])
	shade.gradient.colors=PackedColorArray([Color("090a0c78"),Color("0a0b0d33"),Color("08090ad4"),Color("090a0afd")])
	shade.width=1;shade.height=512
	shade.fill_from=Vector2.ZERO;shade.fill_to=Vector2.DOWN
	panel.queue_redraw()

func stage(index):
	step=index
	panel.queue_redraw()
	# Return control to the OS, input dispatch and renderer between passes.
	await get_tree().process_frame

func finish():
	if step==STEPS.size()-1:
		DisplayServer.window_set_title(Route.TITLE+"   /   "+("北岸靶场" if gallery else Route.PLACES[select]))
	remove_from_group(Route.LOADER)
	set_process_input(false)
	hide()
	queue_free()

func _input(_event):
	get_viewport().set_input_as_handled()

func paint():
	var bounds=Rect2(0,0,1366,768)
	panel.draw_rect(bounds,Color("121315"))
	if picture:panel.draw_texture_rect(picture,bounds,false)
	panel.draw_texture_rect(shade,bounds,false)
	var face=Pixel.face()
	var title=Pixel.face(24)
	Steel.mark(panel,Vector2(70,51),170.)
	Steel.line(panel,70,102,170,Steel.LINE)
	panel.draw_string(face,Vector2(70,542),"靶场与镜子    /    独立练习" if gallery else "%02d    /    10"%(select+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,SILVER)
	panel.draw_string(title,Vector2(68,610),"北岸靶场" if gallery else Route.PLACES[select],HORIZONTAL_ALIGNMENT_LEFT,-1,48,PAPER)
	var tip="按 F5 保存，按 F9 读取手动存档。" if continuing else Route.NOTES[select][0]
	if gallery:tip="Tab 选武器    1 至 3 进入靶道    4 回到镜前"
	panel.draw_string(title,Vector2(70,667),tip,HORIZONTAL_ALIGNMENT_LEFT,-1,24,PAPER)
	panel.draw_string(title,Vector2(899,667),("进入靶场" if gallery and step==9 else STEPS[step])+"    %02d / %02d"%[step+1,STEPS.size()],HORIZONTAL_ALIGNMENT_RIGHT,393,24,SILVER)
	Steel.line(panel,70,701,1226,Color("464b50"),3)
	Steel.line(panel,70,701,roundi(1226.*(step+1)/STEPS.size()),PAPER,3)
	for i in 11:Steel.line(panel,70+roundi(122.6*i),701,1,Steel.INK,3)
