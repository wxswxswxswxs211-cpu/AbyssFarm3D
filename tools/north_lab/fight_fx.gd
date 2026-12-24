extends Node3D

# Encounter time drives every effect, including the short directional flash.
# Keep the same environment mask as the bullet decals to spare hands and loot.
const SURFACES=1<<16
const MAX_DROPS=32
const MAX_MARKS=24
const LIFE=32.
const GRAVITY=Vector3(0.,-11.,0.)
var drops=[]
var marks=[]
var patterns=[]
var flashes=[]
var pulse=0.
var duration=0.
var rng=RandomNumberGenerator.new()
var fleck=BoxMesh.new()
var query=PhysicsRayQueryParameters3D.new()

func setup(g):
	rng.seed=1843
	query.exclude=[g.pawn.get_rid()]
	query.collision_mask=1
	fleck.size=Vector3.ONE
	var material=StandardMaterial3D.new()
	material.albedo_color=Color("761c16")
	material.roughness=.73
	fleck.material=material
	for i in 3:patterns.append(_stain())
	var layer=CanvasLayer.new()
	layer.layer=g.ui.layer-1
	add_child(layer)
	var texture=_edge()
	for side in 2:
		var flash=TextureRect.new()
		flash.texture=texture
		flash.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		flash.mouse_filter=Control.MOUSE_FILTER_IGNORE
		flash.flip_h=side==1
		flash.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		flash.hide()
		layer.add_child(flash)
		flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		flashes.append(flash)

func _edge():
	var image=Image.create(208,117,false,Image.FORMAT_RGBA8)
	for y in 117:
		for x in 208:
			var u=x/207.
			var v=absf(y-58.)/58.
			var rim=maxf(1.-u,pow(v,1.6))
			var intensity=smoothstep(.69,1.,rim)*(1.-smoothstep(.25,.75,u))
			if intensity>0.:
				image.set_pixel(x,y,Color(1.,1.,1.,intensity*(.46+.54*intensity)))
	return ImageTexture.create_from_image(image)

func _stain():
	var image=Image.create(32,32,false,Image.FORMAT_RGBA8)
	for i in 13:
		var center=Vector2(16,16)+Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(4.,13.)
		var radius=rng.randf_range(.7,2.4)
		if i==0:
			center=Vector2(16,16)
			radius=rng.randf_range(5.,7.5)
		for y in range(int(center.y)-8,int(center.y)+9):
			for x in range(int(center.x)-8,int(center.x)+9):
				if x<0 or x>31 or y<0 or y>31:continue
				var d=Vector2(x,y).distance_to(center)/radius+rng.randf_range(-.10,.10)
				if d<1.:
					var color=Color("551411") if d<.76 else Color("360d0c")
					color.a=.91 if i==0 else .76
					image.set_pixel(x,y,color)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func hit(point:Vector3,direction:Vector3,zone:String,lethal:bool):
	if not point.is_finite() or not direction.is_finite():return
	var axis=direction.normalized()
	var count=8 if zone=="head" else 6 if zone=="torso" else 4
	if lethal:count+=3
	for i in count:
		var drop:MeshInstance3D
		if drops.size()>=MAX_DROPS:
			drop=drops.pop_front().mesh
		else:
			drop=MeshInstance3D.new()
			drop.mesh=fleck
			drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(drop)
		var vel=axis*rng.randf_range(.8,2.5)
		# A little backspray remains visible against the dark coat at close range.
		if i%3==0:vel*=-.55
		vel+=Vector3(rng.randf_range(-1.,1.),rng.randf_range(.25,1.65),rng.randf_range(-1.,1.))
		var width=rng.randf_range(.013,.031)
		drop.global_transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*width),point)
		drops.append({"mesh":drop,"velocity":vel,"width":width,"ttl":1.2})

func _stamp(contact,width):
	var body=contact.collider
	var n:Vector3=contact.normal
	if not body is StaticBody3D or n.length_squared()<.9:return
	var mark:Decal
	if marks.size()>=MAX_MARKS:
		mark=marks.pop_front().decal
	else:
		mark=Decal.new()
		mark.cull_mask=SURFACES
		mark.normal_fade=.76
		mark.upper_fade=.04
		mark.lower_fade=.04
		mark.distance_fade_enabled=true
		mark.distance_fade_begin=18.
		mark.distance_fade_length=5.
		add_child(mark)
	var tangent=Vector3.UP if absf(n.y)<.97 else Vector3.RIGHT
	var z=tangent.slide(n).normalized().rotated(n,rng.randf()*TAU)
	var position_on_surface=contact.position+n*float(body.get_meta("impact_offset",.006))
	var size=width*rng.randf_range(3.,6.)
	mark.size=Vector3(size,float(body.get_meta("impact_depth",.052)),size*1.25)
	mark.texture_albedo=patterns[rng.randi_range(0,patterns.size()-1)]
	mark.modulate=Color.WHITE
	mark.global_transform=Transform3D(Basis(n.cross(z),n,z),position_on_surface)
	# The decal stays owned by this session, even when landing on a moving door.
	var local=body.global_transform.affine_inverse()*mark.global_transform
	marks.append({"decal":mark,"surface":body,"offset":local,"ttl":LIFE})

func hurt(side:float,blocked:bool):
	duration=.18 if blocked else .44
	pulse=duration
	var tone=Color("ced2c8") if blocked else Color("911d17")
	for i in flashes.size():
		var bias=clampf(side,-1.,1.)*(-1. if i==0 else 1.)
		tone.a=(.28 if blocked else .62)*(.68+.32*bias)
		flashes[i].self_modulate=tone
		flashes[i].modulate=Color.WHITE
		flashes[i].show()

func tick(dt:float):
	if dt<=0.:return
	if pulse>0.:
		pulse=maxf(0.,pulse-dt)
		for flash in flashes:
			flash.modulate.a=smoothstep(0.,1.,pulse/duration)
			flash.visible=pulse>0.
	for i in range(marks.size()-1,-1,-1):
		var row=marks[i]
		row.ttl-=dt
		if row.ttl<=0. or not is_instance_valid(row.surface) or not row.surface.is_inside_tree():
			row.decal.free()
			marks.remove_at(i)
		else:
			row.decal.global_transform=row.surface.global_transform*row.offset
			row.decal.modulate.a=smoothstep(0.,4.,row.ttl)
	if drops.is_empty():return
	var space=get_world_3d().direct_space_state
	for i in range(drops.size()-1,-1,-1):
		var d=drops[i]
		d.ttl-=dt
		query.from=d.mesh.global_position
		query.to=query.from+d.velocity*dt+GRAVITY*(.5*dt*dt)
		var contact=space.intersect_ray(query)
		if contact or d.ttl<=0.:
			if contact:_stamp(contact,d.width)
			d.mesh.free()
			drops.remove_at(i)
			continue
		d.velocity+=GRAVITY*dt
		var along:Vector3=d.velocity.normalized()
		var up=Vector3.RIGHT if absf(along.y)>.96 else Vector3.UP
		var stretch=clampf(d.velocity.length()*.72,1.,3.)
		var shape=Basis.looking_at(along,up).scaled_local(Vector3(1.,1.,stretch)*d.width)
		d.mesh.global_transform=Transform3D(shape,query.to)

func reset():
	pulse=0.
	for flash in flashes:flash.hide()
	for d in drops:d.mesh.free()
	for m in marks:m.decal.free()
	drops.clear()
	marks.clear()
