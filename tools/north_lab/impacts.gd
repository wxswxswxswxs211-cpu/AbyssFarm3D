extends RefCounted
# Local to a street session. Never write impact nodes or surface IDs to a save.
const LIMIT=128
const SURFACE_LAYER=1<<16
const FORMS=preload("res://shot_response.gd").FORMS
const EROSION={
	"side":Vector3(4.,9.,6.),"short":Vector3(4.9,10.,9.),"wheel":Vector3(5.6,11.6,10.),
	"heavy":Vector3(7.5,14.,13.),"scope":Vector3(5.2,13.6,17.),"long":Vector3(4.4,12.7,14.),
	"heavy_scope":Vector3(7.2,15.8,20.),"arrow":Vector3(3.2,6.1,3.),"signal":Vector3(2.1,15.,2.),
	"buck":Vector3(4.,9.,6.),"slug":Vector3(7.8,12.7,9.),"bird":Vector3(3.2,8.,4.),"rim":Vector3(3.8,7.6,6.)
}
const PALETTES={
	"glass":["434950","727379","eeeeed","b8c7cd"],
	"snow":["332f2b","737774","f8f3e8","cbd4db"],
	"textile":["131517","494649","b4a68f","716659"],
	"stone":["100e0b","473e33","c5b6a0","6f6153"],
	"wood":["140d06","382111","b38a58","5d3820"],
	"metal":["07090b","323233","d5c6ae","625d56"],
	"earth":["1e1b16","514c42","938b7c","474035"]
}
var pool=[]
var textures={}
var holes={}
var spray=preload("res://surface_burst.gd").new()
var cursor=0
var count=0
var latest:Decal
var rng=RandomNumberGenerator.new()

func setup(g):
	rng.seed=59213
	spray.setup(g)
	# At this point only the fixed environment and its doors are loaded.
	# Camera arms, avatars and loot must not receive a wall projection.
	for m in g.zone.find_children("*","MeshInstance3D",true,false):
		if m.skin==null:m.layers|=SURFACE_LAYER
	for kind in PALETTES:
		textures[kind]=[]
		for i in 3:textures[kind].append(pattern(kind))

func pattern(kind,family="rifle",rear=false):
	var abrasion=EROSION.get(family,Vector3(5.,11.7,12.))
	var core=abrasion.x*(1.34 if rear else 1.)
	var rim=abrasion.y*(1.24 if rear else 1.)
	var cuts=int(abrasion.z)+(5 if rear else 0)
	if kind=="glass":cuts+=4
	if kind in ["earth","snow"]:cuts=0
	var image=Image.create(64,64,false,Image.FORMAT_RGBA8)
	var pal=PALETTES[kind]
	var phase=rng.randf_range(-PI,PI)
	var chips=[]
	for i in cuts:
		var a=rng.randf_range(-PI,PI)
		if kind in ["wood","textile"] and i%3:a=(-1. if i%2 else 1.)*PI*.5+rng.randf_range(-.34,.34)
		chips.append(Vector3(a,rng.randf_range(15.,30.),rng.randf_range(-.017,.017)))
	for y in 64:
		for x in 64:
			var p=Vector2(x-31.5,y-31.5)
			if kind in ["wood","textile"]:p.x*=1.28
			if family=="arrow":p.y*=1.47
			var r=p.length()
			var a=p.angle()
			var edge=r+sin(a*7.+phase)*1.4+sin(a*11.-phase)*.8+rng.randf_range(-1.,1.)
			var index=-1
			var alpha=1.
			if r<core+.47*cos(5.*a):index=0
			elif edge<lerpf(core,rim,.45):index=1
			elif edge<rim:
				index=2 if cos(a+phase)>.2 else 3
				alpha=rng.randf_range(.67,1.)
			elif edge<rim+6.:
				index=3;alpha=(rim+6.-edge)*.094
			if r>core+1.5 and cuts>0:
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

# Build rarely seen combinations only on contact. Keep the original
# masonry set and never create a texture per shot.
func pick(kind,family,rear):
	if family=="rifle" and not rear:return textures[kind][rng.randi_range(0,2)]
	var key=kind+"_"+family+("_out" if rear else "")
	if not key in holes:holes[key]=pattern(kind,family,rear)
	return holes[key]

func contact(f,hit,family,rear=false):
	if not rear and hit.collider.has_meta("paper_lane"):hit.collider.get_meta("paper_lane").call(hit.position)
	var material=hit.collider.get_meta("surface","stone")
	if material=="earth" and hit.normal.y>.57 and f.g.region.powder_at(f.g,hit.position)>.055:
		material="snow"
	if hit.position.distance_squared_to(f.g.cam.global_position)<99.*99.:
		spray.impact(hit.position,hit.normal,material,family,rear)
	stamp(hit,family in ["buck","bird"],family,rear,material)

func stamp(hit,pellet,family="",rear=false,material=""):
	var body=hit.collider
	if not is_instance_valid(body) or not body is StaticBody3D:return
	var n:Vector3=hit.normal
	if not n.is_finite() or n.length_squared()<.9:return
	var kind=material if material else body.get_meta("surface","stone")
	if kind=="plaster":kind="stone"
	if kind not in textures:return
	if family not in FORMS:family="buck" if pellet else "rifle"
	var size=FORMS[family][0]*rng.randf_range(.962,1.04)*(1.31 if rear else 1.)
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
			pool.remove_at(cursor);stamp(hit,pellet,family,rear,material);return
		if body!=decal.get_parent():decal.reparent(body,false)
	decal.texture_albedo=pick(kind,family,rear)
	decal.set_meta("profile",family)
	decal.set_meta("exit_face",rear)
	decal.set_meta("surface",kind)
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
	spray.clear()
	for mark in pool:
		if is_instance_valid(mark):mark.free()
	pool.clear()
	latest=null;cursor=0;count=0
