extends RefCounted

# The street-facing post upstairs at No. 12. Coordinates refer to the floor
# surface and the centres of the imported meshes, not their authoring pivots.
const FLOOR=2.58
const DESK=FLOOR+.81
const FILES=FLOOR+.89

static func furnish(z):
	# A lookout can see the entire bus stop from the chair. The medicine
	# belongs on the free near corner at (1.43, DESK, 2.957).
	var table=z.put("desk1_weathered",1.87,3.18,.81,FLOOR,PI)
	z.collide(table,Vector3(0,.405,0),Vector3(1.99,.81,.982)).set_meta("surface","wood")
	z.put("conference_chair",2.19,2.064,.998,FLOOR,-.39,true)
	z.put("circular_desklamp",1.113,3.368,.429,DESK,PI-.18)
	z.put("mug",1.487,3.352,.109,DESK+.001,.52)
	z.put("desk_phone",2.514,3.315,.098,DESK,PI-.15)
	z.put("paper_stack",1.906,3.13,.021,DESK+.001,PI+.147)
	z.light(Vector3(1.188,3.738,3.159),1.26,1.73,"ffb367")

	# Keep the open drawer facing into the room. The tin sits to the right
	# of the old television, within arm's reach from the centre aisle.
	z.put("file_cabinet_large_open",-.67,-3.28,.89,FLOOR,0.,true)
	z.put("crt",-1.204,-3.314,.503,FILES+.002,.171)
	z.put("Bottles",-.606,-3.384,.238,FILES+.002,-.26)
	z.put("wall_clock",-2.033,-3.769,.39,4.55)
	_roster(z)
	z.put("Metal_cabinet_1",1.864,-3.475,1.83,FLOOR,0.,true)
	z.put("Box_wood",3.377,-2.985,.57,FLOOR,-.126,true)
	# Two loose logs lie against the crate. The next shelf and its collider
	# are deliberately set back from the approach to the wood.
	z.put("book_case",3.616,-.313,1.82,FLOOR,-PI*.5,true)

	# The night shift slept beside the radiator. Leave the tiled landing,
	# hinge swing and the path through the middle entirely clear.
	z.put("couch_green",-3.252,.238,.842,FLOOR,PI*.5,true)
	z.put("armchair_red",-2.72,-1.763,.924,FLOOR,.623,true)
	var rug=_fabric(z,_rug(),Vector2(1.49,2.293),Vector3(-1.962,FLOOR+.007,.094))
	rug.rotation=Vector3(-PI*.5,.064,0.)
	for i in 8:
		z.box(Vector3(-3.409+.158*i,3.039,3.664),Vector3(.114,.566,.133),"b4b2a1","steel")
	for y in [2.817,3.254]:
		z.box(Vector3(-2.837,y,3.716),Vector3(1.975,.066,.066),"817868","steel")
	z.collide(z,Vector3(-2.855,3.039,3.664),Vector3(1.241,.566,.137)).set_meta("surface","metal")

	# A single cool tube left working above the charts. Reuse the desk
	# lamp's warm pool instead of adding a shadow pass for each fixture.
	z.box(Vector3(-.337,5.183,-1.323),Vector3(1.353,.116,.268),"676457","steel")
	z.box(Vector3(-.337,5.114,-1.274),Vector3(1.222,.028,.074),"d6e0d7","",false,z,true)
	z.box(Vector3(-.337,5.114,-1.385),Vector3(1.222,.028,.074),"666961")
	z.light(Vector3(-.337,4.864,-1.311),1.26,4.76,"d1dfd8",true)

# These two small opaque, mipmapped surfaces keep the scraps of paper,
# tacks and carpet pattern down to one draw per surface.
static func _fabric(z,img:Image,size:Vector2,at:Vector3):
	img.generate_mipmaps()
	var material=StandardMaterial3D.new()
	material.albedo_texture=ImageTexture.create_from_image(img)
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.roughness=.99
	var face=MeshInstance3D.new()
	face.mesh=QuadMesh.new()
	face.mesh.size=size
	face.material_override=material
	face.position=at
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(face)
	return face

static func _roster(z):
	z.box(Vector3(-.58,4.383,-3.772),Vector3(1.789,.975,.058),"694931","wood")
	var img=Image.create(208,110,false,Image.FORMAT_RGB8)
	img.fill(Color("48483e"))
	img.fill_rect(Rect2i(0,0,208,21),Color("6d2f26"))
	var rng=RandomNumberGenerator.new()
	rng.seed=1247
	for rect in [Rect2i(9,27,42,51),Rect2i(18,68,39,31),Rect2i(62,31,82,69),Rect2i(154,34,43,62)]:
		var p=rect.position
		var w=rect.size.x
		img.fill_rect(Rect2i(p.x+2,p.y+2,w,rect.size.y),Color("2b2724"))
		img.fill_rect(rect,Color("d3bf94") if w<40 else Color("c8c3a9"))
		img.fill_rect(Rect2i(p.x+5,p.y+6,w-15,3),Color("704434"))
		for line in range(p.y+12,rect.end.y-4,5):
			if w>70:
				img.fill_rect(Rect2i(p.x+4,line,w-8,1),Color("746b5f"))
				var cell=rng.randi_range(0,5)
				img.fill_rect(Rect2i(p.x+7+cell*12,line+1,5,3),Color("924633"))
			else:
				img.fill_rect(Rect2i(p.x+5,line,rng.randi_range(w-21,w-9),1),Color("736d60"))
		if w>70:
			for x in range(p.x+5,rect.end.x-4,12):
				img.fill_rect(Rect2i(x,p.y+12,1,52),Color("806f61"))
		img.fill_rect(Rect2i(p.x+(w>>1),p.y+1,3,3),Color("8d2e22"))
	_fabric(z,img,Vector2(1.697,.892),Vector3(-.58,4.383,-3.739))
	z.plaque("Д Е Ж У Р С Т В А",Vector3(-.58,4.741,-3.731),.126,"e2d9bd")

static func _rug():
	var img=Image.create(96,148,false,Image.FORMAT_RGB8)
	var yarn=[Color("70362d"),Color("b69268"),Color("382a26"),Color("924b3d"),Color("584c45")]
	var rng=RandomNumberGenerator.new()
	rng.seed=127
	for y in 148:
		for x in 96:
			var u=mini(x,95-x)
			var v=mini(y,147-y)
			var border=mini(u,v)
			var diamond=absi(u-47)+absi(v-73)
			var idx=0
			if border<13:
				idx=[2,1,2,3,3,4,1 if ((u+v)%6)<3 else 2,4,3,3,2,1,2][border]
			elif diamond<34:
				idx=[1,2,3,1,4,2,1,3,2][diamond>>2]
			elif (u+v)%17==0 or (v-u)%17==0:idx=4
			img.set_pixel(x,y,yarn[idx].darkened(rng.randf_range(0.,.24)))
	return img
