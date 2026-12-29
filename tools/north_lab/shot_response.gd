extends RefCounted
# North Shore's virtual damage points, response curves and FX units.
# No weapon definitions or assets are loaded from a game installation.
const Book=preload("res://arsenal_book.gd")
const Line=preload("res://fireline.gd")
# mark width, length of light plume, spread of plume, exposure, decay,
# number of additional infected, energy after a body, cover budget
const FORMS={
	"arrow":[.079,0.,0.,0.,.0,0,0.,0.],
	"signal":[.080,.185,.079,1.8,.094,0,0.,0.],
	"rim":[.064,.031,.018,.47,.028,0,0.,0.],
	"side":[.093,.079,.040,1.2,.037,0,0.,0.],
	"heavy":[.183,.229,.099,3.95,.067,1,.49,0.],
	"wheel":[.118,.132,.063,2.45,.045,0,0.,0.],
	"short":[.101,.086,.034,1.67,.033,0,0.,0.],
	"rifle":[.138,.162,.060,2.6,.048,1,.6,0.],
	"long":[.159,.210,.071,3.35,.057,1,.7,0.],
	"scope":[.204,.271,.087,4.21,.061,2,.74,0.],
	"heavy_scope":[.257,.314,.142,5.51,.072,3,.78,1.],
	"slug":[.197,.177,.081,3.2,.052,1,.41,0.],
	"buck":[.075,.211,.078,3.62,.058,0,0.,0.],
	"bird":[.047,.137,.062,2.15,.042,0,0.,0.]
}
# cycle response by action. Signed sideways impulse is mirrored when switching hands.
# Time to settle, lateral fraction, recovery, damage multiplier, flash variation
const FEEL={
	"eagle":[.277,.16,.51,1.,1.14],"wheel":[.202,.21,.55,1.03,1.12],
	"auto":[.138,.092,.62,1.,.96],"pocket":[.179,.17,.53,.9,1.07],
	"smg":[.096,.125,.52,.98,.78],"ar":[.129,.091,.54,1.,.91],
	"ak":[.161,.18,.49,1.04,.98],"battle":[.182,.144,.51,1.06,1.06],
	"bull":[.136,.094,.58,.99,.86],"marks":[.203,.078,.57,1.03,1.02],
	"bolt":[.264,.077,.62,1.06,1.11],"field":[.203,.092,.56,1.,.97],
	"single":[.266,.12,.55,1.03,1.08],"lever":[.195,.13,.52,1.,.87],
	"pump":[.247,.127,.59,1.,.98],"twin":[.227,.164,.51,1.,1.06],
	"gas":[.205,.132,.55,.99,.95],"bow":[.254,.061,.77,1.,0.],
	"brake":[.384,.13,.44,1.,1.22]
}

static func category(id,kind):
	match kind:
		"buck12":return "buck"
		"bird12":return "bird"
		"slug12":return "slug"
	if id=="barrett":return "heavy_scope"
	if id=="eagle":return "heavy"
	if id=="awm":return "scope"
	if id not in Book.GUNS:return "side" if kind=="pistol" else "rifle"
	var mech=Book.action(id)
	var feed=Book.caliber(id)
	if mech=="bow":return "arrow"
	if mech=="eagle":return "heavy"
	if feed=="star":return "signal"
	if feed=="rim":return "rim"
	if mech=="wheel" or feed=="wheel":return "wheel"
	if Book.hand(id):return "side"
	if mech=="smg":return "rifle" if feed=="sub" else "short"
	if feed in ["long","hunt"]:return "scope" if mech in ["bolt","marks"] else "long"
	return "rifle"

static func make(id,kind,loadout,quiet=false):
	var tag=category(id,kind)
	var form=FORMS[tag]
	var legacy=id not in Book.GUNS
	var action="auto" if kind=="pistol" else "ar"
	var mass=1.
	var length=.0
	var cycle=0.
	if not legacy:
		var gun=Book.GUNS[id]
		action=Book.action(id)
		mass=gun[Book.KG]
		length=Book.span(id)
		cycle=Book.fire_rate(id)
	else:
		match id:
			"barrett":action="brake"
			"awm":action="bolt"
			"eagle":action="eagle"
			"sling2","sling2_hut":action="single"
			"double12","double12_angling":action="twin"
		if id in Line.RIG:
			mass=Line.WEIGHT[id]
			length=Line.SOCKET[id].y+.005
			cycle=Line.RATE[id]
		elif action=="ar":length=.82;mass=3.4;cycle=.102
		elif action=="auto":length=.205;mass=.87;cycle=.215
		else:length=1.09;mass=3.23;cycle=.37
	var curve=FEEL[action]
	var hand=action in Book.HAND
	var reach=clampf((length-(.194 if hand else .84))*(1.95 if hand else .52),-.21,.23)
	var balance=clampf((mass-(1. if hand else 3.5))*(.107 if hand else .052),-.17,.18)
	var burn=curve[4]*(1.-reach*.53)*(1.-balance*.07)
	var wave=clampf(cycle,.055,.77)
	var power=loadout.damage
	# Finishes with identical mechanism and ammunition share physical behaviour.
	if not legacy and action not in ["bow","eagle"]:
		power=maxi(1,roundi(power*curve[3]*(1.+reach*.48)))
	var flash=.13 if quiet else 1.
	return {
		"family":tag,"action":action,"damage":power,"width":form[0],
		"depth":form[1]*burn*flash,"radius":form[2]*burn*flash,
		"glow":form[3]*burn*(.037 if quiet else 1.),"duration":form[4]*(.69 if quiet else 1.),
		"bodies":form[5],"residual":form[6],"barrier":form[7],
		"settle":curve[0]*(1.+balance*.51+wave*.15),
		"skew":curve[1]*(1.-balance*.99-reach*.54+wave*.35),
		"recover":curve[2],"kick":clampf(1.-balance*.86-reach*.41,.81,1.26),
		"scatter":clampf(1.-reach*.54-balance*.23+wave*.023,.75,1.33),
		"quiet":quiet,"gun":id
	}

static func packet(profile,from,v,units):
	return {"p":from,"v":v,"life":1.42,"power":units,"damage":profile.damage,
		"family":profile.family,"bodies":profile.bodies,"residual":profile.residual,
		"barrier":profile.barrier,"seen":{}}

var profile={}
var elapsed=0.
var peak=0.
var pitch_delta=0.
var side_delta=0.
var chain=0
var pause_time=1.

func clear():
	profile={}
	elapsed=0.;peak=0.;pitch_delta=0.;side_delta=0.
	chain=0;pause_time=1.

func impulse(f,answer,kick,step):
	var g=f.g
	if pause_time>.33 or profile.get("gun")!=answer.gun:chain=0
	profile=answer
	var progress=clampf(chain*.105,0.,.62)
	# Predictable rise with a small oscillating lateral pulse during a burst.
	var handed=-1. if g.left_hand else 1.
	var drift=handed*step*answer.skew*(.58+sin(chain*1.85+.3)*.76+progress)
	var actual=clampf(step*(1.+progress),0.,maxf(0.,1.025-g.pitch))
	g.pitch+=actual
	g.yaw+=drift
	var outstanding=exp(-5.6*elapsed/answer.settle)
	pitch_delta=actual*answer.recover+pitch_delta*outstanding
	side_delta=drift*.74+side_delta*outstanding
	peak=kick+(minf(kick*.18,f.kick*.26) if chain else 0.)
	f.kick=peak
	elapsed=0.
	pause_time=0.
	chain+=1

func advance(f,dt):
	pause_time+=dt
	if profile.is_empty():
		f.kick=move_toward(f.kick,0.,dt*.35)
		return
	var before=elapsed/profile.settle
	elapsed+=dt
	var now=elapsed/profile.settle
	var delta=exp(-5.6*before)-exp(-5.6*now)
	f.g.pitch=clampf(f.g.pitch-pitch_delta*delta,-1.32,1.025)
	f.g.yaw-=side_delta*delta
	# Critically damped hand movement independent of simulation frequency.
	f.kick=peak*(1.+now*6.2)*exp(-now*6.2)
	if now>1.7:
		f.kick=0.;pitch_delta=0.;side_delta=0.;profile={}
