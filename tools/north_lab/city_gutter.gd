extends RefCounted
# Draw a district in coarse cells. No individual nodes, textures or physics
# shapes for the leaves, the printed matter or the lines of paint.
const Paths=preload("res://city_passage.gd")
const Verge=preload("res://city_verge.gd")
const PITCH=86.
const BAR=0
const LID=1
const SLOT=2
const PAPER=3
const FLAP=4
const LEAF=5
const SEAL=6
var seedling=RandomNumberGenerator.new()
var safe=Verge.new()
var lanes=Verge.new()
var district
var trays={}
var counts=[0,0,0,0,0,0,0]
var cross=[]
var centre=[]
var notices=[]
var litter=[]
var trees=[]

class Sheet:
	var verts=PackedVector3Array()
	var ids=PackedInt32Array()
	var uv=PackedVector2Array()
	var extra=PackedVector2Array()

	func insert(point,coord,info):
		verts.append(point)
		uv.append(coord)
		extra.append(info)

	func span(k:int):
		ids.append(k);ids.append(k+2);ids.append(k+1)
		ids.append(k+1);ids.append(k+2);ids.append(k+3)

	func instance(parent,material,limit):
		var fields=[]
		fields.resize(Mesh.ARRAY_MAX)
		fields[Mesh.ARRAY_VERTEX]=verts
		fields[Mesh.ARRAY_INDEX]=ids
		fields[Mesh.ARRAY_TEX_UV]=uv
		fields[Mesh.ARRAY_TEX_UV2]=extra
		var node=MeshInstance3D.new()
		node.mesh=ArrayMesh.new()
		node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fields)
		node.name="Paving"
		node.material_override=material
		node.visibility_range_end=limit
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.layers=1
		parent.add_child(node)

func rand(a,b):return seedling.randf_range(a,b)

func spot(at:Vector2,rise:float)->Vector3:
	return Vector3(at.x,district.spot(at).y+rise,at.y)

func strip(id:int,at:Vector2,along:Vector2,w:float,h:float,style:float):
	var small=id>=PAPER and id<=LEAF
	var cell=Vector3i(floori(at.x/PITCH),int(small),floori(at.y/PITCH))
	if not trays.has(cell):trays[cell]=Sheet.new()
	var tray=trays[cell]
	var info=Vector2(id,style)
	var face=Vector2(-along.y,along.x)*(h*.5)
	var y=.019 if id==SEAL else .025 if not small else .021+.009*style
	var sections=2 if small and id!=LEAF else ceili(w*.91)
	var k=tray.verts.size()
	for i in sections+1:
		var t=float(i)/sections
		var p=at+along*w*(t-.5)
		var bend=(.013+.024*style)*(1.-absf(t*2.-1.)) if small else .0
		tray.insert(spot(p-face,y+bend),Vector2(t,0.),info)
		tray.insert(spot(p+face,y+bend),Vector2(t,1.),info)
		if i:tray.span(k+i*2-2)
	counts[id]+=1

func parking(v):
	for bay in Paths.bays(v):
		var rot=bay.axis
		var front=bay.out
		safe.put(bay.rect.grow(.37))
		if bay.slot%7==3:continue
		for end in [-1.,1.]:
			var p=bay.center+rot*(bay.half-.32)*end-front*1.244
			strip(BAR,p+front*.411,front,.822,.091,rand(.17,.54))
			strip(BAR,p-rot*end*.384,rot,.664,.089,rand(.12,.49))
			if bay.slot%5==1:
				strip(BAR,p+front*2.131,front,.525,.08,.254)

func crossings(v):
	# Keep pre-existing arterial markings. One approach at a time, and
	# only on uninterrupted carriageway in sight of a direction sign.
	for r in v.lanes:lanes.put(r)
	for item in v.curb:
		if item[0]!="signal":continue
		var aim=Vector2.RIGHT if item[3]%2==0 else Vector2.DOWN
		for lane in v.lanes:
			var ew=lane.size.x>lane.size.y
			var axis=Vector2.RIGHT if ew else Vector2.DOWN
			if axis!=aim:continue
			var normal=Vector2(axis.y,axis.x)
			var mid=lane.get_center()
			var width=lane.size.dot(normal)
			var rel:Vector2=item[1]-mid
			if width<5.23 or absf(rel.dot(normal))>width*.5+3.:continue
			if ew and absf(mid.y)<1.:continue
			var sign_=1. if rel.dot(normal)>0. else -1.
			var along=rel.dot(axis)+sign_*1.57
			var at=mid+axis*along
			var half=axis*1.683+normal*width*.496
			var rect=Rect2(at-half,half*2.)
			if not lane.encloses(rect) or not safe.clear_rect(rect.grow(.041)):continue
			var clear=true
			for other in v.lanes:
				if other!=lane and rect.intersects(other):clear=false;break
			if not clear:continue
			var n=roundi((width-.28)/.765)
			for j in n:
				var delta=(j-(n-1)*.5)*(width-.41)/n
				strip(BAR,at+normal*delta,axis,2.931,.429,rand(.28,.79))
			cross.append([at,axis,rect])
			safe.put(rect.grow(1.11))
			break

func castings(v):
	for lane in v.lanes:
		var ew=lane.size.x>lane.size.y
		var axis=Vector2.RIGHT if ew else Vector2.DOWN
		var side=Vector2(axis.y,axis.x)
		var width=lane.size.dot(side)*.5
		var half=lane.size.dot(axis)*.5
		var mid=lane.get_center()
		var t=-half+rand(7.,23.)
		while t<half-6.:
			var p=mid+axis*t+side*rand(-width*.64,width*.48)
			var bounds=Rect2(p-Vector2.ONE*.712,Vector2.ONE*1.424)
			if safe.clear_rect(bounds):
				var a=Vector2.from_angle(rand(.0,PI))
				strip(LID,p,a,.861,.861,rand(.0,1.))
				centre.append(p)
				safe.put(bounds)
			t+=rand(48.,86.)
		for s in [-1.,1.]:
			t=-half+rand(9.,21.)
			while t<half-5.:
				var p=mid+axis*t+side*(width-.447)*s
				var space=Rect2(p-Vector2(.51,.491),Vector2(1.02,.982))
				var free=safe.clear_rect(space)
				for other in v.lanes:
					if other!=lane and space.intersects(other):free=false;break
				if free:
					strip(SLOT,p,axis,.761,.421,rand(.03,.96))
					safe.put(space)
				t+=rand(35.,71.)
		t=-half+rand(8.,22.)
		while t<half-5.:
			var q=mid+axis*t+side*rand(-.41,.41)*width
			var len_=rand(1.45,3.8)
			var size=Vector2.ONE*len_
			if safe.clear_rect(Rect2(q-size*.5,size)):
				strip(SEAL,q,axis.rotated(rand(-.61,.61)),len_,rand(.57,.861),rand(.0,1.))
			t+=rand(17.,48.)

func paper(at:Vector2,front:Vector2,wrapping:bool):
	var a=at+front*(1.38 if wrapping else .832)
	var side=Vector2(-front.y,front.x)
	var n=seedling.randi_range(4,10)
	for i in n:
		var pt=a+side*rand(-1.03,1.03)+front*rand(.0,1.176)
		var box=Rect2(pt-Vector2.ONE*.128,Vector2.ONE*.256)
		if not safe.clear_rect(box) or not lanes.clear_rect(box):continue
		var k=rand(.077,.235)
		var angle=Vector2.from_angle(rand(-PI,PI))
		if wrapping and i==0:
			strip(FLAP,pt,angle,.483,.327,rand(.07,.93))
			litter.append(pt)
		else:
			strip(PAPER,pt,angle,k,k*rand(.53,.86),rand(.0,1.))
			notices.append(pt)

func swept(v):
	for item in v.curb:
		var pt:Vector2=item[1]
		var front=Verge.ANGLE[item[2]]
		match item[0]:
			"tree":
				var side=Vector2(-front.y,front.x)
				var near=pt+front*rand(.702,1.513)
				var spread=rand(.291,.985)
				var arc=seedling.randi_range(8,22)
				for j in arc:
					var a=near+side*seedling.randfn(.0,spread)+front*seedling.randfn(.0,.216)
					if a.distance_squared_to(pt)<.592 or not v.outside.has_point(a):continue
					var length=rand(.094,.212)
					var angle=front.rotated(rand(-2.39,1.61))
					strip(LEAF,a,angle,length,length*rand(.54,.941),rand(.0,1.))
				trees.append(pt)
			"crate","canopy":
				paper(pt+front*(.78 if item[0]=="canopy" else .0),front,false)
	for item in v.yards:
		if item[0] in ["bins","returns"]:paper(item[1],Verge.ANGLE[item[2]],true)

func layout(v):
	district=v
	seedling.seed=1511787+77*v.index
	parking(v)
	crossings(v)
	castings(v)
	for group in [v.yard_boxes,v.front,v.footprints,v.restricted]:
		for r in group:safe.put(r)
	swept(v)

static func season(s):
	return Vector3(s.wetness,s.snow_depth,s.season)

# Rebuild with bake_passage.gd whenever the metre plan changes. Keep a
# procedural fallback for a missing cache in a working copy.
static func asset(n):
	return "res://finishes/"+Paths.FILES[n]+"_street.bin"

func encoded():
	var groups=[]
	for id in trays:
		var t=trays[id]
		groups.append([id,t.verts,t.ids,t.uv,t.extra])
	return groups

func bake(n,verify):
	var file=asset(n)
	var content=encoded()
	if verify:
		var check=load_sheets(n)
		return not check.is_empty() and content==check
	var f=FileAccess.open_compressed(file,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	if not f:return false
	f.store_var(content,false)
	f.close()
	return true

static func load_sheets(n):
	var file=asset(n)
	if not FileAccess.file_exists(file):return []
	var f=FileAccess.open_compressed(file,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if not f:return []
	var data=f.get_var(false)
	f.close()
	if data is Array:return data
	return []

func unpack(v):
	var baked=load_sheets(v.index)
	if baked.is_empty():layout(v);return
	for item in baked:
		var tray=Sheet.new()
		tray.verts=item[1];tray.ids=item[2];tray.uv=item[3];tray.extra=item[4]
		trays[item[0]]=tray

func install(v,parent,g):
	unpack(v)
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=FileAccess.get_file_as_string("res://street_inlay.gdshader")
	mat.set_shader_parameter("chips",g.zone.clouds.get_shader_parameter("cloudbank"))
	mat.set_shader_parameter("climate",season(g.zone.shift))
	var root=Node3D.new()
	root.name="StreetTraces"
	parent.add_child(root)
	for key in trays:trays[key].instance(root,mat,51. if key.y else 118.)
	return mat
