extends RefCounted
# Each role belongs to an address, not to the last building the victim
# entered. The two very different laughs also drive the jaw and shoulders.
const BANDLEADER=8
const SOLOIST=9
const COSTUMES={
	"mirth_bandstand":BANDLEADER,"mirth_balcony":SOLOIST,
	"mirth_transfer":SOLOIST,"mirth_assembly":BANDLEADER,
	"west_mirth_lobby":SOLOIST,"west_mirth_matinee":BANDLEADER,
	"west_mirth_outlet":BANDLEADER,"west_mirth_steps":SOLOIST
}
const CUE=["mirth_low","mirth_high"]
const DURATION=[2.69,2.81]
const PRELUDE=[.423,.475]
const RADIUS=[37.5,34.5]
const BURSTS=[
	[.119,.265,.518,.866,1.093,1.316,1.619],
	[.105,.338,.479,.697,.909,1.254,1.511,1.747]
]
const STYLE=["礼宾狂笑者","夜场狂笑者"]

static func beat(k:int,p:float):
	var time=p*DURATION[k]-PRELUDE[k]
	var pulse=.0
	for peak in BURSTS[k]:
		var delta=time-peak
		pulse=maxf(pulse,1.-smoothstep(.021,.167 if delta>.0 else .087,absf(delta)))
	return pulse*(1.-smoothstep(1.659,2.018,time))

static func breath(k:int,p:float):
	var t=p*DURATION[k]
	return smoothstep(.0,PRELUDE[k]*.67,t)*(1.-smoothstep(.87*PRELUDE[k],PRELUDE[k]+.17,t))

static func hold(k:int,p:float):
	var t=p*DURATION[k]-PRELUDE[k]
	return smoothstep(-.133,.094,t)*(1.-smoothstep(1.57,2.23,t))
