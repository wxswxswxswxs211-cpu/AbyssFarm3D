extends RefCounted
const layout=preload("res://west_layout.gd")
const Art=preload("res://west_avenue.gd")
const Props=preload("res://coast_props.gd")
const GRID=Rect2(layout.C+layout.OUT.position,layout.OUT.size)
const Council=preload("res://west_hall.gd")
var hall
var paths
var walk:ImageTexture
var root
var towns=[]
var tree_count=0
var mesh_count=0
var cost=0
var shells=0
var clock=.0

func patch(key,mat):
	if not GRID.intersects(Rect2(Vector2(key)*250.,Vector2(250.,250.))):return
	if not walk:
		layout.setup()
		var source:Image=layout.aperture.duplicate()
		source.generate_mipmaps()
		walk=ImageTexture.create_from_image(source)
	mat.set_shader_parameter("west_walk",walk)
	mat.set_shader_parameter("western",true)

func stream(g,here):
	var p=here-layout.C
	var outer=(p-p.clamp(layout.OUT.position,layout.OUT.end)).length_squared()
	if root and outer>1070.*1070.:
		root.free();root=null;towns.clear();hall=null;paths=null
		tree_count=0;mesh_count=0;shells=0
	elif not root and outer<952.*952.:place(g)

func place(g):
	var start=Time.get_ticks_usec()
	layout.setup()
	root=Node3D.new();root.name="WestRidge"
	g.zone.add_child(root);root.position=layout.A
	var shared
	var count=0
	for j in 5:
		# Two adjacent streets share house meshes, not one global
		# visibility box. Smaller details fall away before whole roofs.
		for i in 2:
			var batch=[]
			for row in layout.stack:
				if row[2]<layout.Z[j] or row[2]>=layout.Z[j+1]:continue
				if (row[1]<0.)!=(i==0):continue
				batch.append(row)
			if batch.is_empty():continue
			var block=layout.FLATS.new()
			root.add_child(block)
			block.name="Homes_%d_%d"%[j,i]
			shared=block.erect(g.zone,batch,count,shared)
			if shared:
				for n in block.get_children():
					if n is MultiMeshInstance3D:mesh_count+=n.multimesh.instance_count
					elif n is Props:
						for detail in n.get_children():
							if detail is MultiMeshInstance3D:
								detail.visibility_range_end=414.
								detail.visibility_range_end_margin=34.
			count+=batch.size()
	shells=count
	var art=Art.new();art.place(g,self)
	paths=preload("res://west_paths.gd").new()
	hall=Council.new();hall.erect(g,root)
	for body in root.find_children("*","StaticBody3D",true,false):body.force_update_transform()
	tick(g,1.)
	cost=Time.get_ticks_usec()-start

func inside(feet):
	if not hall:return false
	var delta=feet-layout.A-Council.M
	return delta.y<5.65 and delta.y>.73 and absf(delta.x)<9.17 and absf(delta.z)<8.11

func bench(g):
	if not hall:return null
	var foot=g.pawn.position
	var view=-g.cam.global_basis.z
	var best=null
	var limit=.776
	for spot in hall.seats:
		var delta=foot-spot[0]
		if absf(delta.x)>.924 or absf(delta.y+.5)>.227 or delta.z*spot[1]<.359 or delta.z*spot[1]>1.715:continue
		var score=view.dot(g.cam.position.direction_to(spot[0]+Vector3.UP*.15))
		if score>limit:
			best=spot;limit=score
	return best

func tick(g,dt):
	if not root:return
	clock-=dt
	if clock>0.:return
	clock=.413
	hall.update(g.zone.shift.minute)
	for row in towns:
		var dist=layout.here(g.pawn.position).distance_to(row[1])
		g.region.grove.silhouette(row[0],dist)
