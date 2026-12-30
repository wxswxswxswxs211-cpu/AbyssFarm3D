extends RefCounted
# Cosmetic surface films, in the same frame as the equipped items. Garment
# saturation, insulation, core temperature and the save remain Tailor's job.
const Locks=preload("res://hair_styles.gd")
var face=0.
var locks=0.
var ends=0.
var frost=0.
var wrists=0.
var toes=0.
var shins=0.
var hands=0.
var wait=0.
var previous=Vector4(-2.,-2.,-2.,-2.)
var dye=Vector2(-2.,-2.)
var previous_face=-2.
var previous_hair=Vector3(-2.,-2.,-2.)
var active=-1
var uncovered=false
var tucked=false
var hand_id=""
var top_id=""
var long_sleeve=false
var long_leg=false
var shod=false

func forget():
	previous_face=-2.
	previous=Vector4(-2.,-2.,-2.,-2.)
	dye=Vector2(-2.,-2.)
	previous_hair=Vector3(-2.,-2.,-2.)
	active=-1
	wait=0.

func reset():
	face=0.;locks=0.;ends=0.;frost=0.
	wrists=0.;hands=0.;toes=0.;shins=0.
	forget()

static func layer(last,dt,soak,fall,dry):
	if soak>.0:return move_toward(last,1.,dt*(.54+2.41*soak))
	if fall>.0:return move_toward(last,1.,dt*fall)
	return move_toward(last,0.,dt*dry)

func advance(dt,air,hearth,rain,snow,line,cap,covered,visor,gloves,sleeves,pants,boots):
	# Heights in local metres follow the same normalized waterline as
	# Sea.wet. An open helmet covers roots but not a cheek or loose ends.
	var dry=.43+smoothstep(-7.,34.,air)*.85+(4.1 if hearth else 0.)
	var low=rain+.087*snow
	var crown=float(not cap and not covered)
	var protect=float(not covered and not visor)
	var skin_flow=low*protect*(.51 if cap else 1.)
	var thin=low*float(not covered and not visor)
	var wet_head=smoothstep(1.27,1.57,line)
	var submerged=smoothstep(1.43,1.67,line)
	var melt=1.65 if hearth or line>1.2 or rain>.02 else .032+.37*smoothstep(-4.,11.,air)
	var lost=frost
	frost=move_toward(frost,1.,dt*.027) if snow>.0 and crown>0. and line<1.2 and not hearth else move_toward(frost,0.,dt*melt)
	var thaw=maxf(lost-frost,.0) if crown>0. and air>0. else 0.
	face=layer(face,dt,wet_head,skin_flow*.154,.048*dry)
	locks=minf(1.,layer(locks,dt,submerged,.059*low*crown,.019*dry)+thaw*.341)
	ends=layer(ends,dt,wet_head,.082*thin,.024*dry)
	wrists=layer(wrists,dt,smoothstep(.57,.92,line),.096*low*float(not sleeves),.042*dry)
	hands=layer(hands,dt,smoothstep(.57,.77,line),.126*low*float(not gloves),.061*dry)
	shins=layer(shins,dt,smoothstep(.145,.49,line),.064*low*float(not pants),.031*dry)
	toes=layer(toes,dt,smoothstep(.012,.084,line),.063*low*float(not boots),.032*dry)

# Resolve worn slots at the same time and on the same mesh as the
# clothing itself. Slot lookups scan the world inventory. The visor and
# waterline can still change every physics step without a wardrobe change.
func dress(g,glove,coat,trousers,feet):
	hand_id=glove
	top_id=g.kit.equipped("top")
	long_sleeve=coat
	long_leg=trousers
	shod=feet!=""
	if is_instance_valid(g.signs.near_skin):publish(g,g.signs)

func tick(g,s,dt):
	var k=g.kit
	var snow=k.outdoors and k.snowing()
	var rain=float(k.outdoors and not snow)
	var line=g.Sea.submerged(g)/g.identity.factor()
	var hood=g.mask.visible
	var cap=not g.looks.hair.visible
	var visor=k.outdoors and cap and not hood and s.mist.shield(g)
	advance(dt,k.air_here,k.hearth_close,rain,float(snow),line,cap,hood,visor,
			hand_id!="",long_sleeve,long_leg,shod)
	wait-=dt
	if wait<=0.:
		wait=.078
		publish(g,s)

func publish(g,s):
	# Upload at most one packet per rig when its film visibly changes.
	# Bind-space shading is shared by the world and near view.
	var body=(Vector4(wrists,hands,shins,toes)*200.).round()*.005
	var cloth=Vector2(g.kit.wet.get(hand_id,0.),g.kit.wet.get(top_id,0.))*.01
	cloth=(cloth*200.).round()*.005
	if previous!=body or dye!=cloth:
		previous=body;dye=cloth
		for rig in [g.skin,s.near_skin]:
			if not is_instance_valid(rig):continue
			rig.set_instance_shader_parameter(&"bare_film",body)
			rig.set_instance_shader_parameter(&"wrist_film",cloth)
	var look=g.looks
	var value=snappedf(face,.005)
	if value!=previous_face:
		look.face_mat.set_shader_parameter(&"rainfall",value)
		previous_face=value
	var cut=g.identity.style.hair if g.identity.fitted else int(look.profile().hair)+1
	var water=(Vector3(locks,ends,frost)*200.).round()*.005
	if water==previous_hair and active==cut and uncovered==look.hair.visible and tucked==look.hem.visible:return
	previous_hair=water
	active=cut
	uncovered=look.hair.visible
	tucked=look.hem.visible
	var field=Vector3(water.x,water.y,water.z if look.hair.visible else 0.)
	Locks.apply_to(look.hair.get_child(cut),&"rain_coat",field)
	Locks.apply_to(look.under,&"rain_coat",field)
	if look.hem.visible:Locks.apply_to(look.hem,&"rain_coat",Vector3(water.x,water.y,0.))
