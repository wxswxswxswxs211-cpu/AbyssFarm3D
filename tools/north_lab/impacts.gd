extends RefCounted
# Local to a street session. Never write impact nodes or surface IDs to a save.
const LIMIT=128
const SURFACE_LAYER=1<<16
const PALETTES={
	"stone":["100e0b","473e33","c5b6a0","6f6153"],
	"wood":["140d06","382111","b38a58","5d3820"],
	"metal":["07090b","323233","d5c6ae","625d56"],
	"earth":["1e1b16","514c42","938b7c","474035"]
}
var pool=[]
var textures={}
var cursor=0
var count=0
var latest:Decal
var rng=RandomNumberGenerator.new()

func setup(g):
	rng.seed=59213
	# At this point only the fixed environment and its doors are loaded.
	# Camera arms, avatars and loot must not receive a wall projection.
	for m in g.zone.find_children("*","MeshInstance3D",true,false):
		if m.skin==null:m.layers|=SURFACE_LAYER
	for kind in PALETTES:
		textures[kind]=[]
		for i in 3:textures[kind].append(pattern(kind))

func pattern(kind):
	var image=Image.create(64,64,false,Image.FORMAT_RGBA8)
	var pal=PALETTES[kind]
	var phase=rng.randf_range(-PI,PI)
	var chips=[]
	for i in 12:
		var a=rng.randf_range(-PI,PI)
		chips.append(Vector3(a,rng.randf_range(15.,30.),rng.randf_range(-.017,.017)))
	for y in 64:
		for x in 64:
			var p=Vector2(x-31.5,y-31.5)
			if kind=="wood":p.x*=1.2
			var r=p.length()
			var a=p.angle()
			var edge=r+sin(a*7.+phase)*1.4+sin(a*11.-phase)*.8+rng.randf_range(-1.,1.)
			var index=-1
			var alpha=1.
			if r<5.+.47*cos(5.*a):index=0
			elif edge<8.:index=1
			elif edge<11.7:
				index=2 if cos(a+phase)>.2 else 3
				alpha=rng.randf_range(.67,1.)
			elif edge<17.:
				index=3;alpha=(17.-edge)*.094
			if r>9. and kind!="earth":
				for v in chips:
					if r>v.y:continue
					var d=absf(angle_difference(a,v.x+v.z*(r-10.)))*r
					if d<.54+.04*(v.y-r):
						index=1 if d<.54 else 2
						alpha=maxf(alpha if edge<16. else 0.,clampf((v.y-r)*.17,0.,.81))
						break
			if index>=0:
				var c=Color(pal[index]).darkened(rng.randf_range(0.,.19))
				c.a=alpha
				image.set_pixel(x,y,c)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func stamp(hit,pellet):
	var body=hit.collider
	if not is_instance_valid(body) or not body is StaticBody3D:return
	var n:Vector3=hit.normal
	if not n.is_finite() or n.length_squared()<.9:return
	var kind=body.get_meta("surface","stone")
	if kind not in textures:return
	var size=rng.randf_range(.067,.084) if pellet else rng.randf_range(.126,.147)
	var decal:Decal
	if pool.size()<LIMIT:
		decal=Decal.new()
		decal.cull_mask=SURFACE_LAYER
		decal.normal_fade=.72
		decal.upper_fade=.04;decal.lower_fade=.04
		decal.distance_fade_enabled=true
		decal.distance_fade_begin=26.;decal.distance_fade_length=9.
		pool.append(decal)
		body.add_child(decal)
	else:
		decal=pool[cursor]
		if not is_instance_valid(decal):
			pool.remove_at(cursor);stamp(hit,pellet);return
		if body!=decal.get_parent():decal.reparent(body,false)
	decal.texture_albedo=textures[kind][rng.randi_range(0,2)]
	var depth=float(body.get_meta("impact_depth",.092))
	decal.size=Vector3(size,depth,size)
	var tangent=Vector3.UP if absf(n.y)<.97 else Vector3.RIGHT
	var roll=rng.randf_range(-.15,.15) if kind=="wood" else rng.randf_range(-PI,PI)
	var z=tangent.slide(n).normalized().rotated(n,roll)
	var point=hit.position+n*float(body.get_meta("impact_offset",.012))
	decal.global_transform=Transform3D(Basis(n.cross(z),n,z),point)
	decal.show()
	latest=decal
	count+=1
	cursor=(cursor+1)%LIMIT

func clear():
	for mark in pool:
		if is_instance_valid(mark):mark.free()
	pool.clear()
	latest=null;cursor=0;count=0
