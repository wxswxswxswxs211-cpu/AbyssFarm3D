extends RefCounted
# Fractured granite slabs, detached flakes and smaller glacial erratics.
# All coordinates are local to the embedded foot, in multiples of the
# author's diameter. Each sample hits the same split planes at both LODs.
const FORMS=[
	[[Vector3(-.081,-.051,.031),Vector3(.687,.566,.468),Vector3(.126,-.122,-.33)],
	 [Vector3(.438,-.127,-.201),Vector3(.352,.359,.342),Vector3(.26,.578,-.11)],
	 [Vector3(-.193,-.053,.523),Vector3(.241,.224,.228),Vector3(.243,.03,-.249)]],
	[[Vector3(.048,-.041,-.112),Vector3(.487,.853,.527),Vector3(-.09,.131,.177)],
	 [Vector3(-.338,-.095,.233),Vector3(.39,.322,.383),Vector3(-.296,-.47,.224)],
	 [Vector3(.413,-.05,.182),Vector3(.283,.217,.39),Vector3(.4,-.22,.14)]],
	[[Vector3(.044,-.02,.081),Vector3(.754,.358,.615),Vector3(.203,.341,.117)],
	 [Vector3(.246,.217,-.034),Vector3(.516,.219,.45),Vector3(.128,.073,.075)],
	 [Vector3(-.572,-.07,.34),Vector3(.31,.257,.279),Vector3(-.33,.31,.18)]]]
const TITLES=["Granite","SplitCrag","Talus"]
var close=[]
var middle=[]
var shapes=[]
var stone
var points:PackedVector3Array
var normals:PackedVector3Array

func prepare(ink):
	stone=ink
	for k in FORMS.size():
		close.append(quarry(k,true))
		middle.append(quarry(k,false))
		var shape=ConvexPolygonShape3D.new()
		shape.points=points
		shapes.append(shape)

func quarry(k,detail):
	points=PackedVector3Array()
	normals=PackedVector3Array()
	var parts=FORMS[k]
	for j in parts.size():
		var fine=[[26,15],[17,10],[12,7]][j]
		var coarse=[[10,5],[7,4],[6,3]][j]
		var count=fine if detail else coarse
		piece(parts[j],53*k+117*j+411,count[0],count[1])
	var v=[]
	v.resize(Mesh.ARRAY_MAX)
	v[Mesh.ARRAY_VERTEX]=points
	v[Mesh.ARRAY_NORMAL]=normals
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,v)
	return mesh

func piece(row,variant,n,rings):
	var seat:Vector3=row[0]
	var dims:Vector3=row[1]
	var orient=Basis.from_euler(row[2])
	var dice=RandomNumberGenerator.new()
	dice.seed=variant
	var facets=[]
	for i in 15:
		var a=(i+.23)*2.39996
		var y=(i+.5)*2./15.-1.
		var u=sqrt(1.-y*y)
		facets.append(Plane(Vector3(cos(a)*u,y,sin(a)*u),dice.randf_range(.694,.979)))
	facets.append(Plane(Vector3(.183,.96,-.218).normalized(),.763))
	facets.append(Plane(Vector3(-.718,.671,.14).normalized(),.773))
	var prev=[]
	var noise=FastNoiseLite.new()
	noise.seed=variant;noise.frequency=2.64;noise.fractal_octaves=3
	for i in rings+2:
		var t=(float(i)/(rings+1)-.5)*PI
		var rim=[]
		for j in n:
			var a=(j+.31*sin(t*3.2))*TAU/n
			var unit=Vector3(cos(t)*cos(a),sin(t),cos(t)*sin(a))
			if i==0 or i==rings+1:unit=Vector3.UP*signf(t)
			var r=1.
			for f in facets:r=minf(r,f.d/maxf(.01,unit.dot(f.normal)))
			var h=unit*r
			var scar=sin(h.y*14.+h.x*6.2-.4*h.z)
			var crack=1.-smoothstep(.015,.112,absf(h.y+h.x*.13-.192*h.z-.18))
			h*=1.+noise.get_noise_3dv(h)*.113+.017*scar-.043*crack
			rim.append(seat+orient*(dims*h))
		if i>0:
			for j in n:
				var k=(j+1)%n
				if i>1:facet(prev[k],rim[j],prev[j],seat)
				if i<=rings:facet(rim[j],prev[k],rim[k],seat)
		prev=rim

func facet(a,b,c,center):
	var normal=(c-a).cross(b-a).normalized()
	if normal.dot((a+b+c)/3.-center)<.0:
		normal=-normal
		var q=c;c=b;b=q
	for p in [a,b,c]:
		points.append(p)
		normals.append(normal.lerp((p-center).normalized(),.325).normalized())

func scatter(parent:Node3D,ground,origin:Vector2,poses:Array):
	var runs=[[],[],[]]
	var solid=StaticBody3D.new()
	solid.name="Bedrock"
	solid.set_meta("surface","stone")
	for rate in poses:
		var w:Vector3=rate.origin
		var scale=rate.basis.x.length()
		var p=origin+Vector2(w.x,w.z)
		var seed_value=absi(hash(Vector2i(p*8.)))
		var kind=seed_value%3
		# Lean against the plane. No repeated upright block on a steep face.
		var y=w.y+scale*.32
		var d=clampf(scale*.428,.35,1.12)
		var nx=y-ground.ground_at(p.x+d,p.y)
		var nz=y-ground.ground_at(p.x,p.y+d)
		var normal=Vector3(nx*.62,d,nz*.62).normalized()
		var lean=Basis(Quaternion(Vector3.UP,normal))
		var bias=.793+float((seed_value>>10)%80)*.005
		var basis=lean*rate.basis*Basis.from_scale(Vector3(1.,bias,1./sqrt(bias)))
		var pose=Transform3D(basis,Vector3(w.x,y,w.z))
		runs[kind].append(pose)
		# Large highland boulders are solid. Preserve crossings, quest
		# approaches, tunnels and the marked footpaths down at the falls.
		if y<446. or scale<1.84 or ground.plan.ROCK.reserve(p.x,p.y):continue
		if absf(p.x+3340.)<18. and absf(p.y+5770.)<18.:continue
		var slot=solid.create_shape_owner(solid)
		solid.shape_owner_add_shape(slot,shapes[kind])
		solid.shape_owner_set_transform(slot,Transform3D(lean*rate.basis,pose.origin))
	if solid.get_shape_owners().is_empty():solid.free()
	else:parent.add_child(solid)
	for k in runs.size():
		var run:Array=runs[k]
		if run.is_empty():continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=middle[k]
		mm.instance_count=run.size()
		for j in run.size():mm.set_instance_transform(j,run[j])
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=stone
		node.set_meta("shard",k)
		node.name=TITLES[k]
		node.visibility_range_end=424.
		parent.add_child(node)

func range_at(parent:Node3D,distance:float):
	var before=parent.get_meta("shard_detail",false)
	var next=distance<(286. if before else 246.)
	if next==before:return
	parent.set_meta("shard_detail",next)
	for n in parent.get_children():
		if not n.has_meta("shard"):continue
		n.multimesh.mesh=(close if next else middle)[n.get_meta("shard")]
