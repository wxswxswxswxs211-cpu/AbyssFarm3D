extends RefCounted
# Authored positions & liveries in road axes (forward = -Z), independent
# of a district streaming in or out. Indices match parked_cars.SITES.
const MODELS={
	"car":[0,4,Vector3(2.07,1.31,4.32)],
	"quay_renault":[0,4,Vector3(1.81,1.25,4.39)],
	"quay_bmw":[2,2,Vector3(1.8,1.17,4.42)],
	"quay_porsche":[1,2,Vector3(1.65,1.12,4.16)]
}
const START=[
	["car",1.43,Vector3(-6.3, 0.041, 9.5),-1.690796,Color("ffffff")], # 0
	["car",1.43,Vector3(12.88, 0.021, 56.21),-0.380796,Color("ffffff")], # 1
	["car",1.4,Vector3(-9.22, 0.02, 159.75),-2.060796,Color("ffffff")], # 2
	["car",1.405,Vector3(-1.0, 0.025, -53.0),-0.380796,Color("ffffff")], # 3
	["car",1.405,Vector3(12.9, 0.025, -106.7),-0.150796,Color("ffffff")], # 4
	["car",1.405,Vector3(-53.0, 0.025, -226.3),-1.380796,Color("ffffff")], # 5
	["car",1.405,Vector3(-138.0, 0.025, -214.94),-1.650796,Color("ffffff")], # 6
	["car",1.405,Vector3(-164.0, 0.025, -226.4),-1.880796,Color("ffffff")], # 7
	["car",1.405,Vector3(-188.0, 0.025, -220.89),-1.330796,Color("ffffff")], # 8
	["car",1.55,Vector3(4512.0, -15.785, 1510.0),-0.047124,Color("ffffff")], # 9
	["car",1.536,Vector3(4609.66, -15.784, 1511.32),-1.462796,Color("749098")], # 10
	["car",1.536,Vector3(4576.03, -15.784, 1511.63),3.047389,Color("a07055")], # 11
	["car",1.536,Vector3(4585.86, -15.784, 1529.45),1.367204,Color("b8b4a2")], # 12
	["car",1.56,Vector3(4694.0, -15.783, 1469.8),-2.708796,Color("ffffff")], # 13
	["car",1.56,Vector3(4745.0, -15.783, 1469.8),-2.555796,Color("ffffff")], # 14
	["car",1.56,Vector3(4794.0, -15.783, 1469.8),-2.408796,Color("ffffff")], # 15
	["quay_renault",1.49,Vector3(5059.0, -15.782, 1508.83),1.61,Color("b8b7a7")], # 16
	["car",1.53,Vector3(5096.0, -15.782, 1508.95),-1.54,Color("998e76")], # 17
	["quay_renault",1.49,Vector3(5120.0, -15.782, 1486.2),-1.52,Color("908780")], # 18
	["quay_bmw",1.31,Vector3(5134.0, -15.782, 1485.68),1.79,Color("b4aa99")], # 19
	["car",1.52,Vector3(5155.0, -15.782, 1509.11),1.65,Color("72817c")], # 20
	["quay_renault",1.49,Vector3(5191.4, -15.782, 1509.08),-1.64,Color("aba794")], # 21
	["car",1.51,Vector3(5199.0, -15.782, 1508.88),-1.53,Color("baa589")], # 22
	["quay_renault",1.49,Vector3(5218.2, -15.782, 1490.9),-1.48,Color("b6b7c1")], # 23
	["quay_renault",1.49,Vector3(5262.0, -15.782, 1509.12),1.54,Color("c8b5ae")], # 24
	["car",1.52,Vector3(5300.0, -15.782, 1509.08),-1.51,Color("77878b")], # 25
	["quay_renault",1.49,Vector3(5336.0, -15.782, 1509.1),1.53,Color("bfbbb5")], # 26
	["quay_porsche",1.28,Vector3(5063.0, -15.782, 1459.0),-0.31,Color("c0b5a7")], # 27
	["quay_renault",1.49,Vector3(5052.0, -15.782, 1451.4),0.46,Color("887a74")], # 28
	["car",1.53,Vector3(2760.8, 4.056, 763.0),3.12,Color("ffffff")], # 29
	["quay_renault",1.49,Vector3(2764.0, 4.056, 763.0),0.033,Color("ffffff")], # 30
	["quay_bmw",1.31,Vector3(2770.4, 4.056, 763.0),-3.117185,Color("ffffff")], # 31
	["quay_porsche",1.28,Vector3(2792.8, 4.056, 763.0),0.057,Color("ffffff")], # 32
	["quay_renault",1.49,Vector3(2799.2, 4.056, 763.0),3.127,Color("ffffff")], # 33
	["car",1.53,Vector3(2802.4, 4.056, 763.0),0.011,Color("ffffff")], # 34
	["quay_bmw",1.31,Vector3(2757.6, 4.056, 775.0),3.08,Color("ffffff")], # 35
	["car",1.53,Vector3(2760.8, 4.056, 775.0),-3.141186,Color("ffffff")], # 36
	["quay_renault",1.49,Vector3(2767.2, 4.056, 775.0),-0.084,Color("ffffff")], # 37
	["car",1.53,Vector3(2789.6, 4.056, 775.0),-3.123185,Color("ffffff")], # 38
	["quay_bmw",1.31,Vector3(2796.0, 4.056, 775.0),0.012,Color("ffffff")], # 39
	["quay_renault",1.49,Vector3(2799.2, 4.056, 775.0),-3.134185,Color("ffffff")], # 40
	["quay_porsche",1.28,Vector3(4385.0, -15.775, 1690.0),-0.041106,Color("ffffff")], # 41
	["quay_bmw",1.31,Vector3(4391.0, -15.775, 1690.0),3.126365,Color("ffffff")], # 42
	["car",1.53,Vector3(4397.0, -15.775, 1690.0),0.011863,Color("ffffff")], # 43
	["quay_renault",1.49,Vector3(4385.0, -15.775, 1638.0),0.041106,Color("ffffff")], # 44
	["quay_porsche",1.28,Vector3(4391.0, -15.775, 1638.0),-3.126365,Color("ffffff")], # 45
	["quay_bmw",1.31,Vector3(4397.0, -15.775, 1638.0),-0.011863,Color("ffffff")], # 46
]

const Extra=preload("res://convoy_catalog.gd")
static func known(slot):
	return (slot>=0 and slot<START.size()) or Extra.STOPS.has(slot)

static func capacity():return START.size()+Extra.STOPS.size()

static func spawn(slot):
	return Extra.STOPS[slot][1] if Extra.STOPS.has(slot) else START[slot][2]

static func tuning(slot):
	if Extra.STOPS.has(slot):return Extra.SERIES[Extra.model(slot)][1]
	return MODELS[START[slot][0]][0]

static func seats(slot):
	if Extra.STOPS.has(slot):return maxi(1,Extra.layout(slot).doors.size())
	return MODELS[START[slot][0]][1]

static func fresh(slot):
	var p=spawn(slot)
	if Extra.STOPS.has(slot):
		var tilt=Vector2.ZERO
		var defect=1 if slot in [101,108] else (2 if slot in [105,109] else 0)
		if Extra.curb(slot):
			tilt=Extra.STOPS[slot][3]
			defect=[0,1,2,0,0,1,0,2,1,0,0][slot%11] if Extra.layout(slot).category!="bike" else 0
		return {"n":slot,"xyz":[p.x,p.y,p.z],"slope":[tilt.x,tilt.y],"yaw":Extra.STOPS[slot][2],
			"fault":defect,
			"fuel":2.6+float(slot%9)*.4,"metres":0.,"driven":false,"lights":false,
			"water":{"exposure":0.,"wreck":false}}
	# A few cars are dry, some have a loose ignition lead or a
	# leaking hose. No spare-part or loot timer on a sound vehicle.
	var issue=[0,1,2,0,0,1,0,2,1,0,0][slot%11]
	if slot in [0,16,19,27]:issue=0
	return {"n":slot,"xyz":[p.x,p.y,p.z],"slope":[0.,0.],"yaw":START[slot][3],
		"fault":issue,"fuel":0. if slot%9==4 else (7+((slot*23+9)%44))*.1,
		"metres":0.,"driven":false,"lights":false,"water":{"exposure":0.,"wreck":false}}

static func origin(row):
	return Vector3(row.xyz[0],row.xyz[1],row.xyz[2])

static func at(row):
	return Transform3D(Basis.from_euler(Vector3(row.slope[0],row.yaw,row.slope[1])),origin(row))
