extends RefCounted
# The gait follows distance. A leg in its stance phase moves rearward
# while its shoulder moves forward. Knees lift during the return swing.
const BOOK=preload("res://large_game.gd")
const U=Vector3.UP
const BEHAVIOR={
	"stag":[96,1.13,8.1,2.28,.13],"hind":[86,1.19,8.35,2.04,.12],
	"boar":[102,.95,6.74,1.39,.081],"cow":[125,.87,4.46,2.15,.112],
	"bear":[204,1.23,6.24,2.18,.161]}
var id:String
var kind:String
var species:String
var model:Node3D
var limbs=[]
var rig:Node3D
var neck:Node3D
var head:Node3D
var ears=[]
var tail:Node3D
var data
var home:Vector3
var key:String
var pattern
var health:int
var step=.0
var offset=.0
var age=.0
var speed=.0
var mode="rest"
var graze=.0
var duration=.0
var alarm=.0
var lean=0.
var focus=Vector3.ZERO
var goal=Vector3.ZERO
var flank=1.
var spent=.0
var motion=.0
var bite=false
var stiff=.0
var shelf=0.
var scale_=1.
var voice=.0

func setup(parent,book,name_,breed,seed_,where,size_):
	id=name_;kind=breed;scale_=size_
	species="stag" if kind=="hind" else kind
	data=BOOK.SPECIES[species]
	pattern=BEHAVIOR[kind]
	health=pattern[0]
	model=book.model(kind)
	model.set_meta("large_animal",id)
	parent.add_child(model)
	model.scale=Vector3.ONE*size_
	model.position=where
	model.rotation.y=seed_
	rig=model.get_node("Rig")
	neck=rig.get_node("Nape")
	head=neck.get_node("Head")
	tail=rig.get_node("Switch")
	ears=[head.get_node("EarL"),head.get_node("EarR")]
	for s in ["FL","FR","HL","HR"]:
		var a=rig.get_node(s)
		limbs.append([a,a.get_node("Knee"),a.get_node("Knee/Hoof")])
	home=where;goal=home
	offset=fposmod(seed_*7.45,TAU)
	flank=-1. if offset<PI else 1.
	voice=5.6+offset*3.25;duration=1.8+offset
	for piece in model.find_children("*","MeshInstance3D",true,false):
		piece.visibility_range_end=184.
		piece.visibility_range_end_margin=18.
	# Opening poses are varied within the herd without copying any mesh.
	if offset<4.:mode="browse"
	animate(.04)

func targets():
	var x=data.shoulder.x
	var wide=.197 if species in ["boar","stag"] else .39 if kind=="bear" else .349
	var torso_height=wide*1.096
	return [["head",head.to_global((data.nose-data.head)*.35),Vector3(.136,.152,.244) if species=="stag" else Vector3(.2,.169,.241) if kind=="boar" else Vector3(.21,.214,.276)],
		["torso",model.to_global(Vector3(.0,data.shoulder.y,-.021)),Vector3(wide,torso_height,(data.hip.z-data.shoulder.z)*.688)],
		["torso",neck.to_global((data.head-data.neck)*.42),Vector3(x,x*1.3,x*1.46)]]

func state(what,seconds):
	mode=what
	duration=seconds
	spent=0.
	bite=false

func direction():
	return Vector3.FORWARD.rotated(U,model.rotation.y)

func animate(dt):
	age+=dt
	var t=age+offset
	if health<=0:
		var a=smoothstep(.0,1.,spent)
		rig.rotation.z=a*flank*1.49
		rig.position.y=data.shoulder.y*lerpf(1.,(.229 if species=="stag" else .382),a)
		neck.rotation.x=lerpf(neck.rotation.x,-.224,a)
		for bones in limbs:bones[0].rotation.x=lerpf(bones[0].rotation.x,flank*.25,a)
		return
	var low=1. if mode=="browse" else .0
	graze=move_toward(graze,low,dt*(.91 if low>0. else 3.95 if alarm>0. else 1.08))
	var alert=1. if mode in ["threat","watch","hunt","maul"] else .0
	motion=lerpf(motion,alert,1.-exp(-dt*7.4))
	var run=smoothstep(1.53,3.5,speed)
	var stride=pattern[3]*(.573+.56*run)
	step=fposmod(step+speed*dt/stride,1.)
	var active=smoothstep(.0,.78,speed)
	var swing=lerpf(.364,.772,run)*active
	var pitch=.0;var raise=.0
	if mode=="maul":
		var wind=smoothstep(0.,.31,spent)
		var lunge=smoothstep(.31,.49,spent)
		var back=smoothstep(.5,.889,spent)
		pitch=(wind*.203-lunge*.37+back*.167)
		raise=clampf(wind-lunge*.87-back*.13,0.,1.)
		if species=="boar":pitch*=-.69
	rig.rotation.x=pitch+.026*active*sin(TAU*step*2.)-.054*graze+.015*sin(t*2.)
	rig.rotation.z=lean+.021*sin(step*TAU)*active
	rig.position.y=data.shoulder.y+.011*sin(2.13*t)+active*(.024+.041*run)*sin(TAU*(step*2.+.086))
	var down=1.58 if species=="stag" else .911 if kind=="cow" else .341 if kind=="boar" else .508
	neck.rotation.x=-graze*(down+.038*sin(5.1*t))+.041*sin(t*1.7)+motion*.121+.033*sin(step*TAU)*active
	neck.rotation.y=sin(t*.78)*(.124+.14*graze)*(1.-motion)
	head.rotation.x=graze*(.726 if species=="stag" else .133)-.154*motion+.051*sin(t*1.8)
	head.rotation.y=.182*sin(t*.96)*(1.-motion)
	ears[0].rotation.z=.23*maxf(.0,sin(t*6.64))*maxf(.0,sin(t*.99))
	ears[1].rotation.z=-.26*maxf(.0,sin(t*5.19))*maxf(.0,cos(t*1.63))
	tail.rotation.z=sin(t*4.29)*(.133+.575*maxf(0.,cos(t*.97)))
	tail.rotation.x=-.14-.54*run
	for i in 4:
		var fore=i<2
		var cycle=fposmod(step+[.0,.5,.749,.249][i]+run*[0.,-.389,-.251,.338][i],1.)
		var lift=sin(maxf(.0,cycle-.574)*PI/.426)
		var a=(lerpf(-.97,1.,smoothstep(.574,1.,cycle)) if cycle>.574 else lerpf(1.,-.97,cycle/.574))*swing
		var bend=lift*swing*(-1.38 if fore else 1.127)
		if fore and kind=="bear":
			a+=raise*.707
			bend-=raise*.67
			if mode=="maul" and ((i==0)==(flank>0.)):a+=sin(PI*smoothstep(.218,.714,spent))*1.033
		var bones=limbs[i]
		var swing_angle=a-bend*.485-rig.rotation.x
		bones[0].rotation.x=swing_angle
		bones[1].rotation.x=bend
		bones[2].rotation.x=-(swing_angle+bend)*.803
		var depth=data.shoulder.y if fore else data.hip.y
		var extension=(cos(swing_angle)*.52+cos(swing_angle+bend)*.48)*depth
		var ground=rig.position.y-data.shoulder.y+depth-extension
		bones[0].position.y=data.shoulder.y*(-1.)+depth-clampf(ground,-.064,.105)*(1.-lift*active)
