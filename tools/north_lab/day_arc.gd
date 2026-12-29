extends RefCounted
# Day, weather and altitude drive the illumination of the streamed coast.
# The light meter follows the astronomical clock. Muzzle flashes and
# specular reflections never move the exposure of the rest of the frame.
const BASE_RANGE=308.
const MAX_RANGE=967.
const MIN_RANGE=18.

static func range_for(s,open_land:float)->float:
	var street=lerpf(169.,BASE_RANGE,s.daylight)-s.overcast*72.
	var reach=lerpf(456.,MAX_RANGE,s.daylight)-s.overcast*289.
	return lerpf(lerpf(street,reach,open_land),MIN_RANGE,s.fog)

static func at(z,p:Vector3):
	var q=Vector2(p.x+86.,p.z+27.).abs()
	var edge=maxf(q.x-195.,q.y-272.)
	z.openness=smoothstep(-96.,184.,edge)
	z.env.fog_depth_end=range_for(z.shift,z.openness)
	# The same origin anchors the cloud shadow, sky and mirrored sky.
	# Movement is sub-texel outside a two metre change of cell.
	var here=Vector2(p.x,p.z)
	if z.bank_from.distance_squared_to(here)<4.:return
	z.bank_from=here
	z.clouds.set_shader_parameter("bank_from",here)
	if z.reflected:z.reflected.set_shader_parameter("bank_from",here)

static func colour(z,twilight):
	var s=z.shift
	var env=z.env
	var sun=z.sun
	var d=s.daylight
	var cover=s.overcast
	var fog=s.fog
	var high=smoothstep(.024,.81,s.sun_dir.y)
	var winter=clampf(s.snow_depth/.17,0.,1.)
	var gap=1.-smoothstep(.36,.985,cover)
	var pass_light=(1.-.953*pow(cover,1.34))*(1.-.88*fog)
	# Raise the clear key, soften it in high cloud. Rapidly attenuate the
	# last few degrees to avoid a jump at the moon's change of direction.
	var key=lerpf(.112,lerpf(.776,1.59,high),d)
	sun.light_energy=key*pass_light*smoothstep(.001,.125,absf(s.sun_dir.y))
	sun.light_color=Color("93accb").lerp(Color("ffefd7").lerp(Color("fff7e6"),high),d).lerp(Color("ffb070"),twilight)
	sun.shadow_blur=1.088+.719*cover+.255*(1.-high)
	sun.shadow_opacity=.974-.253*cover-.24*fog
	# Clear skylight is blue in shadow. Cloud cover turns it a neutral,
	# diffuse grey. Snow raises indirect light while the lens stops down.
	var clear=Color("aebfda").lerp(Color("c6d6ea"),winter)
	var wind=clear.lerp(Color("d8dce1"),cover)
	var ambient=Color("8298b5").lerp(wind,d).lerp(Color("bd9f9a"),twilight*.446)
	env.ambient_light_color=ambient
	env.ambient_light_energy=lerpf(.124,.328+.075*cover+.049*winter,d)*(1.-.612*s.interior)
	env.tonemap_agx_contrast=lerpf(1.225,1.369,d)-.042*cover
	env.tonemap_exposure=lerpf(1.536,1.25,d)*(1.+.21*s.interior)*(1.-.121*winter*d)
	env.tonemap_agx_white=lerpf(9.5,14.,d)
	z.clouds.set_shader_parameter("shelter",s.interior)
	var haze=Color("bccee2").lerp(Color("788592"),cover).lerp(Color("a7b3bb"),fog)
	var horizon=Color("435369").lerp(haze,d).lerp(Color("ffc090"),twilight*.689)
	env.fog_light_color=horizon
	env.fog_light_energy=lerpf(.363,1.246,d)
	env.fog_depth_begin=lerpf(8.5,1.4,fog)
	env.fog_depth_end=range_for(s,z.openness)
	env.fog_depth_curve=lerpf(1.343-.264*cover,.76,fog)
	env.fog_sky_affect=fog*.74
	if z.post:
		var plate=z.post.material_override
		plate.set_shader_parameter("sun_arc",s.sun_dir)
		plate.set_shader_parameter("clock_arc",(s.day*s.DAY+s.minute)/(s.DAY*s.YEAR))
		plate.set_shader_parameter("light_meter",Vector4(d,cover,fog,s.interior))
		plate.set_shader_parameter("air_tint",horizon)
		plate.set_shader_parameter("broken_light",gap*high*d*(1.-fog)*smoothstep(.01,.47,cover))
	return horizon
