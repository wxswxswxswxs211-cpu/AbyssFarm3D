extends RefCounted
# Stable addresses, unaffected by visit order or number of loaded rigs.
const W=preload("res://west_layout.gd")
const PREFIX="west_"
const CIVIL=[0,3,0,1,4,0,2,0,3,5,1,0,3,0,4,1]
const STOCK={
	"pet_registry":["pet",W.A+Vector3(66.77,2.151,-76.03)],
	"kit_registry":["kit",W.A+Vector3(69.72,2.151,-76.15)],
	"meds_records":["pills",W.A+Vector3(64.19,2.151,-76.24)],
	"can_c_foyer":["can_c",W.A+Vector3(63.49,2.009,-66.13)],
	"folding_foyer":["folding",W.A+Vector3(77.53,2.009,-66.13)]
}
static var posts={}

static func at(p,y):
	return W.A+Vector3(p.x,(W.elevation(p) if is_inf(y) else y)+.026,p.y)

static func line(key,kind,a,b,y=INF):
	posts[PREFIX+key]=[kind,at(a,y),at(b,y)]

static func build():
	if posts:return posts
	# Stay outside parked cars, sight lines across junctions and the
	# isolated line of shops. Use staggered short walks, not a parade.
	for j in W.Z.size():
		var z=W.Z[j]
		for i in 12:
			var n=(j*11+i*7)%31
			var x=-308.+55.3*i+sin(32.*i+j)*9.74
			var side=1. if (j+i)%2 else -1.
			var curb=4.21+fposmod(n*.42,.88)
			if not z and (absf(x-198.)<43. or absf(x+164.)<45.):side=-1. if x<0. else 1.
			if not z and i in [3,9]:curb=1.93
			var a=Vector2(x,z+curb*side)
			var b=a+Vector2(7.6+fmod(n,10.),-.49*side)
			line("avenue_%d_%d"%[j,i],CIVIL[n%16],a,b)
	for i in W.X.size():
		var x=W.X[i]
		for j in 8:
			var n=(i*7+13*j)%31
			var z=-248.+53.*j+8.*sin(1.174*n)
			if absf(z)<18.:z=-25.
			var side=-1. if n%2 else 1.
			var a=Vector2(x+side*(3.2+fposmod(n*.843,1.46)),z)
			line("lane_%d_%d"%[i,j],CIVIL[(n+5)%16],a,a+Vector2(side*.55,7.2+fposmod(n,8.)))
	for i in 8:
		var z=-236.+49.*i
		if absf(z)<19.:continue
		var a=Vector2(z*(.2 if z<0. else .3125),z)
		line("slope_%d"%i,CIVIL[(i*5+7)%16],a,a+Vector2(2.5,11.75))
	line("anvil_bend",2,Vector2(-155.,-88.44),Vector2(-166.,-88.44))
	line("anvil_yard",2,Vector2(253.,-173.4),Vector2(266.,-173.4))
	line("anvil_ward",2,Vector2(291.,-182.3),Vector2(284.,-182.3))
	line("bridge_tunnel",5,Vector2(-193.,-182.72),Vector2(-205.,-182.72))
	line("bridge_music",5,Vector2(173.,84.58),Vector2(186.,84.58))
	line("bridge_hill",5,Vector2(73.,180.16),Vector2(62.,180.16))
	line("mirth_lobby",1,Vector2(-89.,-88.63),Vector2(-77.,-88.63))
	line("mirth_matinee",0,Vector2(70.,-97.63),Vector2(82.,-97.63))
	line("mirth_outlet",0,Vector2(201.,4.8),Vector2(188.,4.8))
	line("mirth_steps",1,Vector2(-151.,85.2),Vector2(-169.,85.2))
	line("registry",3,Vector2(73.33,-77.91),Vector2(73.33,-71.25),1.036)
	line("files",4,Vector2(63.99,-74.22),Vector2(67.04,-74.22),1.036)
	line("steps",0,Vector2(67.23,-56.72),Vector2(75.32,-56.72))
	line("notice",5,Vector2(48.99,-12.64),Vector2(33.61,-12.64))
	line("pond",4,Vector2(92.02,-37.61),Vector2(84.11,-37.61))
	line("bench",0,Vector2(76.41,-22.76),Vector2(76.41,-34.52))
	line("shade",1,Vector2(29.36,-45.71),Vector2(46.36,-45.71))
	line("gate",2,Vector2(70.98,-16.42),Vector2(68.72,-28.95))
	line("garden",3,Vector2(34.89,-32.23),Vector2(34.89,-18.42))
	line("column",0,Vector2(90.23,-51.53),Vector2(105.83,-51.53))
	line("street",1,Vector2(96.04,-13.89),Vector2(114.66,-13.89))
	return posts
