extends RefCounted
const Apparel=preload("res://field_apparel.gd")
const Visage=preload("res://visage.gd")
const FaceParts=preload("res://face_parts.gd")
const HairStyles=preload("res://hair_styles.gd")
const Body=preload("res://body_form.gd")
const CUTS=["短发","齐肩","束发"]
const GROOM_TOOLS=["scissors","scissors_upper","knife"]
const IRIS=["000000","402e23","553a2c","664932","504c36","405547","3e4d56"]
const STUBBLE_AT=14400.
const TOP=["435b65","965240","777d57"]
const BOTTOM=["303b40","504138","373e54"]
var profiles=[{"hair":0,"shirt":0,"face":[0.,0.,0.],"age":0.,"trim":0.},{"hair":1,"shirt":1,"face":[.85,.5,.45],"age":0.,"trim":0.}]
var g
var socket_frame:Basis
var hair:Node3D
var under:MeshInstance3D
var hem:MeshInstance3D
var beard:Node3D
var head:Node3D
var fade=StandardMaterial3D.new()
var face_mat=ShaderMaterial.new()
var fibre_mat=ShaderMaterial.new()
var patterns={}
func init(game):
	g=game
	fade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	fade.albedo_color=Color(0,0,0,0)
	face_mat.shader=Shader.new()
	face_mat.shader.code=FileAccess.get_file_as_string("res://portrait.gdshader")
	preload("res://skin_fields.gd").bind(face_mat)
	face_mat.set_shader_parameter("groom_map",preload("res://chin.gd").atlas())
	face_mat.set_shader_parameter("sunmarks",preload("res://skin_fields.gd").freckles())
	fibre_mat.resource_name="Cilia"
	fibre_mat.shader=Shader.new()
	fibre_mat.shader.code=face_mat.shader.code.replace("shader_type spatial;","shader_type spatial;\n#define FILAMENT")
	fibre_mat.set_shader_parameter("ciliary",preload("res://skin_fields.gd").load_field("ciliary"))

func expression(key:String,value):
	face_mat.set_shader_parameter(key,value)
	fibre_mat.set_shader_parameter(key,value)

func fix_lids(amount:float,automatic=false):
	expression("breathe",automatic)
	expression("close_lids",amount)

func profile():
	return profiles[int(g.female)]

# The GLBs combine a fitted shirt and bare calves in one Summer morph.
# Split at surface boundaries, including the matching shoe and shorts
# edge vertices. Keep the source mesh intact for all other actors.
func workwear(src:ArrayMesh,summer:int,world:bool)->ArrayMesh:
	var lined=g.kit.long_pants()
	var outer=g.kit.coat_worn()
	var origin=g.identity.portrait_key() if world else 0
	var item=g.encounter.remains.wardrobe.catalog.get(g.kit.equipped("legs"))
	var skirt=-1
	if world and item and item.avenue>=0 and item.avenue!=preload("res://fever_mirth.gd").BANDLEADER:skirt=preload("res://city_thread.gd").LOOKS[item.avenue][3]
	var shirt=g.encounter.remains.wardrobe.catalog.get(g.kit.equipped("top"))
	var design=preload("res://city_thread.gd").cut(shirt.avenue) if shirt and world else -1
	var cut=g.riding.kind(g.kit.equipped("top")) if world else 0
	var knee=world and g.riding.kind(g.kit.equipped("legs"))==5
	# Use separate negative codes for riding silhouettes. Street and
	# ordinary designs keep their original cache keys.
	var bottom=-1 if knee else int(lined)+2*(skirt+1)
	var blouson=-cut if cut else int(outer)+2*(design+1)
	var suit_id=Vector4i(int(g.female)+origin*2,bottom,blouson,int(world))
	if not patterns.has(src):patterns[src]={}
	if patterns[src].has(suit_id):return patterns[src][suit_id]
	var copy=ArrayMesh.new()
	copy.blend_shape_mode=src.blend_shape_mode
	for i in src.get_blend_shape_count():copy.add_blend_shape(src.get_blend_shape_name(i))
	if summer>=0:copy.add_blend_shape("BareLegs")
	FaceParts.add_keys(copy)
	for label in ["Chest","Build","Frame"]:copy.add_blend_shape(label)
	for j in src.get_surface_count():
		var a=src.surface_get_arrays(j)
		var shapes=src.surface_get_blend_shape_arrays(j)
		var mat=src.surface_get_material(j)
		var part=mat.resource_name
		if part=="Face":
			Visage.mount(copy,j,mat,Apparel.panels(g.female)[2].joints,g.female,origin)
			continue
		if world and part=="Shorts" and skirt>=0:
			var panels=preload("res://issued_kit.gd").shapes(g.encounter.fabrics,g.female,"city")
			preload("res://city_thread.gd").mount_lower(copy,j,mat,panels.parts["citylegs"+str(skirt)+"0"])
			continue
		if world and part in Apparel.CUTS:
			Apparel.mount(copy,j,mat,g.female,outer,lined,design,cut if part=="Shirt" else 5 if knee and part=="Shorts" else 0)
			continue
		if part=="Forearm":
			Body.refine(a,shapes,part)
			Body.contour(a,shapes,part,g.female)
		if part=="Shoes":Body.refine(a,shapes,part)
		if part in ["Shin","Shoes"]:Body.ankle(a,shapes)
		if part=="Gloves":Body.join_pad(a,shapes)
		if part in ["Gloves","Forearm"]:
			Body.wrist(a,shapes,not world and part=="Forearm")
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
		FaceParts.append_shapes(src,a,shapes,part,g.female)
		# Rest coordinates survive skinning, so the seams follow the knee
		# in a crouch and the cuff never slides over the hand.
		if part in ["Shin","Shorts","Forearm","Shirt","Gloves","Shoes","Jacket"]:
			var coords=PackedColorArray()
			var pattern=PackedVector2Array()
			for v in a[Mesh.ARRAY_VERTEX]:
				coords.append(Color(absf(v.x),v.y*.5,v.z+.5))
				pattern.append(Vector2(v.x,v.y))
			a[Mesh.ARRAY_COLOR]=coords
			a[Mesh.ARRAY_TEX_UV2]=pattern
		Body.append_shapes(a,shapes,part,g.female)
		if world and part in ["Gloves","Forearm"]:
			var upper=Apparel.pattern(copy,"Jacket",g.female,outer,lined) if part=="Forearm" else []
			SideFit.new().graft(a,shapes,upper,g.rig,g.female)
			copy.set_meta("tailored",true)
		copy.add_surface_from_arrays(src.surface_get_primitive_type(j),a,shapes)
		copy.surface_set_material(j,mat)
	if world and copy.has_meta("face_lods"):
		Visage.mount(copy,copy.get_surface_count(),fibre_mat,Apparel.panels(g.female)[2].joints,g.female,origin,true)
	patterns[src][suit_id]=copy
	return copy

func attach(socket):
	head=socket
	var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	for body in [g.skin,hands]:
		body.set_meta("dress_form",body.mesh)
		body.mesh=workwear(body.mesh,body.find_blend_shape_by_name("Summer"),body==g.skin)
	var frame=g.rig.get_bone_global_rest(g.rig.find_bone("head")).basis.inverse()
	socket_frame=frame
	hair=Node3D.new();socket.add_child(hair);hair.basis=frame
	under=HairStyles.attach(hair)
	hem=MeshInstance3D.new()
	hem.name="HairBelowCap"
	socket.add_child(hem)
	hem.basis=frame
	hem.visible=false
	beard=preload("res://chin.gd").new()
	beard.name="Beard"
	socket.add_child(beard)
	beard.basis=frame
	beard.fit(g.rig.get_bone_global_rest(g.rig.find_bone("head")).origin)
	dress()
func grow(dt):
	var p=profile()
	p.age=minf(259200.,p.age+dt);p.trim=minf(259200.,p.trim+dt)
	var factor=clampf(p.age/172800.,0.,1.)
	for part in hair.get_children():
		if part.visible:HairStyles.apply_to(part,"maturity",factor)
	if hem.visible:HairStyles.apply_to(hem,"maturity",factor)
	face_mat.set_shader_parameter("grow_out",factor)
	var preset=g.identity.style.beard if g.identity.fitted else 0
	beard.visible=not g.female and (preset>0 or p.trim>STUBBLE_AT) and not g.kit.equipped("face")
	var sprout=clampf((p.trim-STUBBLE_AT)/117000.,0.,1.)
	face_mat.set_shader_parameter("whiskers",maxf(.26+.66*sprout,[0.,.66,.94,1.][preset]) if beard.visible else 0.)
	if beard.visible:beard.renew(preset,p.trim,p.face[0],g.identity.portrait_key(),g.identity.style.hair,g.identity.style.get("pigment",0))
func cover():
	var cut=g.identity.style.hair if g.identity.fitted else int(profile().hair)+1
	var tone=HairStyles.tone(cut,g.identity.style.get("pigment",0) if g.identity.fitted else 0)
	HairStyles.apply_to(hair.get_child(cut),"fibre",tone)
	HairStyles.apply_to(under,"fibre",tone)
	face_mat.set_shader_parameter("sideburn",tone)
	face_mat.set_shader_parameter("hair_shadow",[.0,.91,.427,.13,.496,1.,.632,.22,.184,.411][cut])
	face_mat.set_shader_parameter("iris_tone",Color(IRIS[g.identity.style.get("iris",0) if g.identity.fitted else 0]))
	var covered=g.cap.visible or g.kit.equipped("head") in g.encounter.remains.wardrobe.catalog or g.outfitter.helmet(g)!=""
	var hood=g.mask.visible and covered
	expression("under_hood",g.mask.visible)
	if g.mask.visible:
		var shield=g.mask.get_child(0).get_child(0).get_active_material(0)
		shield.set_shader_parameter("under_cap",covered)
	if g.cap.visible:g.FinishAge.mark(g,g.kit.equipped("head"),g.cap)
	var knit=g.cap.get_child(0)
	var around=Vector3(.0,1.658,-.063 if g.female else -.069)
	knit.scale=Vector3(1.192,1.024,1.245) if hood else Vector3.ONE
	knit.position=around-around*knit.scale+Vector3(.0,.018,-.001) if hood else Vector3.ZERO
	hair.visible=not covered and not g.mask.visible
	face_mat.set_shader_parameter("visor",not hair.visible)
	face_mat.set_shader_parameter("forelock",HairStyles.shadow_for(cut,g.female,g.identity.portrait_key()))
	face_mat.set_shader_parameter("grow_out",clampf(profile().age/172800.,.0,1.))
	under.visible=not g.mask.visible
	HairStyles.apply_to(under,"covered",covered)
	hem.visible=false
	if not covered or g.mask.visible:return
	for k in [2,3,6,8,9]:
		var part=hair.get_child(k)
		if not part.visible:continue
		HairStyles.tuck(hem,part.mesh,k,g.female,g.identity.portrait_key()==1)
		HairStyles.apply_to(hem,"fibre",tone)
		return

func dress():
	var p=profile()
	var cut=g.identity.style.hair if g.identity.fitted else int(p.hair)+1
	for i in hair.get_child_count():hair.get_child(i).visible=cut==i
	face_mat.set_shader_parameter("hair_line",HairStyles.atlas.line)
	cover()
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
				"Cilia":node.set_surface_override_material(j,fibre_mat)
				"Face":
					expression("mira",g.female)
					var origin=g.identity.portrait_key()
					expression("east",origin==1)
					face_mat.set_shader_parameter("atlas",Visage.fetch(g.female,origin).atlas)
					if not g.identity.fitted:
						expression("complexion",Color.WHITE)
						expression("opening",0.)
					node.set_surface_override_material(j,face_mat)
		for j in 4:
			var key=node.find_blend_shape_by_name(["Summer","Jaw","Brow","Nose"][j])
			if key>=0:node.set_blend_shape_value(key,1. if j==0 else float(p.face[j-1]))
func groom_menu(id=""):
	if g.lock!="" or g.frozen or g.play.atlas or g.studio_active():return false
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
	if g.lock!="" or g.frozen or g.play.atlas or g.studio_active():return false
	if g.active not in GROOM_TOOLS or not g.owns(g.active):
		g.kit.info("请先手持剪刀或小刀")
		return false
	var p=profile()
	var style=g.identity.style
	if k=="crop":
		if g.kit.equipped("head")!="":
			g.kit.info("请先摘下帽子")
			return false
		if g.identity.fitted and style.hair==0:
			g.kit.info("现在是寸发，无需再修短")
			return false
		p.age=0.;p.hair=0;style.hair=1
		for i in hair.get_child_count():hair.get_child(i).visible=i==1
		cover()
	elif k in ["beard","shave"]:
		if g.kit.equipped("face"):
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

func save_data():
	return {"at":Time.get_unix_time_from_system(),"people":profiles}
func restore(d):
	profiles=d.people
	var offline=clampf(Time.get_unix_time_from_system()-float(d.at),0.,259200.)
	for p in profiles:
		p.age=minf(259200.,p.age+offline);p.trim=minf(259200.,p.trim+offline)


const SideFit=preload("res://sidearm_fit.gd")
var hand_fits={}

func shape_hands():
	if not is_instance_valid(g.skin) or not g.hand_view.get_child_count():return
	var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	for body in [g.skin,hands]:
		var basic=workwear(body.get_meta("dress_form"),body.find_blend_shape_by_name("Summer"),body==g.skin)
		var key=basic.get_instance_id()
		var fitter=SideFit.new()
		fitter.prepare(body,g.female)
		if not hand_fits.has(key):
			hand_fits[key]=fitter.fit_mesh(body,basic,g.female)
		var wanted=hand_fits[key]
		if body.mesh==wanted:continue
		var layers=[];var values=[]
		for i in body.mesh.get_surface_count():layers.append(body.get_surface_override_material(i))
		for i in body.get_blend_shape_count():values.append(body.get_blend_shape_value(i))
		body.mesh=wanted
		for i in layers.size():body.set_surface_override_material(i,layers[i])
		for i in mini(values.size(),body.get_blend_shape_count()):body.set_blend_shape_value(i,values[i])
