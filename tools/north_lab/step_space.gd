extends RefCounted

# One short return for the player's feet, clothing and winded voice.
# Keep the attack, settings gain and the measured AI hearing radius dry.
const BUS=preload("res://north_options.gd").AUDIO.steps
const AXES=[Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]
const SURFACE={"Wood":.66,"Dirt":.36,"Grass":.17,"Gravel":.62,"Stairs":1.04,"Metal":1.07}
var room:AudioEffectReverb
var goal=0.
var level=0.
var quiet=1.
var walls=0
var overhead=false

func mount():
	if room:return
	var i=AudioServer.get_bus_index(BUS)
	if i<0:return
	room=AudioEffectReverb.new()
	room.resource_name="ShortRoom"
	room.dry=1.;room.wet=0.
	room.predelay_msec=21.
	room.predelay_feedback=.021
	room.hipass=.085
	room.spread=.61
	room.room_size=.247
	room.damping=.638
	AudioServer.add_bus_effect(i,room)

func release():
	if not room:return
	var i=AudioServer.get_bus_index(BUS)
	if i>=0:
		for j in AudioServer.get_bus_effect_count(i):
			if AudioServer.get_bus_effect(i,j)==room:
				AudioServer.remove_bus_effect(i,j)
				break
	room=null

func silence():
	quiet=1.;goal=0.;level=0.
	if room:room.wet=0.

# A porch or tree alone is not a room. Sample static world geometry at
# ear height on contact only. A low fence, the player and the floor do
# not create a return. Open walls and nearby openings admit more air.
func listen(g,ground,sheltered:bool,snow:float):
	var p=g.pawn.position+Vector3.UP*(1.43*g.identity.factor())
	var enclosure=0.
	walls=0
	for axis in AXES:
		var hit=g.cast(p,p+axis*8.2)
		if hit.is_empty() or absf(hit.normal.y)>.45:continue
		var surface=hit.collider.get_meta("surface","")
		if surface in ["earth","boundary","leaves"]:continue
		var distance=p.distance_to(hit.position)
		var bounce=lerpf(1.,.39,smoothstep(1.4,8.2,distance))
		if surface in ["wood","plank"]:bounce*=.8
		walls+=1
		enclosure+=bounce*.25
	var roof=g.cast(p,p+Vector3.UP*7.25)
	overhead=not roof.is_empty() and roof.normal.y<-.5
	# Long halls may have no side wall within reach. Let a tall
	# continuous ceiling carry the tail between distant columns.
	var ceiling=.103 if overhead and sheltered else .043 if overhead or sheltered else 0.
	var room_gain=ceiling+enclosure*(.219 if sheltered or overhead else .084)
	var blanket=lerpf(1.,.31,clampf(snow/.19,0.,1.))
	goal=clampf(room_gain*SURFACE.get(ground,1.)*blanket,0.,.375)
	if quiet>.71:
		level=goal
		if room:room.wet=level
	quiet=0.

func tick(dt):
	quiet+=dt
	if level==goal:return
	level=move_toward(level,goal,dt*1.29)
	if room:room.wet=level
