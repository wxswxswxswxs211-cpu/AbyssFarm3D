extends RefCounted
# One mask per occupied shop. Occluders come from the actual furniture
# footprints. R stores projected support, G tall contact. B is a walked path.
# These channels shade diffuse light only. A sunlit path can still reflect.
const RES=Vector2i(256,192)
static var mats={}
static func uv(q:Vector2,extent:Vector2):
	return Vector2i(((q/extent+Vector2(.5,.5))*Vector2(RES)).round())

static func ink(source,extent:Vector2,p:Vector2,span:Vector2,color:Color):
	var a=uv(p-span*.5,extent)
	var b=uv(p+span*.5,extent)
	var clip=Rect2i(a,(b-a).max(Vector2i.ONE)).intersection(Rect2i(Vector2i.ZERO,RES))
	if clip.has_area():source.fill_rect(clip,color)

static func mask(room,lot):
	if mats.has(lot.seed):return mats[lot.seed]
	var size=lot.dim
	var image=Image.create_empty(RES.x,RES.y,false,Image.FORMAT_RGBA8)
	image.fill(Color(.0,.0,.0))
	var frame=room.global_transform.affine_inverse()
	var front=Vector2(.0,.5*size.y)
	ink(image,size,Vector2(.0,size.y*.139),Vector2(1.79,size.y*.708),Color(.0,.0,.94))
	ink(image,size,Vector2(.0,.0),Vector2(size.x*.801,1.46),Color(.0,.0,.566))
	for normal in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var z=normal*size*.47
		var span=normal.abs()*.787+Vector2(normal.y,normal.x).abs()*size
		ink(image,size,z,span,Color(.473,.64,.0))
	ink(image,size,front,Vector2(1.677,2.616),Color(.0,.0,1.))
	for collider in room.find_children("*","CollisionShape3D",true,false):
		if not collider.shape is BoxShape3D:continue
		var ext=collider.shape.size
		var box=frame*collider.global_transform*AABB(-ext*.5,ext)
		var point=box.get_center()
		var bottom=box.position.y
		if bottom>.983 or box.end.y<.062 or box.size.x>size.x-.366:continue
		var space=Vector2(box.size.x,box.size.z)
		var shade=lerpf(.94,.417,clampf(bottom,0.,1.))
		ink(image,size,Vector2(point.x,point.z),space+Vector2.ONE*.061,Color(shade,clampf(box.end.y*.424,.08,1.),.0))
	image.generate_mipmaps()
	var tex=ImageTexture.create_from_image(image)
	mats[lot.seed]=tex
	return tex

static func paint(room,lot,material):
	var skin=material.duplicate(false)
	skin.set_shader_parameter("interior_field",mask(room,lot))
	skin.set_shader_parameter("floorplate",lot.dim)
	room.material_override=skin
