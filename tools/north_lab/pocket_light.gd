extends RefCounted
# A single world-space flame follows whichever copy of the lighter is visible.
# Flame and lamp remain siblings of the actor. Do not inherit viewmodel scale.
var active=""
var wick:Node3D
var tip:MeshInstance3D
var glow:OmniLight3D
var sound:AudioStreamPlayer
var noises={}
var phase=0.
var current=""

func setup(g):
	glow=OmniLight3D.new()
	glow.name="PocketLight"
	glow.light_color=Color("ffbc78")
	glow.light_energy=.88
	glow.light_indirect_energy=.0
	glow.omni_range=3.85
	glow.omni_attenuation=.335
	glow.light_specular=.14
	glow.shadow_enabled=true
	glow.shadow_bias=.038
	glow.shadow_normal_bias=.44
	glow.hide()
	g.add_child(glow)
	tip=MeshInstance3D.new()
	tip.name="WickFlame"
	tip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tip.mesh=make_flame()
	tip.hide()
	g.add_child(tip)
	sound=AudioStreamPlayer.new()
	sound.name="PocketStriker"
	sound.volume_db=-16.
	sound.bus=preload("res://north_options.gd").AUDIO.steps
	g.add_child(sound)
	for k in ["strike","cap","snap"]:
		noises[k]=AudioStreamOggVorbis.load_from_file("res://sfx/pocket."+k+".ogg")

func make_flame():
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_is_srgb=true
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var geo=SurfaceTool.new()
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	geo.set_material(m)
	var rings=[[0.,.0018,"7e98d3"],[.003,.0034,"ddd8bd"],[.006,.0043,"fffce2"],[.013,.0039,"fff3b4"],[.022,.0019,"ffb24c"],[.034,.00001,"ce6026"]]
	for j in range(1,rings.size()):
		for i in 7:
			for t in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var r=rings[j-1+t.y]
				var angle=TAU*float(i+t.x)/7.
				geo.set_color(Color(r[2]))
				geo.add_vertex(Vector3(cos(angle)*r[1]+r[0]*.048,r[0],sin(angle)*r[1]))
	return geo.commit()

func hide():
	if is_instance_valid(tip):tip.hide()
	if is_instance_valid(glow):glow.hide()

func snuff():
	hide()
	wick=null
	active=""
	current=""

func available(g):
	return g.active!="" and g.active in g.life.LIGHTERS and g.owns(g.active)

func invalid(g):
	return g.motor.seat>=0 or g.rest_seat.sitting or g.placing.pending() or g.region.port.freight.carrying or g.Sea.swimming(g) or not available(g)

func swap(g):
	wick=null
	if active and (active!=g.active or invalid(g)):snuff()

func toggle(g):
	if not available(g):return false
	if invalid(g) or g.inspection or g.lock!="" or g.frozen:return true
	var flip=g.WORLD[g.active][1]=="flip"
	sound.stream=noises[("cap" if flip else "strike") if not active else "snap"]
	sound.pitch_scale=1.05 if flip else .97
	sound.play()
	if active:snuff()
	else:
		active=g.active
		phase=.0
		sync(g,0.)
	return true

func sync(g,dt):
	if not active:return
	if active!=g.active or invalid(g):
		snuff()
		return
	var fp=g.first and not g.portrait
	var part=g.pov_prop if fp else g.hand_prop
	if not is_instance_valid(part) or not part.visible or (fp and not g.hand_view.visible) or g.lock not in ["","present"] or g.held:
		hide()
		return
	var view="eyes" if fp else "body"
	if view!=current or not is_instance_valid(wick):
		current=view
		wick=part.find_child("Wick",true,false)
	if not wick:
		snuff()
		return
	phase+=dt
	var flicker=sin(phase*17.1)*.48+sin(phase*26.3)*.26+sin(phase*33.7)*.18
	var draft=(.17 if g.run else .064)+(.23 if g.kit.raining and not g.kit.shelter else .0)
	var size=clampf(wick.global_basis.get_scale().y,.06,1.34)
	var flame_base=wick.global_position
	var up=(Vector3.UP+Vector3(.12*flicker,0.,sin(phase*13.1)*draft).rotated(Vector3.UP,g.yaw)).normalized()
	tip.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,up)).scaled(Vector3(1.,.92+flicker*.15,1.)*size),flame_base)
	tip.show()
	var point=flame_base+up*.049*size
	var src=g.eye()
	var wall=g.cast(src,point)
	if wall:point=wall.position+wall.position.direction_to(src)*.045
	glow.global_position=point
	glow.light_energy=(.68+.086*flicker)*(.48+.52*smoothstep(.0,.138,phase))
	glow.show()
