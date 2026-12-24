extends RefCounted
const CUTS=["短发","齐肩","束发"]
const GROOM_TOOLS=["scissors","scissors_upper","knife"]
const STUBBLE_AT=14400.
const TOP=["435b65","965240","777d57"]
const BOTTOM=["303b40","504138","373e54"]
var profiles=[{"hair":0,"shirt":0,"face":[0.,0.,0.],"age":0.,"trim":0.},{"hair":1,"shirt":1,"face":[.85,.5,.45],"age":0.,"trim":0.}]
var g
var socket_frame:Basis
var hair:Node3D
var beard:Node3D
var head:Node3D
var fade=StandardMaterial3D.new()
var face_mat=ShaderMaterial.new()
var patterns={}
func init(game):
	g=game
	fade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	fade.albedo_color=Color(0,0,0,0)
	face_mat.shader=Shader.new()
	face_mat.shader.code="""shader_type spatial;
	render_mode cull_disabled;
	uniform bool mira;
	uniform vec3 complexion:source_color=vec3(1.0);
	uniform sampler2D atlas:source_color,filter_nearest_mipmap;
	void fragment(){
		vec3 tex=texture(atlas,UV).rgb;
		vec2 xy=UV*512.;
		float v=length((xy-vec2(396.,128.))/vec2(19.,28.));
		if(v<1. && xy.x>385.0) {
			vec3 clean=vec3(.53,.283,.19)*(.97+.07*cos(xy.y*4.)+.17*(1.-v));
			tex=mix(tex,clean,smoothstep(385.,390.,xy.x)*(mira?.97:.78));
			vec2 lips=(xy-vec2(391.8,127.5))/vec2(1.2,6.4);
			if(length(lips)<1.)tex=mix(tex,vec3(.255,.058,.036),mira?.73:.54);
		}
		if(mira && xy.x>368. && xy.x<385. && abs(xy.y-127.5)<19.){
			float d = abs(xy.y-127.5);
			if (abs(xy.x-378.5)<1.65 && abs(d-8.0)<4.5)tex=vec3(.265,.159,.1);
			if (abs(xy.x-378.0)<1.68 && abs(d-8.0)<2.3)tex=vec3(.036,.028,.019);
			if (abs(xy.x-376.8)<.8 && abs(d-8.0)<5.)tex=vec3(.06,.042,.035);
		}
		ALBEDO=tex*complexion;
	}"""
func profile():
	return profiles[int(g.female)]

# The GLBs combine a fitted shirt and bare calves in one Summer morph.
# Split at surface boundaries, including the matching shoe and shorts
# edge vertices. Keep the source mesh intact for all other actors.
func workwear(src:ArrayMesh,summer:int)->ArrayMesh:
	if patterns.has(src):return patterns[src]
	var copy=ArrayMesh.new()
	copy.blend_shape_mode=src.blend_shape_mode
	for i in src.get_blend_shape_count():copy.add_blend_shape(src.get_blend_shape_name(i))
	if summer>=0:copy.add_blend_shape("BareLegs")
	for j in src.get_surface_count():
		var a=src.surface_get_arrays(j)
		var shapes=src.surface_get_blend_shape_arrays(j)
		var mat=src.surface_get_material(j)
		var part=mat.resource_name
		if summer>=0:
			var neutral=shapes[summer].duplicate()
			for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
				if neutral[channel]==null:continue
				if src.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
					neutral[channel]=a[channel]
				else:
					neutral[channel]=neutral[channel].duplicate()
					if channel==Mesh.ARRAY_TANGENT:neutral[channel].fill(0.)
					else:neutral[channel].fill(Vector3.ZERO)
			if part in ["Shorts","Shin","Shoes"]:
				shapes.append(shapes[summer])
				shapes[summer]=neutral
			else:shapes.append(neutral)
		# Rest coordinates survive skinning, so the seams follow the knee
		# in a crouch and the cuff never slides over the hand.
		if part in ["Shin","Shorts","Forearm"] or part.begins_with("Rescue_"):
			var coords=PackedColorArray()
			for v in a[Mesh.ARRAY_VERTEX]:
				coords.append(Color(absf(v.x),v.y*.5,v.z+.5))
			a[Mesh.ARRAY_COLOR]=coords
		copy.add_surface_from_arrays(src.surface_get_primitive_type(j),a,shapes)
		copy.surface_set_material(j,mat)
	patterns[src]=copy
	return copy

func attach(socket):
	head=socket
	var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	for body in [g.skin,hands]:
		body.mesh=workwear(body.mesh,body.find_blend_shape_by_name("Summer"))
	var frame=g.rig.get_bone_global_rest(g.rig.find_bone("head")).basis.inverse()
	socket_frame=frame
	hair=Node3D.new();socket.add_child(hair);hair.basis=frame
	for name in ["haircrop","hairbob","hairtail"]:
		var a=g.zone.make_asset(name);hair.add_child(a)
	beard=g.zone.make_asset("beard");socket.add_child(beard);beard.basis=frame
	dress()
func grow(dt):
	var p=profile()
	p.age=minf(259200.,p.age+dt);p.trim=minf(259200.,p.trim+dt)
	var factor=clampf(p.age/172800.,0.,1.)
	hair.basis=socket_frame*Basis.from_scale(Vector3(1.,1.+factor*.26,1.))
	hair.position=hair.basis.orthonormalized()*Vector3.DOWN*.065*factor
	var preset=g.identity.style.beard if g.identity.fitted else 0
	beard.visible=(preset>0 or (not g.female and p.trim>STUBBLE_AT)) and g.slots.mask!="face"
	beard.basis=socket_frame*Basis.from_scale(Vector3(.89+.045*preset,.49+.275*preset+p.trim/250000.,1.))
func dress():
	var p=profile()
	for i in 3:hair.get_child(i).visible=int(p.hair)==i
	grow(0)
	for node in [g.skin,g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]]:
		for j in node.mesh.get_surface_count():
			var m=node.mesh.surface_get_material(j)
			if node!=g.skin and m.resource_name not in ["Forearm","Gloves"]:continue
			match m.resource_name:
				"Hair","Wool":node.set_surface_override_material(j,fade)
				"Shirt","Jacket":node.set_surface_override_material(j,g.zone.surf(TOP[int(p.shirt)],"cloth"))
				"Forearm","Shin":node.set_surface_override_material(j,g.zone.surf("bd896e"))
				"Shorts":node.set_surface_override_material(j,g.zone.surf(BOTTOM[int(p.shirt)],"cloth"))
				"Face":
					face_mat.set_shader_parameter("mira",g.female)
					face_mat.set_shader_parameter("atlas",m.albedo_texture)
					node.set_surface_override_material(j,face_mat)
		for j in 4:
			var key=node.find_blend_shape_by_name(["Summer","Jaw","Brow","Nose"][j])
			if key>=0:node.set_blend_shape_value(key,1. if j==0 else float(p.face[j-1]))
func groom_menu(id=""):
	if g.lock!="" or g.frozen or g.play.atlas or g.creator.visible:return false
	if id=="":
		if g.active in GROOM_TOOLS and g.owns(g.active):id=g.active
		else:
			for tool in GROOM_TOOLS:
				if g.owns(tool):
					id=tool
					break
	if id not in GROOM_TOOLS or not g.owns(id):
		g.kit.info("先找到剪刀或小刀，再修剪")
		return false
	g.play.clear()
	g.ui.cut_target=""
	if not g.kit.select(id):return false
	if not g.inspection:g.toggle_bag()
	g.kit.info("用"+g.label(id)+"修剪。头发和胡须会分别重新长长。")
	return true

func groom(k):
	if g.lock!="" or g.frozen or g.play.atlas or g.creator.visible:return false
	if g.active not in GROOM_TOOLS or not g.owns(g.active):
		g.kit.info("请先手持剪刀或小刀")
		return false
	var p=profile()
	var style=g.identity.style
	if k=="crop":
		if g.slots.cap=="head":
			g.kit.info("请先摘下帽子")
			return false
		if g.identity.fitted and style.hair==0:
			g.kit.info("原造型的头发与模型连在一起，无法单独修剪")
			return false
		p.age=0.;p.hair=0;style.hair=1
		for i in 3:hair.get_child(i).visible=i==0
	elif k in ["beard","shave"]:
		if g.slots.mask=="face":
			g.kit.info("请先摘下面罩")
			return false
		if style.beard==0 and (g.female or p.trim<=STUBBLE_AT):
			g.kit.info("还没有可修剪的胡须")
			return false
		if k=="shave":
			style.beard=0;p.trim=0.
		elif style.beard>0:
			style.beard=1;p.trim=0.
		else:
			# A naturally grown beard can be shorter than the short preset.
			p.trim=STUBBLE_AT+1.
	else:return false
	grow(0.)
	g.refresh()
	g.kit.info({"crop":"已剪成短发","beard":"已修短胡须","shave":"已刮净胡须"}[k])
	return true

func edit(k):
	if g.identity.locked:
		if k==KEY_K:groom_menu()
		return
	var p=profile()
	match k:
		KEY_J:
			p.hair=(int(p.hair)+1)%3
			g.notify(CUTS[p.hair]+"   /   H 切换人物")
		KEY_T:
			p.shirt=(int(p.shirt)+1)%3
			g.notify(["雾蓝短袖","陶红短袖","苔绿短袖"][p.shirt]+"  /  短裤")
		KEY_6,KEY_7,KEY_8:
			var index=k-KEY_6
			p.face[index]=fmod(p.face[index]+.5,1.5)
			g.notify(["下颌","眉眼","鼻形"][index]+"   "+str(roundi(100*p.face[index]))+"%")
		KEY_K:
			if not g.owns("scissors") and not g.owns("scissors_upper"):g.notify("先找到剪刀");return
			p.age=0.;p.trim=0.;p.hair=0
			g.identity.style.beard=0;g.identity.style.hair=1
			g.notify("已剪短头发" if g.female else "已修剪头发和胡子")
	dress()
	g.kit.garments()
	g.identity.update()
func save_data():
	return {"at":Time.get_unix_time_from_system(),"people":profiles}
func restore(d):
	profiles=d.people
	var offline=clampf(Time.get_unix_time_from_system()-float(d.at),0.,259200.)
	for p in profiles:
		p.age=minf(259200.,p.age+offline);p.trim=minf(259200.,p.trim+offline)
