extends RefCounted
# A recessed opening contributes sky bounce into the room. A short cone
# with zero back lobe prevents the opposite building from being lit.
# Keep the emitter on this side of the pane so breaks, sashes and
# mullions continue to cast the existing directional shadows.
static func hang(parent:Node3D,at:Vector3,inward:Vector3,width:float):
	var emitter=SpotLight3D.new()
	emitter.name="WindowReturn%d"%parent.get_child_count()
	parent.add_child(emitter)
	emitter.position=at
	emitter.look_at(parent.to_global(at+inward+Vector3.DOWN*.251),Vector3.UP)
	emitter.spot_angle=57.2
	emitter.spot_angle_attenuation=1.63
	emitter.spot_range=clampf(width*2.57,4.62,7.97)
	emitter.spot_attenuation=.786
	emitter.distance_fade_enabled=true
	emitter.distance_fade_begin=17.
	emitter.distance_fade_length=13.
	emitter.light_energy=0.
	return emitter

static func expose(entries:Array,s):
	if entries.is_empty():return
	var dusk=smoothstep(-.041,.23,s.sun_dir.y)
	var day=s.daylight
	var clear=(1.-s.overcast)*(1.-s.fog)
	var sky=Color("accbe8").lerp(Color("d4e2f1"),s.overcast)
	var direct=Color("ffa768").lerp(Color("ffdfb2"),dusk)
	for lamp in entries:
		var incidence=clampf(lamp.global_basis.z.dot(s.sun_dir),0.,1.)
		var blue=lerpf(.021,1.62,day)*(.92+.11*s.overcast)
		var warm=incidence*clear*day*(.72+.61*dusk)
		lamp.light_energy=blue+warm
		lamp.light_color=sky.lerp(direct,warm/(warm+blue))
