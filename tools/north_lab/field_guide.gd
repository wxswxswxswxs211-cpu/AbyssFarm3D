extends RefCounted
# Mesh authoring in metres. Local -Z is the nose and +Y is the back.
# Rings follow the major anatomical masses. Joints stay at their pivots.
var coat:StandardMaterial3D
var geo:SurfaceTool
var piece:MeshInstance3D
var pivot:Vector3
var cache={}
var animal:Node3D
const O=Vector3.ZERO
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BLACK="211f23"
const GOLD="bc873d"
const CREAM="dbd1b2"
const INK="363438"

func _init():
	coat=StandardMaterial3D.new()
	coat.resource_name="FieldGuide"
	coat.vertex_color_use_as_albedo=true
	coat.vertex_color_is_srgb=true
	coat.roughness=.87
	coat.metallic_specular=.21
	coat.cull_mode=BaseMaterial3D.CULL_DISABLED

func joint(tag:String,at=Vector3.ZERO,parent=null):
	finish()
	pivot=at
	piece=MeshInstance3D.new()
	piece.name=tag
	if parent:
		parent.add_child(piece)
		piece.position=at-parent.get_meta("pivot",Vector3.ZERO)
	else:
		animal.add_child(piece)
		piece.position=at
	piece.set_meta("pivot",at)
	piece.owner=animal
	geo=SurfaceTool.new()
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	geo.set_material(coat)
	return piece

func finish():
	if geo!=null:
		geo.index()
		piece.mesh=geo.commit()
		geo=null

func model(species:String):
	if not cache.has(species):
		animal=Node3D.new()
		animal.name=species
		build(species)
		finish()
		var scene=PackedScene.new()
		var error=scene.pack(animal)
		assert(error==OK)
		cache[species]=scene
		animal.free()
		animal=null
	return cache[species].instantiate()

func build(_species):
	pass

func tri(a:Vector3,b:Vector3,c:Vector3,out:Vector3,tint:Color):
	var n=(b-a).cross(c-a)
	if n.length_squared()<1.e-18:return
	var keep=n.dot(out)<0.
	geo.set_normal((-n if keep else n).normalized())
	geo.set_color(tint)
	geo.add_vertex(a-pivot)
	geo.add_vertex((b if keep else c)-pivot)
	geo.add_vertex((c if keep else b)-pivot)

func panel(a,b,c,d,out,col):
	var tint=Color(col)
	tri(a,b,c,out,tint)
	tri(a,c,d,out,tint)

# A row gives distance towards the tail, height of the spine centre,
# transverse and vertical radii, mantle colour and optional underside.
func loft(rows:Array,n=10):
	var last=[]
	var from=Vector3.ZERO
	for j in rows.size():
		var r=rows[j]
		var center=Vector3(.0,r[1],r[0])
		if r.size()>6:center.x=r[6]
		var ring=[]
		for k in n:
			var f=float(k)*TAU/n
			ring.append(center+Vector3(sin(f)*r[2],cos(f)*r[3],0.))
		if j:
			for k in n:
				var next=(k+1)%n
				var u=cos((k+.5)*TAU/n)
				var col=Color(r[4]).lerp(Color(r[5]),smoothstep(.13,.78,-u)) if r.size()>=6 else Color(r[4])
				var dir=(last[k]+ring[next]-from-center).normalized()
				panel(last[k],last[next],ring[next],ring[k],dir,col)
		from=center
		last=ring

func oval(center:Vector3,dim:Vector3,col,belly=null,n=8,rows=5):
	var path=[]
	for j in rows+1:
		var a=float(j)*PI/rows
		var v=maxf(.0,sin(a))
		path.append([center.z-dim.z*cos(a),center.y,dim.x*v,dim.y*v,col,belly if belly!=null else col,center.x])
	loft(path,n)

func stem(a:Vector3,b:Vector3,r:float,t:float,col,n=6):
	var d=a.direction_to(b)
	if d.length_squared()<.99:return
	var x=d.cross(X if absf(d.x)<.77 else Z).normalized()
	var y=x.cross(d)
	for k in n:
		var f=k*TAU/n
		var h=(k+1)*TAU/n
		var l=x*cos(f)+y*sin(f)
		var q=x*cos(h)+y*sin(h)
		panel(a+l*r,a+q*r,b+q*t,b+l*t,l+q,col)
		if r>0.:tri(a,a+l*r,a+q*r,-d,Color(col))
		if t>0.:tri(b,b+l*t,b+q*t,d,Color(col))

# Crests, ears, shoulder leaves and each flight feather have a shallow keel.
func feather(a:Vector3,b:Vector3,across:Vector3,up:Vector3,first,last):
	var m=a.lerp(b,.39)
	var ridge=m+up*across.length()*.37
	var left=m-across
	var right=m+across
	tri(a,left,ridge,up,Color(first))
	tri(a,ridge,right,up,Color(first).darkened(.08))
	tri(left,b,ridge,up,Color(last))
	tri(right,ridge,b,up,Color(last).darkened(.09))

func eye(pt:Vector3,r:float):
	oval(pt,Vector3(r*.83,r,r),BLACK,null,7,4)
	oval(pt+Vector3(signf(pt.x)*.64,.32,-.32)*r,Vector3.ONE*(.258*r),"eadcc1",null,5,3)
