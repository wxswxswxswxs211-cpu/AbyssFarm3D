extends RefCounted
# Use the same fitted panels and their original rest-space coordinates on
# the floor, in the bag and on the living wearer. Only the folds change.
const Gear=preload("res://issued_kit.gd")
const Street=preload("res://city_thread.gd")
const Rig=preload("res://field_apparel.gd")

static func part(which:int,slot:String):
	if slot=="top":return Street.LOOKS[which][2]
	if slot=="feet":return "boots"
	if which==Street.Mirth.BANDLEADER:return "piping"
	var cut=Street.LOOKS[which][3]
	return "panel"+str(cut) if cut!=3 else "shorts"

static func title(which,slot):
	return "item_avenue_"+slot+"_"+str(which if slot!="feet" else int(which in [1,7]))

static func press(memo,which,slot):
	var tag=part(which,slot)
	var key="folded_"+tag
	if key in memo:return memo[key]
	var src=tag if tag not in ["shorts","boots"] else "cityrib"
	var suit=memo.fever_m.patterns["outer0"] if tag in ["piping","outer"] else Gear.shapes(memo,true,"city").parts[src+"0"]
	var a=suit.surface_get_arrays(0)
	var cloth={"top":[10,11],"legs":[12,18],"feet":[13]}[slot]
	var mapping={}
	var index=PackedInt32Array()
	for i in a[Mesh.ARRAY_INDEX].size()/3:
		var j=i*3
		var one=a[Mesh.ARRAY_INDEX][j]
		if roundi(a[Mesh.ARRAY_COLOR][one].r*63.) not in cloth:continue
		if tag=="shorts" and a[Mesh.ARRAY_VERTEX][one].y<.623:continue
		for k in 3:
			var v=a[Mesh.ARRAY_INDEX][j+k]
			if not v in mapping:mapping[v]=mapping.size()
			index.append(mapping[v])
	var out=[]
	out.resize(Mesh.ARRAY_MAX)
	var pts=PackedVector3Array()
	var normals=PackedVector3Array()
	var uv=PackedVector2Array()
	var xy=PackedVector2Array()
	var cols=PackedColorArray()
	var tangents=PackedFloat32Array()
	for id in mapping:
		var v=a[Mesh.ARRAY_VERTEX][id]
		var n=a[Mesh.ARRAY_NORMAL][id]
		var t=Vector3(a[Mesh.ARRAY_TANGENT][id*4],a[Mesh.ARRAY_TANGENT][id*4+1],a[Mesh.ARRAY_TANGENT][id*4+2])
		if slot=="feet":
			v.x-=.078*signf(v.x)
		else:
			# The arm folds along the side seam under the back. Shorten
			# the stack only along its thickness, not along the neck.
			var tuck=maxf(.0,absf(v.x)-.213) if slot=="top" else .0
			var under=smoothstep(.0,.071,tuck)
			v.x=signf(v.x)*(absf(v.x)-1.61*tuck)
			v.y=maxf(v.y,.643) if tag=="shorts" else v.y
			if tag=="piping" and v.y<.625:
				v.z-=.156
				v.y=1.25-v.y
				n.y=-n.y;t.y=-t.y
			var swell=sin(v.x*27.+v.y*9.)*.0065
			v=Vector3(v.x,(v.z+.051)*.257-.026*under+swell,-v.y*.844)
			n=Vector3(n.x*(1.-2.*under),n.z*2.52,-n.y).normalized()
			t=Vector3(t.x*(1.-2.*under),t.z*.257,-t.y*.844).normalized()
		pts.append(v)
		normals.append(n)
		tangents.append_array(PackedFloat32Array([t.x,t.y,t.z,a[Mesh.ARRAY_TANGENT][id*4+3]]))
		uv.append(a[Mesh.ARRAY_TEX_UV][id])
		xy.append(a[Mesh.ARRAY_TEX_UV2][id])
		cols.append(a[Mesh.ARRAY_COLOR][id])
	assert(not pts.is_empty(),tag)
	out[Mesh.ARRAY_VERTEX]=pts;out[Mesh.ARRAY_NORMAL]=normals;out[Mesh.ARRAY_TANGENT]=tangents
	out[Mesh.ARRAY_TEX_UV]=uv;out[Mesh.ARRAY_TEX_UV2]=xy;out[Mesh.ARRAY_COLOR]=cols;out[Mesh.ARRAY_INDEX]=index
	var mesh=ArrayMesh.new()
	mesh.resource_name=key
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out)
	memo[key]=mesh
	return mesh

static func finish(memo,which,slot,tone):
	var mat=ShaderMaterial.new()
	mat.shader=memo.tailoring[0]
	var outer=Street.LOOKS[which][2]!="cityrib"
	mat.set_shader_parameter("long_coat",outer)
	mat.set_shader_parameter("coat",tone)
	mat.set_shader_parameter("laid_out",true)
	for file in ["denim","boots"]:
		mat.set_shader_parameter(file,Rig.cloth(file))
		mat.set_shader_parameter(file+"_na",Rig.cloth(file+"_na"))
	var panel="outer" if outer else "cotton"
	mat.set_shader_parameter("weave",Rig.cloth("twill_fiber"))
	mat.set_shader_parameter("fibre_na",Rig.cloth("twill_normal"))
	mat.set_shader_parameter("textile",Rig.cloth(panel))
	mat.set_shader_parameter("textile_na",Rig.cloth(panel+"_na"))
	Street.bind(mat,which)
	return mat

static func make(cache,row,parent,p,height):
	var root=Node3D.new()
	root.name="Street_"+row.slot
	parent.add_child(root)
	root.position=p
	var piece=MeshInstance3D.new()
	root.add_child(piece)
	piece.mesh=press(cache,row.avenue,row.slot)
	piece.material_override=finish(cache,row.avenue,row.slot,row.dye)
	var box=piece.mesh.get_aabb()
	var side=.341 if row.slot=="feet" else .41
	var scale=side/maxf(box.size.x,box.size.z)
	piece.scale=Vector3(scale,height/box.size.y,scale)
	piece.position=-(box.get_center()-Vector3.UP*box.size.y*.5)*piece.scale
	return root
