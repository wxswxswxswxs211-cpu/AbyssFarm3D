extends RefCounted

# The shop's second floor and entrance share the original street mesh.
const LEVEL=2.58
const TOP_Z=5.04
const RISE=LEVEL/12.
const DEPTH=.306
const LOOT={
	"meds_loft":["pills",Vector3(1.43,3.393,2.957)],
	"can_loft":["can_c",Vector3(-.214,3.474,-3.025)],
	"log_loft0":["log0",Vector3(3.21,2.583,-2.17)],
	"log_loft1":["log0",Vector3(3.519,2.583,-2.12)]
}
var door:StaticBody3D
var opened=false
var apertures=0
var old_stairwell=0
var storefront=0

# The ground floor has a front window and two on the west side. Remove
# only the old baked window quads, without touching wall fills or the door.
static func old_pane(a,b,c):
	var bottom=minf(a.y,minf(b.y,c.y))
	var top=maxf(a.y,maxf(b.y,c.y))
	if absf(bottom-1.021)>.005 or absf(top-2.127)>.005:return false
	if minf(a.z,minf(b.z,c.z))>4.:
		return absf(minf(a.x,minf(b.x,c.x))+3.483)<.004 and absf(maxf(a.x,maxf(b.x,c.x))+1.887)<.004
	if maxf(a.x,maxf(b.x,c.x))> -3.99:return false
	var left=minf(a.z,minf(b.z,c.z))
	var right=maxf(a.z,maxf(b.z,c.z))
	return absf(left+3.012)<.004 and absf(right+1.)<.004 or absf(left-1.)<.004 and absf(right-3.012)<.004

func stock(g):
	for id in LOOT:
		var source=g.WORLD[LOOT[id][0]]
		g.kit.add(id,source[0],source[1],source[3],"world",LOOT[id][1])
	g.opened.can_loft=false

func adapt_save(d):
	if d.has("street") and not d.street is Dictionary:return false
	if d.get("street",{}).has("loft"):
		var data=d.street.loft
		return data is Array and data.size()==2 and data[0] is bool and typeof(data[1]) in [TYPE_FLOAT,TYPE_INT] and is_finite(data[1]) and data[1]>=0. and data[1]<=1.541
	# Only extend the parsed copy of a previous street; never touch the file.
	# The old solid box ended at z=7.56. The longer staircase now occupies
	# some formerly walkable pavement. Keep an old arrival off the treads.
	if d.get("p") is Array and d.p.size()==3:
		for n in d.p:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n):return false
		if absf(d.p[0]+1.)<1.01 and d.p[2]>7.54 and d.p[2]<9.02 and d.p[1]<1.35:
			d.p[2]=9.13
	for id in LOOT:
		if d.items.has(id):continue
		d.items[id]="world"
		if d.get("scene") is Dictionary and d.scene.get("drops") is Dictionary:
			var v=LOOT[id][1]
			d.scene.drops[id]=[v.x,v.y,v.z]
	if not d.opened.has("can_loft"):d.opened.can_loft=false
	return true

static func inner_return(pt):
	return pt.x>.055 and pt.x<3.94 and pt.z> -1.01 and pt.z<4.014 and pt.y<2.547 and (absf(pt.x-.057)<.003 or absf(pt.x-3.938)<.003)

func cut_front(home):
	# Remove the two upper window quads, painted door and old interior
	# return, retaining the original UVs and normals on the shell.
	for m in home.find_children("*","MeshInstance3D",true,false):
		var bounds=m.mesh.get_aabb()
		# The old bars are an opaque card painted over the window.
		if m.name.begins_with("grillWindows") and bounds.end.y<2.31:
			m.hide()
			continue
		if bounds.position.z>4.04 and bounds.position.y>3.4 and bounds.size.z<.025:
			m.hide()
			continue
		if bounds.size.x<7. or bounds.size.y<4.:continue
		var arr=m.mesh.surface_get_arrays(0)
		var points=arr[Mesh.ARRAY_VERTEX]
		var idx=arr[Mesh.ARRAY_INDEX]
		var out=PackedInt32Array()
		for i in range(0,idx.size(),3):
			var a=points[idx[i]]
			var b=points[idx[i+1]]
			var c=points[idx[i+2]]
			# The supplied shell includes part of a former ground-floor
			# staircase, including a single diagonal face across the aisle.
			# It has no collision and survives hiding the exterior stair node.
			# Match its measured bounds rather than relying on GLB indices.
			if old_pane(a,b,c):
				storefront+=1
				continue
			if inner_return(a) and inner_return(b) and inner_return(c):
				old_stairwell+=1
				continue
			var cut=false
			if minf(a.z,minf(b.z,c.z))>4. and minf(a.y,minf(b.y,c.y))>2.65:
				var lo=minf(a.x,minf(b.x,c.x))
				var hi=maxf(a.x,maxf(b.x,c.x))
				for opening in [Vector2(-1.568,-.416),Vector2(1.04,2.954),Vector2(-3.483,-1.886)]:
					if absf(lo-opening.x)<.015 and absf(hi-opening.y)<.015:cut=true
			if cut:
				apertures+=1
			else:
				out.append(idx[i]);out.append(idx[i+1]);out.append(idx[i+2])
		for i in points.size():
			var p=points[i]
			if p.z>4. and absf(p.y-2.707)<.005 and p.x>-1.58 and p.x<-.41:
				points[i].y=LEVEL
		arr[Mesh.ARRAY_VERTEX]=points
		arr[Mesh.ARRAY_INDEX]=out
		var result=ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		result.surface_set_material(0,m.mesh.surface_get_material(0))
		m.mesh=result

func tread(z,p,size):
	z.box(p,size,"918374","zinc")
	var collider=z.collide(z,p,size)
	collider.set_meta("surface","metal")
	collider.set_meta("stairs",true)

func stairway(z):
	var toe=TOP_Z+12.*DEPTH
	for i in 12:
		var y=(i+1)*RISE
		var edge=toe-i*DEPTH
		tread(z,Vector3(-1.,y-.046,edge-DEPTH*.5),Vector3(1.34,.092,DEPTH))
		z.box(Vector3(-1.,y-.026,edge+.003),Vector3(1.34,.038,.011),"ad9672","steel")
	tread(z,Vector3(-1.,LEVEL-.055,4.48),Vector3(1.34,.11,1.12))
	for x in [-1.67,-.33]:
		for offset in [-.04,.49,.99]:
			z.beam(Vector3(x,RISE+offset,toe),Vector3(x,LEVEL+offset,TOP_Z+DEPTH),.09 if offset<0 else .046,"614c41")
			z.beam(Vector3(x,LEVEL+offset,TOP_Z+DEPTH),Vector3(x,LEVEL+offset,4.05),.06,"614c41")
		for i in 7:
			var along=i*11./6.
			var p=Vector3(x,(1.+along)*RISE-.054,toe-along*DEPTH)
			z.beam(p,p+Vector3.UP*1.063,.045,"5b473d")
		var rail=z.collide(z,Vector3(x,(LEVEL+RISE)*.5+.46,TOP_Z+DEPTH*6.5),Vector3(.063,.86,Vector2(DEPTH,RISE).length()*11.))
		rail.rotation.x=atan2(RISE,DEPTH)
		rail.set_meta("surface","metal")
		z.collide(z,Vector3(x,LEVEL+.49,4.664),Vector3(.06,1.,1.36)).set_meta("surface","metal")
		z.beam(Vector3(x,LEVEL,4.17),Vector3(x,LEVEL+1.,4.17),.058,"65554a")

func wall(z,left,right,bottom,top):
	z.box(Vector3((left+right)*.5,(bottom+top)*.5,3.938),Vector3(right-left,top-bottom,.14),"a19c8d","plaster",true)

func window(z,left,right):
	var center=(left+right)*.5
	var width=right-left
	wall(z,left,right,LEVEL,3.677)
	wall(z,left,right,4.734,5.29)
	for x in [left,center,right]:
		z.box(Vector3(x,4.2,3.938),Vector3(.059,1.105,.174),"615e50","wood",true)
	for h in [3.677,4.734]:
		z.box(Vector3(center,h,3.92),Vector3(width+.1,.066,.243),"756954","wood",true)
	# Block traversal through the exterior bars, keeping the sightline open.
	for i in 7:
		var x=lerpf(left,right,(i+.5)/7.)
		z.box(Vector3(x,4.2,4.045),Vector3(.019,1.052,.025),"483f38","steel",true)
	z.box(Vector3(center,4.36,4.058),Vector3(width,.022,.019),"534941","steel",true)

func build(z,home):
	cut_front(home)
	stairway(z)
	z.box(Vector3(.035,LEVEL-.007,.0),Vector3(8.03,.022,8.02),"786250","wood")
	z.box(Vector3(.035,5.296,0.),Vector3(8.04,.079,8.06),"988f80","plaster",true)
	for spec in [[.035,-3.94,8.02,.145],[-3.94,0.,.143,8.],[4.02,0.,.136,8.]]:
		z.box(Vector3(spec[0],3.93,spec[1]),Vector3(spec[2],2.7,spec[3]),"a39c8c","plaster",true)
		z.box(Vector3(spec[0],3.145,spec[1]),Vector3(spec[2]+.016,1.13,spec[3]+.016),"667567","plaster")
		for level in [2.654,3.72]:
			z.box(Vector3(spec[0],level,spec[1]),Vector3(spec[2]+.024,.066,spec[3]+.024),"544b40","wood")
	for pair in [[-4.,-3.483],[-1.886,-1.568],[-.416,1.04],[2.954,4.09]]:wall(z,pair[0],pair[1],LEVEL,5.29)
	for pair in [[-3.483,-1.886],[1.04,2.954]]:window(z,pair[0],pair[1])
	wall(z,-1.568,-.416,4.734,5.29)
	for x in [-1.575,-.409]:z.box(Vector3(x,3.667,3.97),Vector3(.077,2.172,.244),"4f4941","wood")
	z.box(Vector3(-.992,4.743,3.97),Vector3(1.254,.082,.241),"4f4941","wood")
	door=z.collide(z,Vector3(-1.55,LEVEL,3.985),Vector3(1.12,2.125,.075))
	door.get_child(0).position=Vector3(.56,1.078,0.)
	door.set_meta("surface","wood")
	z.box(Vector3(.56,1.078,0.),Vector3(1.12,2.125,.075),"505c58","wood",false,door)
	for x in [.066,1.054]:z.box(Vector3(x,1.078,0.),Vector3(.13,2.122,.103),"46504d","wood",false,door)
	for y in [.11,.88,1.916,2.058]:z.box(Vector3(.56,y,0.),Vector3(.86,.115,.103),"46504d","wood",false,door)
	z.box(Vector3(.919,1.,0.),Vector3(.152,.042,.205),"b29964","steel",false,door)
	z.box(Vector3(.254,4.191,4.045),Vector3(.816,.302,.056),"383c39","steel")
	z.plaque("ДЕЖУРНЫЙ",Vector3(.254,4.191,4.082),.14,"d8c59e")
	preload("res://watch_room.gd").furnish(z)

func targeted(g):
	if g.pawn.position.y<LEVEL-.85:return false
	var p=door.to_global(Vector3(.74,1.1,0.))
	return g.eye().distance_to(p)<2.42 and -g.cam.global_basis.z.dot(g.cam.position.direction_to(p))>.5 and g.cast(g.eye(),p,[door]).is_empty()

func tick(g,dt):
	var angle=door.rotation.y
	var goal=move_toward(angle,1.54 if opened else 0.,dt*2.91)
	var pos=g.pawn.position-door.position
	var at=Vector2(pos.x,pos.z)
	while absf(angle-goal)>.0001:
		var next=move_toward(angle,goal,.06)
		var end=Vector2(cos(next),-sin(next))*1.12
		if pos.y> -1.85 and pos.y<2.135 and at.distance_to(Geometry2D.get_closest_point_to_segment(at,Vector2.ZERO,end))<.354:
			g.notify("门被挡住了，请后退",.32)
			break
		angle=next
	door.rotation.y=angle
