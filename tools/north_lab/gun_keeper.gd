extends "res://field_mesh.gd"
# A tensioned pair of loops around a stowed item. Resolve the local
# envelope at each band instead of sizing from its widest point.
func sections(prop,at):
	var samples=[]
	for y in at:samples.append(Rect2(INF,INF,.0,.0))
	for item in prop.find_children("*","MeshInstance3D",true,false):
		if not item.visible or item.name=="Keeper":continue
		var local=item.transform
		var parent=item.get_parent()
		while parent!=prop:
			local=parent.transform*local
			parent=parent.get_parent()
		var box=local*item.get_aabb()
		if box.end.y<at[0]-.025 or box.position.y>at[1]+.025:continue
		for i in item.mesh.get_surface_count():
			var pts=local*item.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for j in at.size():
				var b:Rect2=samples[j]
				for p in pts:
					if absf(p.y-at[j])>.033:continue
					var v=Vector2(p.x,p.z)
					b=Rect2(v,Vector2.ZERO) if not b.is_finite() else b.expand(v)
				samples[j]=b
	return samples

# A 12 mm depth envelope sampled on the worn pack, in spine bind
# coordinates. The weapon is moved until its inner hull rests on
# that envelope. Keep this result across refreshes and stance changes.
static func grid_at(v):
	return Vector2i(roundi(v.x*82.),roundi(v.y*82.))

static func surface_points(parent,consumer):
	for item in parent.find_children("*","MeshInstance3D",true,false):
		if not item.visible or item.name=="Keeper":continue
		var local=item.transform
		var cursor=item.get_parent()
		while cursor!=parent:
			local=cursor.transform*local
			cursor=cursor.get_parent()
		for j in item.mesh.get_surface_count():
			consumer.call(local*item.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])

static func make_envelope(pack,rest):
	if pack.has_meta("contact"):return pack.get_meta("contact")
	var cells={}
	var frame=rest.affine_inverse()*pack.transform
	surface_points(pack,func(points):
		for v in frame*points:
			var grid=grid_at(v)
			cells[grid]=minf(cells.get(grid,.0),v.z))
	var full={}
	for grid in cells:
		for x in range(-1,2):
			for y in range(-1,2):
				var key=grid+Vector2i(x,y)
				full[key]=minf(full.get(key,.0),cells[grid])
	pack.set_meta("contact",full)
	return full

func ensure(z,prop,base,packed,side,pack,rest):
	var mark=Vector2i(1 if packed else 0,int(side))
	var loop=prop.get_node_or_null("Keeper")
	if loop:
		if loop.get_meta("fit")==mark:
			prop.transform=loop.get_meta("mount")
			return
		loop.free()
	var height=z.bounds(prop).size.y
	var at=[clampf(1.126-base,.174*height,.55*height),clampf(1.353-base,.586*height,.878*height)]
	var sections_=sections(prop,at)
	if packed:
		var centre=.0
		for s in sections_:
			if s.is_finite():centre+=s.get_center().x*.5
		var place=Transform3D(Basis(Vector3.BACK,-side*.056),Vector3(.137*side-centre,base,.0))
		var cells=make_envelope(pack,rest)
		var depth=[-.33]
		surface_points(prop,func(points):
			for v in place*points:
				if v.y<.99 or v.y>1.54:continue
				var grid=grid_at(v)
				if cells.has(grid):depth[0]=minf(depth[0],cells[grid]-v.z-.002))
		place.origin.z=depth[0]
		prop.transform=rest*place
	cloth=StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo=true
	cloth.vertex_color_is_srgb=true
	cloth.albedo_texture=z.materials.pigments.tailor
	cloth.normal_texture=z.materials.grain.tailor
	cloth.normal_enabled=true
	cloth.normal_scale=.73
	cloth.metallic_specular=.338
	cloth.roughness=.766
	cloth.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	begin()
	for j in at.size():
		var b:Rect2=sections_[j]
		if not b.is_finite():b=Rect2(-.031,-.019,.062,.038)
		var radii=b.size*500.
		var a=clampf(radii.x+2.,15.,85.)
		var d=clampf(radii.y+2.,12.,69.)
		stamp=Transform3D(Basis.IDENTITY,Vector3(b.get_center().x,at[j],b.get_center().y)*1000.)
		var wh=12. if j==1 else 13.8
		var reach=maxf(d+8.,123. if packed else 98.)
		var path=[]
		# Diverge close to the backing fabric. At the free end both
		# returns turn over the rounded cross-section of the gun.
		for dir in [-1.,1.]:
			var curve=[Vector3(dir*(a+18.)-side*32.,-18.,reach),
				Vector3(dir*(a+8.)-side*12.,-6.,d+(reach-d)*.31),
				Vector3(dir*a,0.,d*.38),Vector3(dir*a,0.,-d*.51)]
			for k in range(1,6):
				var theta=PI*.1*k
				curve.append(Vector3(dir*a*(.546+.454*cos(theta)),.0,-d*(.51+.49*sin(theta))))
			if dir>0.:curve.reverse()
			path.append_array(curve)
		for k in range(1,path.size()):
			var p=path[k-1]
			var q=path[k]
			var mid=(p+q)*.5
			var delta=q-p
			var forward=delta.normalized()
			var right=forward.cross(Y).normalized()
			var frame=Basis(forward,right.cross(forward),right)
			block(mid,Vector3(delta.length()+.52,wh*2.,3.6),"493425",HIDE,frame)
			for s in [-1.,1.]:
				block(mid+frame.y*wh*.794*s-frame.z*1.87,Vector3(delta.length()+.31,.96,.41),"917853",SEAM_CELL,frame)
		var clasp=Vector3(-side*a*.19,.0,-d-2.8)
		for s in [-1.,1.]:
			shaft(clasp+X*s*11.-Y*(wh+2.),clasp+X*s*11.+Y*(wh+2.),1.75,"8e7956",METAL)
			shaft(clasp-X*11.+Y*(wh+2.)*s,clasp+X*11.+Y*(wh+2.)*s,1.75,"8e7956",METAL)
		shaft(clasp,clasp+X*side*14.,1.48,"b29d73",METAL)
	stamp=ID
	node=prop
	close_piece("Keeper")
	node.get_child(-1).set_meta("fit",mark)
	node.get_child(-1).set_meta("mount",prop.transform)

const SEAM_CELL=9
