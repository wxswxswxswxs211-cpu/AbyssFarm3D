extends RefCounted
# Small shared meshes. One buffer upload per type in each visible strip,
# never one draw or physics shape per sleeper or bolt.
const Piece=preload("res://rail_sections.gd")
const Bay=Piece.Bay
const Y=Vector3.UP
var geometry={}
var paint:ShaderMaterial
var joint:ShaderMaterial
var weather_code=Vector4(-1.,-1.,-1.,-1.)

func prepare(book):
	if paint:return
	paint=ShaderMaterial.new()
	paint.resource_name="Rail/Timber and ballast"
	paint.shader=Shader.new()
	paint.shader.code=FileAccess.get_file_as_string("res://track_bed.gdshader")
	for id in ["scree","ash","steel","powder"]:book.load_pair(id)
	paint.set_shader_parameter("chips",book.pigments.scree)
	paint.set_shader_parameter("relief",book.grain.scree)
	paint.set_shader_parameter("fibre",book.pigments.ash)
	paint.set_shader_parameter("oxide",book.pigments.steel)
	paint.set_shader_parameter("powder",book.pigments.powder)
	joint=paint.duplicate()
	joint.resource_name="Rail/Branch"
	joint.set_shader_parameter("siding",true)
	for k in [Bay.NORMAL,Bay.DECK,Bay.POINTS]:
		geometry[k]=Piece.new().build(k)
	geometry[Bay.SIDING]=geometry[Bay.NORMAL]

func weather(shift):
	if not paint:return
	var code=Vector4(shift.season,shift.snow_depth,shift.wetness,shift.ice)
	if code==weather_code:return
	weather_code=code
	paint.set_shader_parameter("weather",code)
	joint.set_shader_parameter("weather",code)

# Orient each panel about its two running ends. A slope in the first
# column places both endpoints at their sampled height. The custom
# channels store the tangent change and crossfall at each end.
static func add(rows:Array,a:Vector3,b:Vector3,left:Vector3,right:Vector3):
	var step=b-a
	var forward=Vector3(step.x,0.,step.z).normalized()
	var side=forward.cross(Y)
	assert(side.length_squared()>.99)
	var tr=Transform3D(Basis(step/Piece.STEP,Y,side),(a+b)*.5)
	var joins=Color(forward.dot(left),forward.dot(right),left.y,right.y)
	rows.append([tr,joins])

func mount(parent:Node3D,items:Array,mode:int,reach=0.):
	if items.is_empty():return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=geometry[mode]
	mm.instance_count=items.size()
	mm.buffer=preload("res://herb_survey.gd").packed(items)
	var node=MultiMeshInstance3D.new()
	node.name=["Ties","Crossing","Siding","Points"][mode]
	node.multimesh=mm
	node.extra_cull_margin=.34
	node.material_override=joint if mode==Bay.SIDING or mode==Bay.POINTS else paint
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end=reach
	parent.add_child(node)

# Two sidings keep their original stop positions and continuous collider.
# Close the previous unlaid length at each end of the freight yard.
func straight(parent:Node3D,a:Vector3,b:Vector3,deck:float,reach=0.):
	var n=maxi(1,roundi(a.distance_to(b)/Piece.STEP))
	var side=(b-a).cross(Y).normalized()
	var rows=[]
	var boards=[]
	var prev=a
	var mid=(a+b)*.5
	for i in n:
		var next=a.lerp(b,float(i+1)/n)
		var crossing=deck>0. and ((prev+next)*.5).distance_to(mid)<deck
		add(boards if crossing else rows,prev,next,side,side)
		prev=next
	mount(parent,rows,Bay.NORMAL,reach)
	mount(parent,boards,Bay.DECK,reach)
