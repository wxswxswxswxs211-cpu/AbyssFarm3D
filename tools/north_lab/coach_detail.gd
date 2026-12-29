extends Node3D
# Near bodywork in road space. All stock, moving and wrecked copies use
# the same five mesh sets, the same glass and one packed gauge/mask sheet.
const Book=preload("res://convoy_catalog.gd")
var layout={}
const FINISH=preload("res://coach_finish.gdshader")
const GLAZING=preload("res://coach_glass.gdshader")
const IMPACT=preload("res://impacts.gd").SURFACE_LAYER
# Wheel lateral distance, radius, front and rear axles; seat depth,
# paint variations. The far rigs keep their original light footprint.
const SPECS={
	"car":[.8675,.316,-1.309,1.141,.013,["d9d3bd","bdb5a5","bbc1bf"]],
	"quay_renault":[.766,.321,-1.456,1.191,.024,["4a5363","4e596b","52474b"]],
	"quay_bmw":[.753,.322,-1.458,1.171,.122,["9aa8b7","9b9fa4","737f92"]],
	"quay_porsche":[.6835,.311,-1.181,1.117,.146,["296053","2a5146","36645f"]],
	"quay_estate":[.82,.33,-1.39,1.39,.0,["b5b5a8","bcbcb3","abaea6"]]}
const RAKE=-.287
const ENTER=68.
const EXIT=79.
static var templates={}
static var paint:ShaderMaterial
static var glass:ShaderMaterial
var profile
var panels={}
var wheels=[]
var far=[]
var dye:Vector4
var indicators=Vector4.ZERO
var drop=.0
var close=false
var loaded=false
var kind=""

static func shapes(id):
	if templates.has(id):return templates[id]
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	var status=doc.append_from_file("res://art/press_"+id+".glb",state)
	if status!=OK:return {}
	var root=doc.generate_scene(state)
	var pack={}
	var levels=preload("res://detail_levels.gd").new()
	levels.load_for("press_"+id)
	for n in root.find_children("*","MeshInstance3D",true,false):
		pack[String(n.name)]=[levels.restore(n),n.position]
	root.free()
	if not pack.has("Hull") or (id!="tender" and not pack.has("Wheel")):return {}
	templates[id]=pack
	return pack

static func inks():
	if paint:return
	paint=ShaderMaterial.new()
	paint.shader=FINISH
	glass=ShaderMaterial.new()
	glass.shader=GLAZING
	# The colour pass reads opaque geometry. Blend over that pass.
	glass.render_priority=1
	var cache=preload("res://shore_materials.gd").new()
	var data=cache.image("motor_sheet")
	for mat in [paint,glass]:mat.set_shader_parameter("surface_map",data)
	for k in ["steel","leather","cloth","rubber"]:
		paint.set_shader_parameter(k,cache.image(k+"_nr"))

func fit(owner_node,id,slot,low,pose=Transform3D.IDENTITY,black=false):
	name="Coachwork"
	transform=pose
	kind=id
	far=low
	if not SPECS.has(id):layout=Book.data(id)
	profile=SPECS[id] if layout.is_empty() else layout.profile
	drop=profile[4]
	var tone=Color(profile[5][absi(slot)%3])
	dye=Vector4(tone.r,tone.g,tone.b,.135*(absi(slot)%7))
	indicators.z=1. if black else 0.
	indicators.w=absi(slot)%8
	owner_node.add_child(self)
	visible=false
	var pack=shapes(id)
	if pack.is_empty():
		set_process(false)
		return
	inks()
	for k in pack:
		if k in ["Wheel","Caliper"]:continue
		var part=add_piece(pack[k],k)
		if k.ends_with("_Glass"):continue
		panels[k]=part
	for k in panels:
		var pane=get_node_or_null(k+"_Glass")
		if pane:
			pane.reparent(panels[k],false)
			pane.transform=Transform3D.IDENTITY
	if layout.get("category")=="bike":
		for k in ["Speed","Tacho"]:panels[k].reparent(panels.Steering)
	for i in Book.wheels(slot):
		var wheel=add_piece(pack.Wheel,"Wheel"+str(i))
		var z=profile[2+i/2] if layout.is_empty() else layout.axles[i if layout.category=="bike" else i/2]
		var h=Vector3(profile[0]*(-1. if i%2==0 else 1.),profile[1],z)
		var aim=Basis(Vector3.UP,PI if i%2==0 and profile[0]!=0. else .0)
		var caliper=add_piece(pack.Caliper,"Caliper"+str(i))
		wheels.append([wheel,h,aim,caliper])
	loaded=true
	spin(0.,0.)
	display(.0,.0,false)
	if black:scorch()
	focus()

func add_piece(source,label):
	var mesh=MeshInstance3D.new()
	mesh.name=label
	mesh.mesh=source[0]
	mesh.position=source[1]
	var pane=label.ends_with("_Glass")
	mesh.material_override=glass if pane else paint
	if pane:
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		mesh.layers|=IMPACT
		mesh.set_instance_shader_parameter("model_offset",mesh.position)
		mesh.set_instance_shader_parameter("lacquer",dye)
		mesh.set_instance_shader_parameter("signals",indicators)
	add_child(mesh)
	return mesh

func scorch():
	indicators.z=1.
	for item in panels.values():
		item.set_instance_shader_parameter("signals",indicators)
		for pane in item.get_children():pane.hide()
	for row in wheels:
		row[0].set_instance_shader_parameter("signals",indicators)
		row[3].set_instance_shader_parameter("signals",indicators)
		row[1].y=profile[1]*.92
		row[0].set_instance_shader_parameter("axle",1.)
		row[3].set_instance_shader_parameter("axle",1.)
	spin(0.,0.)

func focus():
	var camera=get_viewport().get_camera_3d()
	if not camera:return
	distance_lod(camera.global_position.distance_squared_to(global_position))

func distance_lod(d2):
	var r=EXIT if close else ENTER
	if far.is_empty():r=384. if close else 356.
	var pick=loaded and d2<=r*r
	if pick==close:return
	close=pick
	visible=close
	for n in far:n.visible=not close

func _process(_dt):
	if get_parent().is_visible_in_tree():focus()

func lid(index,motion):
	if loaded:panels["Hatch" if index else "Bonnet"].transform=motion

func swing(index,angle):
	if loaded:panels["Leaf"+str(index)].rotation.y=angle

func turn(steer):
	if not loaded:return
	if layout.get("category")=="bike":
		panels.Steering.rotation.y=-steer
		return
	if layout.get("category")=="boat":
		panels.Steering.rotation.z=steer*2.1
		if panels.has("Propeller"):panels.Propeller.rotation.y=-steer
		return
	var tilt=Basis(Vector3.RIGHT,RAKE)
	panels.Steering.basis=tilt*Basis(Vector3.BACK,steer*3.24)*tilt.transposed()

func spin(roll,steer,counter=Transform3D.IDENTITY,supports=[0.,0.,0.,0.],axles=null):
	if layout.get("category")=="boat" and panels.has("Propeller"):
		panels.Propeller.basis=Basis(Vector3.UP,-steer)*Basis(Vector3.BACK,roll)
	for i in wheels.size():
		var hub=wheels[i]
		var index=i*2 if layout.get("category")=="bike" else i
		var angle=axles.steering[index] if axles and index<2 else steer
		var dir=Basis(Vector3.UP,-angle if index<2 else .0)
		# The detailed wheels live below the scaled body. Convert spring
		# travel from road metres to local units before applying it.
		var scale_at=profile[1]/axles.radius if axles else 1.
		var mount=counter
		mount.origin*=scale_at
		var bearing=mount*Transform3D(dir,hub[1]+Vector3.UP*(supports[index] if supports.size()>index else 0.)*scale_at)
		hub[0].transform=bearing*Transform3D(Basis(Vector3.RIGHT,axles.rolls[index] if axles else roll)*hub[2],Vector3.ZERO)
		hub[3].transform=bearing*Transform3D(hub[2],Vector3.ZERO)
		hub[3].visible=hub[0].visible

func display(speed,rpm,lamps,stop=false):
	if not loaded:return
	var needle=layout.get("dial_axis",Vector3.BACK)
	panels.Speed.basis=Basis(needle,lerpf(2.30,-2.30,clampf(absf(speed)*3.6/240.,.0,1.)))
	panels.Tacho.basis=Basis(needle,lerpf(2.30,-2.30,clampf(rpm/8000.,.0,1.)))
	if indicators.x==float(lamps) and indicators.y==float(stop):return
	indicators.x=float(lamps)
	indicators.y=float(stop)
	for k in ["Hull","Saloon","Hatch"]:
		panels[k].set_instance_shader_parameter("signals",indicators)
