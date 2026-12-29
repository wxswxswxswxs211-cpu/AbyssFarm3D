extends Node3D
# Local drawing and collision for one streamed stop. No lamp, weather cap,
# rigid body or sign is registered on the permanent Station Street scene.
const SKY=preload("res://skyline.gd")
const FONT=preload("res://pixel.gd")
var zone
var parts={}
var lamps=[]
const Reveal=preload("res://window_return.gd")
var skylights=[]
var auxiliaries=[]
var caps=[]
var _elapsed=.0
var _snow=-1.
var _sun=-1.

func setup(z):
	zone=z

func bucket(mat):
	if not parts.has(mat):parts[mat]=[]
	return parts[mat]

func box(p:Vector3,size:Vector3,mat,solid:="",yaw:=.0):
	var frame=Basis(Vector3.UP,yaw)
	bucket(mat).append(Transform3D(frame.scaled_local(size),p))
	if not solid.is_empty():block(p,size,solid,frame)

func block(p:Vector3,size:Vector3,surface:="metal",frame:=Basis.IDENTITY):
	var collider=zone.collide(self,p,size)
	collider.basis=frame
	collider.set_meta("surface",surface)

func strut(a:Vector3,b:Vector3,width:float,mat):
	SKY.bar(bucket(mat),a,b,width)

func tube(p:Vector3,r:float,h:float,mat,solid:=false,axis:=Vector3.UP):
	var m=MeshInstance3D.new()
	var cylinder=CylinderMesh.new()
	cylinder.height=h
	cylinder.top_radius=r
	cylinder.bottom_radius=r
	cylinder.radial_segments=14
	cylinder.rings=0
	m.mesh=cylinder
	m.material_override=mat
	add_child(m)
	m.position=p
	m.basis=Basis(Quaternion(Vector3.UP,axis.normalized()))
	if solid:drum_body(p,r,h,m.basis)

func drum_body(p:Vector3,r:float,h:float,axes:=Basis.IDENTITY):
	var ob=StaticBody3D.new()
	ob.set_meta("surface","metal")
	add_child(ob)
	ob.transform=Transform3D(axes,p)
	var c=CollisionShape3D.new()
	c.shape=CylinderShape3D.new()
	c.shape.height=h
	c.shape.radius=r
	ob.add_child(c)

func prop(id,p,h,yaw:=.0,solid:=true):
	return zone.fit(id,self,p,h,yaw,solid)

func sign_text(text,p:Vector3,height:float,col:="e9ddbd",angle:=.0):
	var lab=Label3D.new()
	FONT.sign(lab,text,height)
	lab.modulate=Color(col)
	lab.visibility_range_end=clampf(height*110.,12.,140.)
	lab.position=p
	lab.rotation.y=angle
	add_child(lab)

func lamp_head(at,yaw,span,tint,power,distance):
	var light=zone.lanterns.mount(self,at,yaw,span,tint,power,distance)
	if light:lamps.append([light,power,0.])

func opening(at:Vector3,inward:Vector3,width:float):
	skylights.append(Reveal.hang(self,at,inward,width))

# The evacuation aisle remains powered through a night shift. Secondary
# fittings are on a separate, dimmed circuit.
func corridor_lamp(at,tint,power,standby):
	var beam=OmniLight3D.new()
	beam.position=at
	beam.light_color=Color(tint)
	beam.omni_range=4.92
	beam.distance_fade_enabled=true
	beam.distance_fade_begin=21.
	beam.distance_fade_length=10.
	beam.light_specular=.594
	add_child(beam)
	auxiliaries.append([beam,power,standby])

func lamp(at:Vector3,col,reach:float,power:float,minimum:=0.):
	var l=OmniLight3D.new()
	l.light_color=Color(col)
	l.omni_range=reach
	l.position=at
	l.shadow_enabled=false
	l.distance_fade_enabled=true
	l.distance_fade_begin=minf(65.,reach*5.)
	l.distance_fade_length=14.
	add_child(l)
	lamps.append([l,power,minimum])

func finish():
	for mat in parts:
		SKY.batch(self,parts[mat],mat)
		var batch=get_child(-1)
		if mat.has_meta("snow_cap"):
			caps.append(batch)
		elif not mat.emission_enabled:
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parts.clear()
	update_weather()

func _process(dt):
	_elapsed+=dt
	if _elapsed<.25:return
	_elapsed=.0
	update_weather()

func update_weather():
	var shift=zone.shift
	Reveal.expose(skylights,shift)
	if _sun!=shift.daylight:
		_sun=shift.daylight
		var brightness=1.-smoothstep(.13,.75,_sun)
		for pair in lamps:pair[0].light_energy=pair[1]*maxf(pair[2],brightness)
		for pair in auxiliaries:pair[0].light_energy=pair[1]*lerpf(1.,pair[2],brightness)
	if _snow!=shift.snow_depth:
		_snow=shift.snow_depth
		for mesh in caps:mesh.visible=_snow>=.013
