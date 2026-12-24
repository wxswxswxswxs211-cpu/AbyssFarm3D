extends Node3D
# Independent actor, shader overrides and skeleton. Never modify the cached
# survivor meshes: the player can be using the same source in this scene.
const Motion=preload("res://stride.gd")
const COATS=["475957","b8b6a1","bf672c","795963","677597","9d8652"]
const WIDTH=[1.0,.91,1.25,.96,1.08,.94]
const DIRECTION=[1.,-1.,1.,-1.,1.,1.]
var kind=0
var actor:Node3D
var sk:Skeleton3D
var gait=Motion.new()
var cycle=0.
var clock=0.
var blend=0.
var head_id:int
var at_rest=false
var cuts=0
var low=false
var attack=""
var pieces=[]
var cloth=[]

func setup(g):
	actor=g.zone.make_asset("mira" if kind in [1,3] else "ilya")
	add_child(actor)
	actor.rotation.y=PI
	actor.scale=Vector3(WIDTH[kind],1.,.89 if kind==1 else 1.12 if kind==2 else 1.)
	sk=actor.find_children("*","Skeleton3D",true,false)[0]
	gait.sk=sk
	for i in sk.get_bone_count():
		var key=sk.get_bone_name(i)
		gait.bones[key]=i
		gait.rest[key]=sk.get_bone_global_rest(i)
	head_id=gait.bones.head
	var shader=Shader.new()
	shader.code=FROST
	var body=actor.find_children("*","MeshInstance3D",true,false)[0]
	body.mesh=bind_fabric(body.mesh)
	var summer=body.find_blend_shape_by_name("Summer")
	if kind==1 and summer>=0:body.set_blend_shape_value(summer,.82)
	var fade=StandardMaterial3D.new()
	fade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	fade.albedo_color=Color(0,0,0,0)
	for j in body.mesh.get_surface_count():
		var base=body.mesh.surface_get_material(j)
		var key=base.resource_name
		if key=="Wool" and kind!=2:
			body.set_surface_override_material(j,fade)
			continue
		var mat=ShaderMaterial.new()
		cloth.append(mat)
		mat.shader=shader
		mat.set_shader_parameter("atlas",base.albedo_texture)
		mat.set_shader_parameter("variant",kind)
		mat.set_shader_parameter("coat",Color(COATS[kind]))
		var region=0
		match key:
			"Face":region=1
			"Gloves":region=2
			"Shirt","Jacket":region=3
			"Forearm":region=2 if kind==1 else 3
			"Shin","Shorts":region=4
		mat.set_shader_parameter("region",region)
		body.set_surface_override_material(j,mat)

func bind_fabric(source:ArrayMesh)->ArrayMesh:
	# Godot skinning precedes vertex(). Store the uniform's pattern in
	# rest space so the stripes and stains stay sewn to a moving sleeve.
	var out=ArrayMesh.new()
	out.blend_shape_mode=source.blend_shape_mode
	for i in source.get_blend_shape_count():
		out.add_blend_shape(source.get_blend_shape_name(i))
	for i in source.get_surface_count():
		var arrays=source.surface_get_arrays(i)
		var surface=source.surface_get_material(i)
		var fabric=PackedColorArray()
		for v in arrays[Mesh.ARRAY_VERTEX]:
			fabric.append(Color(v.x*.65+.5,v.y*.5,v.z+.5))
		arrays[Mesh.ARRAY_COLOR]=fabric
		out.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays,source.surface_get_blend_shape_arrays(i))
		out.surface_set_material(i,surface)
	return out

func set_cuts(mask:int,crawl:bool,action:String):
	cuts=mask;low=crawl;attack=action
	for mat in cloth:mat.set_shader_parameter("cuts",cuts)

func joint(bone:String)->Vector3:
	return sk.to_global(gait.pose(bone).origin)

# The scene mesh stays shared with the survivor. Only the individual
# material knows which sleeve or trouser leg has been lost.
func shed(bit:int,g):
	var sleeve=bit<4
	var suffix="_r" if bit in [1,4] else "_l"
	var from=joint(("upperarm" if sleeve else "thigh")+suffix)
	var to=joint(("hand" if sleeve else "foot")+suffix)
	var piece=Node3D.new()
	add_child(piece);piece.top_level=true
	piece.global_position=(from+to)*.5
	piece.global_basis=Basis(Quaternion(Vector3.UP,to.direction_to(from)))
	var length_m=maxf(from.distance_to(to),.32)
	var r=.075 if sleeve else .099
	for j in 3:
		var seg=MeshInstance3D.new()
		var mesh=CylinderMesh.new()
		mesh.radial_segments=7;mesh.rings=0
		mesh.top_radius=r*(1. if j==0 else .82)
		mesh.bottom_radius=r*(.72 if j==1 else .89)
		mesh.height=.51*length_m if j<2 else .145
		seg.mesh=mesh
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("312f29") if j==2 else Color(COATS[kind]).darkened(.33) if sleeve else Color("403d37")
		seg.material_override=mat
		piece.add_child(seg)
		seg.position.y=(.25-.5*j)*length_m if j<2 else -.5*length_m-.054
	var push=global_basis.x*(.77 if suffix=="_r" else -.77)
	var end=piece.global_position+push*.55
	var floor_hit=g.cast(end+Vector3.UP,end+Vector3.DOWN*2.)
	pieces.append({"node":piece,"v":push+Vector3.UP*.76,"age":0.,"ground":floor_hit.get("position",global_position).y+r})

func fall_pieces(dt:float):
	for part in pieces.duplicate():
		var node=part.node
		part.age+=dt
		if part.age>6.:
			pieces.erase(part);node.free()
		elif node.global_position.y>part.ground:
			part.v.y-=12.*dt
			node.global_position+=part.v*dt
			node.rotate_z(dt*4.)
			if node.global_position.y<=part.ground:
				node.global_position.y=part.ground
				node.rotation=Vector3(0.,node.rotation.y,PI*.5)

func head_point()->Vector3:
	# Offset from the base of the skull in rest space, advancing with
	# every lurch, flinch and head turn.
	var at:Transform3D=sk.get_bone_global_pose(head_id)
	var offset=Vector3(0.,1.66,-.036)-gait.rest.head.origin
	return sk.to_global(at.origin+at.basis*gait.rest.head.basis.inverse()*offset)

func pose(state:String,phase:float,speed:float,dt:float):
	if at_rest and state=="dead" and phase>=1.:return
	sk.reset_bone_poses()
	var p=clampf(phase,0.,1.)
	if low or kind==5:
		ground_gait(state,p,speed,dt)
		at_rest=state=="dead" and p>=1.
		return
	if state=="dead":
		collapse(p)
		at_rest=p>=1.
		return
	at_rest=false
	clock+=dt
	var running=kind==1 and speed>1.9
	var steps=Motion.JOG if running else Motion.WALK
	blend=move_toward(blend,1. if state=="chase" and speed>.1 else 0.,dt*6.)
	var cadence=clampf(speed/(2.06 if running else 1.27),.44,2.03)
	cycle=fposmod(cycle+dt*blend*cadence,1.)
	var stride=cycle+.038*sin(cycle*TAU) if kind==0 else cycle
	var sway=sin(stride*TAU)*blend
	var breath=sin(clock*(2.42+kind*.45))
	var hunch=[10.,15.,7.,18.][kind]+breath*1.7+blend*2.5
	var bank=([4.,-2.,1.,-7.][kind]+sway*3.)*DIRECTION[kind]
	var twist=cos(stride*TAU)*blend*7.
	var recoil=sin(PI*pow(p,.57)) if state=="stagger" else 0.
	var wind=0.
	var strike=0.
	if state=="strike":
		wind=smoothstep(0.,.35,p)*(1.-smoothstep(.37,.59,p))
		strike=smoothstep(.36,.6,p)*(1.-smoothstep(.67,1.,p))
	hunch+=-16.*wind+22.*strike-25.*recoil
	if attack=="撕咬":hunch+=17.*strike
	bank+=-8.*wind+5.*strike+9.*recoil
	twist+=(32.*wind-24.*strike)*DIRECTION[kind] if kind!=2 else 0.
	gait.body(.916,hunch,twist,bank)
	var twitch=sin(clock*11.3)*pow(maxf(0.,cos(clock*1.88)),8.)
	var tilt=deg_to_rad(hunch*.42+5.*twitch+7.*breath-14.*recoil)
	gait.place("head",Basis(Vector3.BACK,deg_to_rad(-bank-5.+6.*twitch))*Basis(Vector3.RIGHT,tilt))
	for s in ["_r","_l"]:
		var side=1. if s=="_l" else -1.
		var t=stride+(.5 if side>0. else 0.)
		var limp=.65 if kind==0 and side>0. else 1.
		var thigh=lerpf(6.+side*8.,gait.sample(steps.thigh,t)*limp,blend)
		var knee=lerpf(12.,gait.sample(steps.knee,t)*limp,blend)
		var foot=gait.sample(steps.shoe,t)*blend*limp
		var bend=wind*13.+strike*11.+recoil*10.
		gait.limb(s,thigh+bend,knee+2.*bend,foot,0.,0.,-.065 if kind==2 else -.018)
		var front=side*DIRECTION[kind]<0. if not cuts&3 else side>0. if cuts&1 else side<0.
		var reach=([37.,6.,17.,46.][kind] if front else [3.,24.,10.,7.][kind])+breath*4.
		reach+=blend*cos(t*TAU)*(-31. if running else -15.)
		var elbow=[27.,61.,18.,35.][kind]+twitch*5.
		if attack=="撕咬":
			reach+=12.*wind+17.*strike
		elif front or kind==2:
			reach=lerpf(reach,142. if kind==2 else -32.,wind)
			reach=lerpf(reach,79. if kind==2 else 87.,strike)
			elbow=lerpf(lerpf(elbow,49.,wind),9.,strike)
		else:
			reach+=30.*wind-29.*strike
		reach-=recoil*18.
		var flare=([.21,.17,.34,.22][kind]+wind*(.34 if kind==2 else 1.3)+recoil*.57)*(1.-.81*strike)
		gait.point("upperarm"+s,"lowerarm"+s,gait.axis(reach,side*flare))
		gait.point("lowerarm"+s,"hand"+s,gait.axis(reach+elbow,-side*(.24+.18*wind)))
		gait.point("hand"+s,"ring_01"+s,gait.axis(reach+elbow-22.+breath*6.,-side*.17))
	gait.adjust_sole(.004)

func ground_gait(state:String,p:float,speed:float,dt:float):
	clock+=dt
	blend=move_toward(blend,1. if speed>.06 else 0.,dt*7.)
	cycle=fposmod(cycle+dt*speed/(.95 if low else 1.68),1.)
	var pulse=sin(cycle*TAU)*blend
	var bounce=cos(cycle*TAU*2.)*blend
	var bite=sin(PI*smoothstep(.24,.96,p)) if state=="strike" else 0.
	var recoil=sin(PI*p) if state=="stagger" else 0.
	var drop=smoothstep(.04,.76,p) if state=="dead" else 0.
	var y=.157+.012*bounce if low else .562+.053*bounce+.13*bite
	var lean=64. if low else 83.
	y=lerpf(y,.134,drop)
	gait.body(y,lerpf(lean+2.*sin(clock*4.)-13.*recoil-9.*bite,91.,drop),pulse*8.,5.*pulse)
	var pelvis=gait.pose("pelvis")
	pelvis.origin.z+=-.28+.22*bite-.12*recoil
	sk.set_bone_global_pose(gait.bones.pelvis,pelvis)
	gait.place("head",Basis(Vector3.RIGHT,deg_to_rad(22.+bite*26.+drop*57.))*Basis(Vector3.UP,.75*drop))
	for s in ["_r","_l"]:
		var side=1. if s=="_l" else -1.
		var swing=side*pulse
		var lift=blend*maxf(0.,side*cos(cycle*TAU))
		var hip=gait.pose("thigh"+s).origin
		var knee=Vector3(side*.235,.11+.105*lift,hip.z+(-.31 if low else .14)+swing*.13)
		gait.point("thigh"+s,"calf"+s,knee-hip)
		var shin=gait.pose("calf"+s).origin
		gait.point("calf"+s,"foot"+s,Vector3(side*.225,.09+.123*lift,shin.z-.36)-shin)
		gait.place("foot"+s,Basis(Vector3.RIGHT,1.39 if low else .56))
		var shoulder=gait.pose("upperarm"+s).origin
		var elbow=Vector3(side*.322,maxf(.082,shoulder.y-.204),shoulder.z-.074-.13*swing)
		gait.point("upperarm"+s,"lowerarm"+s,elbow-shoulder)
		var lower=gait.pose("lowerarm"+s).origin
		var hand=Vector3(side*.232,.069+.12*lift,lower.z+(.24 if low else .12)-.145*swing)
		gait.point("lowerarm"+s,"hand"+s,hand-lower)
		gait.point("hand"+s,"ring_01"+s,gait.axis(78.,-side*.18))

func collapse(p):
	# Knees fold before the hips drop. The back and head settle onto the
	# ground at different times; a late heel slide leaves the legs uneven.
	var fall=smoothstep(.09,.83,p)
	var knee=sin(PI*smoothstep(0.,.86,p))
	var bounce=sin(PI*smoothstep(.76,.95,p))
	var side=DIRECTION[kind]
	var angle=lerpf(10.,-90.,smoothstep(.04,.83,p))+bounce*5.
	var y=lerpf(.927,.165,fall)-.078*knee
	gait.place("pelvis",Basis(Vector3.RIGHT,-PI*.5*fall),Vector3(0,y-gait.rest.pelvis.origin.y,-.38*fall))
	for part in ["spine_01","spine_02","spine_03"]:
		gait.place(part,Basis(Vector3.RIGHT,deg_to_rad(angle))*Basis(Vector3.BACK,deg_to_rad(knee*side*11.)))
	gait.place("neck_01",Basis(Vector3.RIGHT,deg_to_rad(angle)))
	gait.place("head",Basis(Vector3.RIGHT,deg_to_rad(angle+9.*fall))*Basis(Vector3.UP,.6*side*fall))
	for s in ["_r","_l"]:
		var sign_side=1. if s=="_l" else -1.
		var bend=19. if side==sign_side else 5.
		var thigh=lerpf(9.,90.+bend,fall)+knee*33.
		gait.limb(s,thigh,lerpf(17.,bend*2.,fall)+knee*62.,0.,0.,0.,-.16)
		# Keep the heel supported as the shoe rolls from sole to rear edge.
		# Pivot the folded leg at the hip without stretching the shin.
		var hip=gait.pose("thigh"+s)
		var leg=gait.pose("foot"+s).origin-hip.origin
		var length=Vector2(leg.y,leg.z).length()
		var ankle=.086*cos(1.54*fall)+.048*sin(1.54*fall)
		var target=asin(clampf((ankle-hip.origin.y)/length,-1.,1.))
		var correction=atan2(leg.y,leg.z)-target
		hip.basis=Basis(Vector3.RIGHT,correction*smoothstep(.03,.4,fall))*hip.basis
		sk.set_bone_global_pose(gait.bones["thigh"+s],hip)
		gait.place("foot"+s,Basis(Vector3.RIGHT,-1.54*fall))
		gait.place("ball"+s,Basis(Vector3.RIGHT,-1.54*fall))
		var spread=sign_side*(.23+.52*fall+knee*.41)
		gait.point("upperarm"+s,"lowerarm"+s,gait.axis(11.+79.*fall+knee*25.,spread))
		gait.point("lowerarm"+s,"hand"+s,gait.axis(39.+40.*fall+knee*39.,spread*.38))
		gait.point("hand"+s,"ring_01"+s,gait.axis(22.+63.*fall,spread*.46))

# The face on the shared 512 atlas is rotated, with the chin to the right.
# Quantise the stains in bind space so they follow the fabric under animation.
const FROST="""shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas:source_color,filter_nearest_mipmap;
uniform vec3 coat:source_color;
uniform int variant;
uniform int region;
uniform int cuts;
varying vec3 rest_pos;
float fleck(vec3 v) {
	v=fract(v*vec3(.113,.311,.181));
	v+=dot(v,v.yxz+23.31);
	return fract((v.x+v.z)*v.y);
}
void vertex() { rest_pos=vec3((COLOR.r-.5)/.65,COLOR.g*2.,COLOR.b-.5); }
void fragment(){
	vec3 tex=texture(atlas,UV).rgb;
	float lum=dot(tex,vec3(.32,.56,.12));
	vec3 p=rest_pos;
	if(cuts!=0){
		bool right=p.x<0.;
		if(abs(p.x)>.267 && p.y>.96 && (cuts & (right ? 1 : 2))!=0) discard;
		if(p.y<.823 && (cuts & (right ? 4 : 8))!=0) discard;
	}
	float dirt=fleck(floor(p*95.0))+fleck(floor(p*23.0))*.64;
	vec3 c=vec3(.024,.022,.019);
	vec3 rust=vec3(.115,.012,.008);
	if(region==1){
		vec2 f=floor(UV*512.)-vec2(377.,127.);
		c=mix(tex,vec3(lum),.8)*vec3(.92,.99,.81);
		float socket=length((vec2(f.x,abs(f.y))-vec2(1.,8.))/vec2(4.6,6.));
		c*=.19+.81*smoothstep(.62,1.5,socket);
		if(socket<.38)c=vec3(.53,.56,.41);
		float jaw=length((f-vec2(15.,0.))/vec2(5.2,10.));
		if(jaw<1.+.27*dirt)c=mix(c,rust,.85);
		if(jaw<.76)c=vec3(.018,.006,.005);
		if(jaw<.66 && abs(f.x-13.)<1.1 && mod(f.y,3.)>.5)c=vec3(.47,.38,.22);
		if(f.x>15. && f.x<30. && abs(f.y+5.-dirt*2.)<2.)c*=vec3(.47,.04,.02);
	}else if(region==2){
		c=vec3(.22,.19,.14)*(.45+lum);
		if(dirt>1.06 || abs(p.x)>.57)c=mix(c,rust,.75);
	}else if(region==3){
		c=coat*(.48+lum*4.0);
		if(variant==2 && (abs(p.y-1.23)<.033 || abs(p.y-1.31)<.011))c=vec3(.51,.44,.28);
		float stain=length((p.xy-vec2(-.048,1.49))/vec2(.122,.249));
		if(p.z>-.1 && stain<.55+.52*dirt)c=mix(c,rust,.82);
		if(p.z>-.1 && p.y<1.4 && abs(p.x+.1)<.012 && p.y>1.14+.087*dirt)c=mix(c,rust,.7);
	}else if(region==4){
		c=tex*vec3(.39,.38,.34)+vec3(.018);
		if(p.y<.32)c*=.52;
	}
	ALBEDO=c*(.61+.38*dirt);
	ROUGHNESS=.93;
}"""
