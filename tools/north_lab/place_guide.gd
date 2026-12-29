extends RefCounted
# Local, unshadowed guide. Mesh instances share the original materials.
const GOOD=Color("e1e4e7")
const WARN=Color("d57e79")
var base:Node3D
var model:Node3D
var trace:StandardMaterial3D
var overlay:ShaderMaterial
var bar:ColorRect
var lead:ColorRect
var title:Label
var note:Label
var foot:Label
var meshes=[]

func ui(j):
	bar=j.rect(j.hud,483,509,400,66,"13141adf")
	lead=j.rect(bar,0,0,3,66,"c5c7ca")
	title=j.txt(bar,"",15,4,220,26)
	note=j.txt(bar,"",165,4,221,26)
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	j.rect(bar,15,31,371,1,"c3cbbe39")
	foot=j.txt(bar,"",15,34,371,26,j.Pixel.BODY,"c1c2b8")
	bar.hide()

func shape_mesh(half:Vector3):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w=maxf(.07,half.x+.016)
	var d=maxf(.07,half.z+.016)
	var weight=.0075
	for i in [-1.,1.]:
		for k in [-1.,1.]:
			var start=Vector3(w*i,.002,d*k)
			var dx=Vector3.LEFT*i
			var dz=Vector3.FORWARD*k
			for sides in [[dx*minf(.089,w*.54),dz*weight],[dx*weight,dz*minf(.089,d*.54)]]:
				var a=start+sides[0];var b=start+sides[1];var ab=a+sides[1]
				for p in [start,a,b,a,ab,b]:st.add_vertex(p)
	for p in [Vector3(-.022,.002,-d-.008),Vector3(.022,.002,-d-.008),Vector3(.0,.002,-d-.037)]:st.add_vertex(p)
	return st.commit()

func build(g,id,space):
	if not bar:ui(g.ui)
	base=Node3D.new()
	base.name="AimFootprint"
	g.zone.add_child(base)
	base.hide()
	model=g.drops[id].duplicate(0)
	# The shadow is deliberately absent. Preview must not become either a
	# target for shots or a collision surface for the next cursor sample.
	for child in model.find_children("*","CollisionObject3D",true,false):child.free()
	base.add_child(model)
	model.show()
	model.position=Vector3.UP*space.box.size.y*.5-space.box.get_center()
	model.basis=space.Poses.rest(g,id)
	var marks=MeshInstance3D.new()
	marks.mesh=shape_mesh(space.box.size*.5)
	marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trace=StandardMaterial3D.new()
	trace.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	trace.cull_mode=BaseMaterial3D.CULL_DISABLED
	marks.material_override=trace
	base.add_child(marks)
	overlay=ShaderMaterial.new()
	overlay.shader=preload("res://place_trace.gdshader")
	meshes=model.find_children("*","GeometryInstance3D",true,false)
	for m in meshes:
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_overlay=overlay
	bar.show()

func review(g,id,space,reason,angle):
	if not is_instance_valid(base):return
	base.global_transform=space.guide
	base.visible=space.show
	var col=GOOD if reason=="" else WARN
	trace.albedo_color=col
	overlay.set_shader_parameter("tint",col)
	overlay.set_shader_parameter("denied",reason!="")
	lead.color=col
	note.add_theme_color_override("font_color",col)
	title.text="%s    %03d°"%[g.WORLD[id][0],angle]
	note.text=reason if reason else "可放置"
	foot.text="滚轮 旋转     左键 放下     右键 取消" if not reason else "滚轮 旋转     移动准星换位置     右键 取消"

func clear():
	if is_instance_valid(base):base.free()
	meshes.clear()
	model=null;trace=null;overlay=null
	if is_instance_valid(bar):bar.hide()
