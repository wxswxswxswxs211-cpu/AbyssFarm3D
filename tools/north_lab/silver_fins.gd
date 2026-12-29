extends "res://field_guide.gd"
# The flank flashes above the surface. Below it the water material takes
# over, retaining the same outline and tail phase through each turn.
func _init():
	super()
	coat.roughness=.32
	coat.metallic_specular=.57
	coat.resource_name="WetScales"

func pt(x,y,z):
	return Vector3(x,y,z)

func build(kind):
	var trout=kind=="trout"
	var back="637257" if trout else "375665"
	var head="8c8256" if trout else "75878d"
	var silver="dfd8b5" if trout else "d6e2dc"
	var fin="9f6440" if trout else "626e76"
	var trim="bfa56c" if trout else "b8cbc8"
	var flank="c38b68" if trout else "b1c6c5"
	var body=joint("Body")
	loft([
		[-.311,-.009,.0,.0,head,silver],
		[-.286,-.003,.027,.021,head,silver],
		[-.229,.003,.041,.046,head,silver],
		[-.176,.005,.054,.062,back,silver],
		[-.093,.004,.061,.077,back,silver],
		[.0,.003,.058,.072,back,silver],
		[.086,.004,.044,.052,back,silver],
		[.104,.006,.028,.041,back,silver]],10)
	var points=[[-.18,.053],[-.091,.062],[0.,.059],[.09,.045]]
	for sign_ in [-1.,1.]:
		var side=X*sign_
		# Deliberate lateral line, cheek plate and narrow gill opening.
		for i in 3:
			var a=points[i]
			var b=points[i+1]
			var p=pt(a[1]*sign_,.001,a[0])
			var q=pt(b[1]*sign_,.001,b[0])
			panel(p+Y*.014,q+Y*.012,q-Y*.006,p-Y*.01,side,flank)
			panel(p-Y*.011,q-Y*.008,q-Y*.013,p-Y*.016,side,trim)
		var oper=side*.054+pt(0.,.003,-.179)
		tri(oper+Y*.029-side*.006,oper-Z*.062-side*.012,oper-Y*.043-side*.012,side,Color(trim))
		feather(oper+Y*.031-side*.005,oper-Y*.043-side*.009,Z*.006,side,"545041",back)
		eye(pt(.038*sign_,.012,-.248),.009)
		stem(pt(.016*sign_,-.012,-.301),pt(.039*sign_,-.014,-.239),.0018,.002,INK,4)
		feather(pt(.047*sign_,-.018,-.178),pt(.117*sign_,-.06,-.059),pt(.023*sign_,.0,-.007),Y,trim,fin)
		feather(pt(.028*sign_,-.05,-.004),pt(.044*sign_,-.087,.068),pt(.013*sign_,0.,-.015),Y,trim,fin)
		if trout:
			for i in 15:
				var z=-.168+i*.017+.007*cos(3.18*i+sign_)
				var y=.013*sin(i*5.37) if i%3==0 else (.024 if i%2==1 else .036)+.004*sin(i*2.12)
				var x=.061-.013*pow(absf(z+.05)*7.,1.9)-y*.31
				var dot=pt((x+.003)*sign_,y,z)
				var shade="963e33" if i%3==0 else "394332"
				var r=.004+.001*cos(1.45*i)
				panel(dot+Z*r,dot+Y*r,dot-Z*r,dot-Y*r,side,shade)
	feather(pt(0.,.075,-.073),pt(0.,.113,.044),Z*.033+Y*.004,X,back,fin)
	tri(pt(.0,.057,-.077),pt(.0,.109,-.01),pt(.0,.056,.049),X,Color(back))
	var tail=joint("Wrist",Z*.078,body)
	loft([[.068,.004,.043,.053,back,silver],[.107,.004,.041,.048,back,silver],
		[.167,.008,.026,.03,back,trim],[.218,.007,.016,.022,back,trim]],8)
	if trout:feather(pt(.0,.036,.141),pt(.0,.056,.182),Z*.019,X,back,fin)
	feather(pt(.0,-.029,.115),pt(.0,-.058,.187),Z*.019,X,trim,fin)
	joint("Fork",pt(0.,.007,.203),tail)
	var fork=.289 if trout else .249
	for sign_ in [-1.,1.]:
		var a=pt(.0,.007+.021*sign_,.198)
		var b=pt(.0,.007+.093*sign_,.319)
		var c=pt(.0,.007+.046*sign_,.301)
		var d=pt(.0,.007,fork)
		panel(a,b,c,d,X*sign_,fin)
		tri(a,d,pt(0.,.007,.182),X,Color(trim))
		tri(a,b,b-Z*.013-Y*sign_*.019,X,Color(back))
	if not trout:animal.scale=Vector3(.74,.86,.785)
