extends SceneTree
# Send rays from inside the skull through the scalp and check that the
# outer meridian is farther out. This also checks the dip behind the ears.
const Hat=preload("res://knit_cap.gd")
const Heads=preload("res://visage.gd")
var bad=false
var coverage=0
func _initialize():
	for key in 4:
		var woman=bool(key%2)
		var model=Heads.HEADS[key>>1][int(woman)]
		var shell=Hat.new()
		shell.form=int(woman)
		shell.yarn=ShaderMaterial.new()
		var cap=shell.tailor()
		var net=cap.surface_get_arrays(0)
		var edges=net[Mesh.ARRAY_INDEX]
		var points=net[Mesh.ARRAY_VERTEX]
		var head=Heads.read_shape("visage_"+model).surface_get_arrays(0)
		var center=Vector3(.0,1.65,-.0625 if woman else -.070)
		var worst=INF
		var worst_at=Vector3.ZERO
		var misses=0
		var open=0
		var used={}
		var crown=0
		var arcs=[]
		# Bin the triangles by octant. Only include
		# those which can be above the ray origin on the selected side.
		for j in 8:arcs.append(PackedVector3Array())
		for i in range(0,edges.size(),3):
			var a=points[edges[i]]
			var b=points[edges[i+1]]
			var c=points[edges[i+2]]
			for j in 8:
				var sign3=Vector3(1. if j&1 else -1.,1. if j&2 else -1.,1. if j&4 else -1.)
				var extent=((a-center)*sign3).max((b-center)*sign3).max((c-center)*sign3)
				if extent.x<-.0001 or extent.y<-.0001 or extent.z<-.0001:continue
				arcs[j].append((a-center)*1000.);arcs[j].append((b-center)*1000.);arcs[j].append((c-center)*1000.)
		var v=head[Mesh.ARRAY_VERTEX]
		var index=head[Mesh.ARRAY_INDEX]
		var samples=v.duplicate()
		for i in range(0,index.size(),3):
			var a=v[index[i]]
			var b=v[index[i+1]]
			var c=v[index[i+2]]
			if maxf(a.y,maxf(b.y,c.y))<1.638:continue
			samples.append((a+b+c)/3.)
			samples.append((a+b)*.5);samples.append((a+c)*.5);samples.append((b+c)*.5)
		for p in samples:
			var delta=p-center
			if p.y<1.638 or p in used:continue
			used[p]=true
			var angle=atan2(delta.x/.085,delta.z/.114)
			var hem=shell.gather(angle,Hat.PATTERN[5]).y
			if p.y<hem+.004:continue
			var region=int(delta.x>=0.)+2*int(delta.y>=0.)+4*int(delta.z>=0.)
			var group=arcs[region]
			var furthest=0.
			for i in range(0,group.size(),3):
				var hit=Geometry3D.ray_intersects_triangle(Vector3.ZERO,delta.normalized(),group[i],group[i+1],group[i+2])
				if hit!=null:furthest=maxf(furthest,hit.length()*.001)
			var gap=furthest-delta.length()
			crown+=1
			if gap<worst:
				worst=gap;worst_at=p
			if gap<.001:misses+=1
			if furthest==0.:open+=1
		print("HEAD ",model," rays=",crown," openings=",open," less than 1mm=",misses," min=",worst*1000.," at ",worst_at)
		if misses or crown<300:
			bad=true
			print("FAIL cap covers scalp")
		else:
			coverage+=1
			print("PASS cap covers scalp")
	print("RESULT 4 checks, ",4-coverage," failures")
	quit(1 if bad else 0)
