extends RefCounted
const FaceParts=preload("res://face_parts.gd")
# Only the two camera rigs get private meshes. The pickup, preview and
# shoulder models continue to use their original shared resources.
var materials=[]
var shader=Shader.new()
var rifle_arms:MeshInstance3D
var bare_mesh:ArrayMesh
var glove_mesh:ArrayMesh

func setup(g):
	materials.clear()
	rifle_arms=null
	shader.code="""shader_type spatial;
	render_mode cull_disabled;
	uniform sampler2D tex:source_color,filter_nearest_mipmap,repeat_enable;
	uniform vec3 base:source_color;
	uniform vec3 tone:source_color;
	uniform vec3 glove:source_color;
	uniform vec3 sleeve:source_color;
	uniform bool long_sleeve;
	uniform bool covered;
	uniform float reference;
	"""+FaceParts.INK_SHADER+"""
	void vertex() {
		// Preserve the red shoulder channel baked by fit_view_sleeves().
		vec3 extend=vec3(0.,-.34,.52)*smoothstep(.14,1.,COLOR.r);
		VERTEX+=(inverse(MODELVIEW_MATRIX)*vec4(extend,0.)).xyz;
	}
	void fragment() {
		if (!covered && COLOR.b>.5) {discard;}
		float cuff=covered?smoothstep(.18,.24,COLOR.g):0.;
		float lum=dot(texture(tex,UV).rgb,vec3(.299,.587,.114));
		float weave=clamp(lum/reference,.56,1.46)-1.;
		vec2 patch=floor(UV*192.);
		float grain=fract(52.982*fract(dot(patch,vec2(.06711,.00584))))-.5;
		vec3 skin=base*tone*(1.+.09*weave+.087*grain);
		if(tattoo>0 && !long_sleeve)skin=sleeve_ink(skin,UV2,COLOR.a-.25);
		vec3 cloth=glove*(1.+.66*weave+.15*grain);
		if (long_sleeve) {
			vec3 textile=sleeve*(1.+.32*weave+.17*grain);
			skin=covered?textile:mix(textile,skin,smoothstep(.12,.21,COLOR.g));
		}
		ALBEDO=mix(skin,cloth,cuff);
		ROUGHNESS=mix(.94,.98,cuff);
	}"""
	for view in g.guns.views:
		for arm in view.find_children("*","MeshInstance3D",true,false):
			if arm.skin and arm.name in ["Hand_Mesh","FPS_Arms"]:_prepare(arm)
	update(g)

func update(g):
	if materials.is_empty():return
	var tone=Color(g.identity.SKINS[g.identity.style.skin]) if g.identity.fitted else Color.WHITE
	var hands=g.kit.equipped("hands")
	# Same base colours as survivor.dress_limbs() and tailor.garments().
	var fabric=Color("402f26") if hands=="glove" else Color("d2c6a6")
	var sleeve=g.kit.coat_color()
	if g.identity.fitted:sleeve*=Color(g.identity.DYES[g.identity.style.coat])
	if is_instance_valid(rifle_arms):
		var shape=glove_mesh if hands!="" else bare_mesh
		if rifle_arms.mesh!=shape:rifle_arms.mesh=shape
	for mat in materials:
		mat.set_shader_parameter("base",Color("bd896e"))
		mat.set_shader_parameter("tone",tone)
		mat.set_shader_parameter("covered",hands!="")
		mat.set_shader_parameter("glove",fabric)
		mat.set_shader_parameter("long_sleeve",g.kit.coat_worn())
		mat.set_shader_parameter("tattoo",g.identity.style.tattoo if g.identity.fitted else 0)
		mat.set_shader_parameter("sleeve",sleeve)

func _prepare(arm:MeshInstance3D):
	var rig=arm.get_node(arm.skeleton)
	var hand=[]
	var joints={}
	var right_bones={}
	var offsets=[]
	for i in arm.skin.get_bind_count():
		var label=String(arm.skin.get_bind_name(i))
		if label.is_empty() and arm.skin.get_bind_bone(i)>=0:
			label=rig.get_bone_name(arm.skin.get_bind_bone(i))
		if label.ends_with("ForeTwist") or label.ends_with("Hand") or label.ends_with("ForeArm"):
			joints[label]=arm.skin.get_bind_pose(i).affine_inverse().origin
		if label.begins_with("Bip01 R ") or label.begins_with("Right"):right_bones[i]=true
		offsets.append(_stock_offset(label))
		if "Hand" in label or "Finger" in label or "Thumb" in label:hand.append(i)
	if hand.is_empty():return
	var romero=arm.name=="FPS_Arms"
	var source=arm.mesh
	var copy=ArrayMesh.new()
	var bare=ArrayMesh.new()
	for i in source.get_surface_count():
		var src=source.surface_get_material(i)
		var tex
		if romero:
			if not arm.material_override is ShaderMaterial:return
			tex=arm.material_override.get_shader_parameter("tex")
		elif src is BaseMaterial3D:tex=src.albedo_texture
		if not tex:return
		var shell=not romero and src.resource_name=="Glove_D"
		var arrays=source.surface_get_arrays(i)
		var stride=int(arrays[Mesh.ARRAY_BONES].size()/arrays[Mesh.ARRAY_VERTEX].size())
		var colors=PackedColorArray()
		var studs=_studs(arrays) if shell else {}
		for k in arrays[Mesh.ARRAY_VERTEX].size():
			var amount=0.
			for j in stride:
				var n=k*stride+j
				if arrays[Mesh.ARRAY_BONES][n] in hand:amount+=arrays[Mesh.ARRAY_WEIGHTS][n]
			if not romero and not shell and absf(arrays[Mesh.ARRAY_VERTEX][k].x)<.73:amount=0.
			# The M4 source mesh ends just past the elbow. Extend that end
			# behind the eye during inspection, not the wrist or hand.
			var shoulder=arrays[Mesh.ARRAY_COLOR][k].r if romero else 1.-smoothstep(.40,.56,absf(arrays[Mesh.ARRAY_VERTEX][k].x))
			colors.append(Color(shoulder,1. if shell else amount,1. if studs.has(k) else 0.,1.))
		arrays[Mesh.ARRAY_COLOR]=colors
		var mat=ShaderMaterial.new()
		mat.shader=shader
		mat.set_shader_parameter("tex",tex)
		mat.set_shader_parameter("reference",.045 if romero or shell else .35)
		if romero:
			_smooth_forearms(arrays,joints)
			_fit_stock(arrays,offsets)
		elif shell:_fit_palm(arrays)
		FaceParts.mark_view(arrays,romero,joints,right_bones)
		copy.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays)
		copy.surface_set_material(i,mat)
		if not romero:
			_smooth_wrist(arrays,shell)
			bare.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays)
			bare.surface_set_material(i,mat)
	if not romero:
		preload("res://rifle_grip.gd").new().attach(rig)
		rifle_arms=arm
		bare_mesh=bare
		glove_mesh=copy
	arm.mesh=copy
	arm.material_override=copy.surface_get_material(0) if romero else null
	for i in copy.get_surface_count():materials.append(copy.surface_get_material(i))

# Clear the two corners of the M4 grip that entered the thumb web
# and heel of the palm. Fall off to zero before the finger openings.
func _fit_palm(arrays):
	var points=arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p=points[i]
		if p.x>0.:continue
		var web=(p-Vector3(-.800,1.375,-.008))/Vector3(.044,.038,.054)
		var heel=(p-Vector3(-.784,1.358,-.069))/Vector3(.038,.028,.040)
		points[i]+=Vector3(.014,0,0)*(1.-smoothstep(.35,1.,web.length()))
		points[i]+=Vector3(.014,.009,0)*(1.-smoothstep(.35,1.,heel.length()))
	arrays[Mesh.ARRAY_VERTEX]=points

# Match the removable cuff to the forearm section of this T-pose.
# Smooth normals across the transition without moving any fingertips.
func _smooth_wrist(arrays,shell):
	var points=arrays[Mesh.ARRAY_VERTEX]
	var normals=arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var p=points[i]
		var x=absf(p.x)
		if x<.648 or x>.75:continue
		var k=smoothstep(.648,.674,x)*(1.-smoothstep(.715,.75,x))
		var offset=Vector2(1.404,-.059)+Vector2(-.1,.16)*(x-.68)
		var radius=Vector2(.034,.047+.007*smoothstep(.681,.737,x))
		var r=(Vector2(p.y,p.z)-offset)/radius
		if r.length()<.5:continue
		var surface=offset+r.normalized()*radius*(1.015 if shell else .995)
		points[i]=p.lerp(Vector3(p.x,surface.x,surface.y),k*.9)
		var normal=Vector3(0.,r.x/radius.x,r.y/radius.y).normalized()
		normals[i]=normals[i].lerp(normal,k).normalized()
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals

# Neutral FPS_Arms is in metres, with the stock hanging off the right
# hand's Weapon bone. Keep that bone still. Fit only the private arm mesh.
# The three lower fingers wrap around progressively narrower cross sections.
func _stock_offset(label:String):
	if label.begins_with("Bip01 L Thumb"):return Vector3(-.002,0.,0.)
	if label.begins_with("Bip01 R Finger1"):return Vector3(-.004,.001,-.009)
	if label.begins_with("Bip01 R Finger2"):return Vector3(-.010,-.016,-.034)
	if label.begins_with("Bip01 R Finger3"):return Vector3(-.011,-.014,-.033)
	if label.begins_with("Bip01 R Finger4"):return Vector3(-.011,-.013,-.031)
	if label.begins_with("Bip01 R Thumb"):return Vector3(-.009,-.012,-.023)
	if label=="Bip01 R Hand":return Vector3(-.010,-.012,-.024)
	return Vector3.ZERO

func _fit_stock(arrays,offsets):
	var points=arrays[Mesh.ARRAY_VERTEX]
	var bones=arrays[Mesh.ARRAY_BONES]
	var weights=arrays[Mesh.ARRAY_WEIGHTS]
	var stride=int(bones.size()/points.size())
	for i in points.size():
		var shift=Vector3.ZERO
		for j in stride:
			var k=i*stride+j
			shift+=offsets[bones[k]]*weights[k]
		points[i]+=shift
	arrays[Mesh.ARRAY_VERTEX]=points

# The shotgun's jacket has a raised seam across each lower arm. Taper the
# seam around its original wrist/forearm axis for both clothing states.
func _smooth_forearms(arrays,joints):
	var points=arrays[Mesh.ARRAY_VERTEX]
	var normals=arrays[Mesh.ARRAY_NORMAL]
	for side in ["Bip01 L ","Bip01 R "]:
		if not joints.has(side+"Hand") or not joints.has(side+"ForeTwist"):continue
		var wrist=joints[side+"Hand"]
		var axis=joints[side+"ForeTwist"].direction_to(wrist)
		for i in points.size():
			var delta=points[i]-wrist
			var along=delta.dot(axis)
			if along<-.23 or along>.04:continue
			var across=delta-axis*along
			if across.length()>.079:continue
			var k=smoothstep(-.23,-.155,along)*(1.-smoothstep(-.01,.04,along))
			var radius=lerpf(.034,.055,smoothstep(.0,.22,-along))
			var n=across.normalized()
			points[i]+=(n*radius-across)*k*.85
			normals[i]=normals[i].lerp(n,k*.88).normalized()
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals

# M4's Hand_D contains only forearms and fingertips. Glove_D supplies the
# missing palms too. Hide just the four small disconnected wrist fasteners
# on bare hands. Weld seam duplicates only for this connectivity test.
func _studs(arrays):
	var points=arrays[Mesh.ARRAY_VERTEX]
	var indices=arrays[Mesh.ARRAY_INDEX]
	var aliases={}
	var keys=[]
	var neighbors=[]
	for i in points.size():
		var key=Vector3i((points[i]*10000.).round())
		if not aliases.has(key):aliases[key]=i
		keys.append(aliases[key])
		neighbors.append([])
	for i in range(0,indices.size(),3):
		for j in 3:
			var a=keys[indices[i+j]]
			var b=keys[indices[i+(j+1)%3]]
			neighbors[a].append(b)
			neighbors[b].append(a)
	var visited={}
	var small={}
	for key in keys:
		if visited.has(key):continue
		var group=[key]
		visited[key]=true
		var box=AABB(points[key],Vector3.ZERO)
		var offset=0
		while offset<group.size():
			for n in neighbors[group[offset]]:
				if visited.has(n):continue
				visited[n]=true
				box=box.expand(points[n])
				group.append(n)
			offset+=1
		if box.size.length()<.05:
			for n in group:small[n]=true
	var result={}
	for i in keys.size():
		if small.has(keys[i]):result[i]=true
	return result
