extends RefCounted
# One transient ring for all four wheels. No additional nodes per mark.
const LIMIT=1408
const TREAD=.202
const STYLE=preload("res://tyre_trace.gdshader")
var ink
var sheet
var mark
var cursor=0
var elapsed=0.
var expiry=0.
var placed=0
var counts=[0,0,0,0]
var last=[null,null,null,null]
var marked_at=[null,null,null,null]
var max_gap=0.
var paint=0
var direction=0.
var terrain=-1

func setup(parent):
	ink=ShaderMaterial.new()
	ink.shader=STYLE
	var patch=PlaneMesh.new()
	patch.size=Vector2.ONE
	patch.material=ink
	sheet=MultiMesh.new()
	sheet.transform_format=MultiMesh.TRANSFORM_3D
	sheet.use_custom_data=true
	sheet.instance_count=LIMIT
	sheet.visible_instance_count=0
	sheet.mesh=patch
	mark=MultiMeshInstance3D.new()
	mark.name="TyreTraces"
	mark.multimesh=sheet
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mark)

func detach():
	last.fill(null)
	direction=0.

func reset():
	detach()
	if sheet:sheet.visible_instance_count=0
	cursor=0;elapsed=0.;expiry=0.;paint=0
	marked_at.fill(null)
	if ink:ink.set_shader_parameter("seconds",0.)

func tick(dt):
	if expiry<=0.:return
	expiry-=dt;elapsed+=dt
	if expiry<=0.:
		reset()
		return
	ink.set_shader_parameter("seconds",elapsed)

func line(i,a:Vector3,b:Vector3,level,road):
	var motion=b-a
	var span=motion.length()
	if span<.078:return
	last[i]=b
	# A teleport, stream boundary or missed support cannot draw a connector.
	if span>.58 or absf(motion.y)>.185:return
	var axis=motion/span
	var across=Vector3.UP.cross(axis).normalized()
	var up=axis.cross(across)
	if up.y<.87:return
	var frame=Basis(across*TREAD,up,axis*(span+.016))
	# Front/rear tread may overlap in a straight stop. Keep one pair a
	# millimetre apart to avoid drawing two patterns on the same plane.
	var pose=Transform3D(frame,(a+b)*.5+up*(.012 if i<2 else .0135))
	if not sheet:return
	sheet.set_instance_transform(cursor,pose)
	sheet.set_instance_custom_data(cursor,Color(elapsed,level,float(road),0.))
	cursor=(cursor+1)%LIMIT
	paint=mini(paint+1,LIMIT)
	if sheet.visible_instance_count!=paint:sheet.visible_instance_count=paint
	expiry=52.
	counts[i]+=1;placed+=1
	max_gap=maxf(max_gap,span)
	marked_at[i]=b

func stamp(points,lock_amount,slide_amount,road,sign_):
	if terrain!=road or direction!=sign_:
		detach();terrain=road;direction=sign_
	for i in 4:
		var power=maxf(lock_amount*(1. if i<2 else .70),slide_amount*(.63 if i<2 else 1.))
		if power<.13:
			last[i]=null
			continue
		var point=points[i]
		if last[i]==null:
			last[i]=point
			continue
		line(i,last[i],point,clampf(.2+.68*power,.16,.91),road)
