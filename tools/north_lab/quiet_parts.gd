extends "res://forge_form.gd"
# The same worn sleeve goes from bench and belt to the animated mount.
const BLUE="393e43"
const LIP="4d5459"
const DULL="24282b"
const GREY="515659"
const PACK="patch_case"
const PARTS={
	"quiet_e":["隼式降噪器",.174,12,.43,.31,"隼式"],
	"quiet_a":["松针降噪器",.216,20,.29,.45,"松针"],
	"quiet_b":["北塔降噪器",.27,8,.52,.87,"北塔"],
	"quiet_patrol":["警用降噪器",.139,18,.31,.17,"警用"],
	"quiet_armory":["军用降噪器",.183,36,.27,.25,"军用"],
	"quiet_field":["自制降噪器",.162,5,.58,.21,"自制"],
	PACK:["旧改装包",.105,0,1.,.21,"改装包"]
}

func build(zone,selected=[],shaded=true):
	treat(zone)
	var billet=preload("res://case_billet.gd").new()
	for id in (selected if selected else PARTS.keys()):
		if shaded and billet.fetch(id,self):
			save(zone,id)
			continue
		node=Node3D.new()
		begin()
		if id==PACK:case_form()
		else:sleeve(id)
		close_piece("PatchCase" if id==PACK else "Sleeve")
		if shaded:preload("res://case_horizon.gd").apply(id,node)
		save(zone,id)

func case_form():
	# An arched flap and rounded end gussets sit under looped web straps.
	casing([[1.,.0,117.,48.,15.],[4.,.0,135.,60.,15.21],[14.,1.,145.,64.21,13.31],
		[37.,.0,146.,67.,12.],[64.,.0,144.,66.,12.31],[82.,1.,139.,62.,15.],
		[94.,-2.,122.,51.,16.]],"66543c",WEB)
	casing([[52.,5.,147.,65.,13.71],[57.,3.,149.,69.,14.41],[77.,1.,148.,70.,14.],
		[89.,.0,143.,65.,15.],[97.,-1.,125.,56.,15.],[99.,-3.,108.,46.,17.]],"8b7051",HIDE)
	rail(55.,58.,37.,125.,3.06,1.31,"4b3e30",WEB)
	for side in [-1.,1.]:
		var x=side*45.
		loop_bar([[54.,42.],[75.,38.],[88.,35.],[96.,27.],[100.4,20.],[100.8,-19.],[96.,-30.],[82.,-35.],
			[15.,-35.],[6.,-30.],[1.,-21.],[1.,20.],[9.,30.],[39.,37.],[55.,39.]],
			16.9,4.71,"393e31",WEB,x)
		rail(39.,58.,40.37,24.21,4.82,2.1,DULL,METAL,x)
		for sign_ in [-1.,1.]:
			rail(40.,58.,43.41,3.71,5.61,1.1,GREY,METAL,x+sign_*10.07)
		rail(38.,41.,44.61,22.,3.72,1.11,GREY,METAL,x)
		rail(56.,60.,44.,23.,3.72,1.47,GREY,METAL,x)
		rail(41.,56.,44.,13.,5.,1.41,"79705e",HIDE,x)
		coin(Vector3(x,49.,46.),Z,3.46,LIP,BLUE)
		# Tightly sewn bellows and carry loops at both ends of the bag.
		for j in [-1.,1.]:
			loop_bar([[13.,j*12.],[22.,j*17.],[38.,j*19.],[69.,j*18.],[82.,j*14.]],
				5.42,3.61,"443b2b",HIDE,side*71.)
		loop_bar([[19.,-2.],[37.,1.8],[64.,2.1],[81.,-1.]],5.74,2.71,"ab8f6a",WEB,side*71.19)
		loop_bar([[60.,-3.],[67.,-9.],[74.,-7.],[77.,.0],[73.,6.],[68.,9.],[59.,6.]],
			4.8,2.41,OX,METAL,side*75.)
		coin(Vector3(side*74.,29.,.0),side*X,3.8,"a69070",OX)
		rail(20.,61.,-37.31,22.,3.71,1.44,"404335",WEB,x)
		for j in 3:rail(23.+j*14.,34.+j*14.,-39.9,17.,2.1,.8,"655f48",WEB,x)
		for y in [19.,42.,69.,80.]:
			rail(y,y+7.8,34.77 if y<50. else 37.,.96,1.43,.36,"a59072",WEB,x+5.81)
	rail(18.,48.,33.,61.,2.76,1.34,"4e463a",WEB)
	rail(21.,45.,34.8,54.,2.79,1.38,"b5a587",WEB)
	for i in 8:
		rail(27.,40.-i%3,36.4,1.+1.34*(i%2),.77,.29,"4b453d",WEB,-22.+5.14*i)
	loop_bar([[83.,-22.],[103.,-21.],[111.,-12.],[112.,9.],[108.,16.],[96.,18.]],
		26.,4.26,"9b6b35",HIDE)

func cuff(y,wide,h,ink):
	turned(O,Y,[[y,wide-.82],[y+.81,wide,LIP],[y+h-.71,wide,ink],[y+h,wide-.81,BLUE]],23)

func sleeve(id):
	var h=PARTS[id][1]*1000.
	var tint={"quiet_e":"726957","quiet_a":"686d58","quiet_b":"4b5256","quiet_patrol":"42494e",
		"quiet_armory":"545844","quiet_field":"4f5148"}[id]
	var r={"quiet_e":23.,"quiet_a":25.,"quiet_b":38.,"quiet_patrol":18.}.get(id,22.)
	var low=r*.79
	var big=id=="quiet_b"
	var wrapped=id in ["quiet_a","quiet_field"]
	turned(O,Y,[[.0,.0],[.0,low*.65,VOID],[.3,low,LIP],[1.21,low+1.,BLUE],[12.,low+1.,OX],
		[15.,r-.41,SLATE],[19.,r,tint],[h-26.,r,tint],[h-22.,r-.71,SLATE],[h-13.,r-.71,DULL],
		[h-7.,r-1.,BLUE]],26)
	crown(Y*h,r-1.27,r*.244,OX,LIP,13.)
	cuff(18.,r+1.61,6.,BLUE)
	cuff(h-27.,r+.41,4.17,tint)
	for j in 3:cuff(4.+3.*j,low+2.2,1.91,DULL)
	var flutes=14 if big else 9
	for j in flutes:
		var rot=Basis(Y,TAU*j/flutes)
		block(rot*Vector3(r-1.23,h-14.,.0),Vector3(1.41,9.72,r*.27),OX,METAL,rot)
	if wrapped:
		var camping=id=="quiet_field"
		var step=(h-58.)/6.
		for j in 6:
			var a=27.+step*j
			var colour=["9d825a","92744f","886a4c"][j%3] if camping else ["525943","5b624b"][j%2]
			shaft(Y*(a-.83),Y*(a+step+.72),r+1.42,colour,WEB,20,r+2.38)
			var rot=Basis(Y,.533+.29*j)
			block(rot*Vector3(r+2.04,a+step*.51,.0),Vector3(1.56,step-.36,15.41),colour,HIDE,rot*Basis(X,.23))
		if not camping:
			for at in [34.,h-48.]:cuff(at,r+3.,8.43,DULL)
			rail(53.,152.,.0,2.97,16.74,1.24,"414735",WEB,-r-1.8)
			for at in [58.,147.]:coin(Vector3(-r-3.61,at,0),-X,2.51,LIP,OX)
			mark(Vector3(-r-3.46,101.,.0),-1.,61.,6.41,23,"b7b399")
		else:
			rail(51.,86.,.0,2.11,12.,.82,"b5a383",WEB,r+2.)
			mark(Vector3(r+3.22,69.,.0),1.,28.,5.91,21,"55493b")
	else:
		var shade="474845" if not big else "393e43"
		for s in [-1.,1.]:
			rail(49.,h-46.,.0,3.27,14.7,1.32,shade,METAL,r*s)
			var y=(h+3.)*.5
			mark(Vector3(s*(r+1.77),y,.0),s,minf(h-99.,89.),7.21,19 if s<0. else 23,"aaa99b")
		for j in 4:cuff(26.+5.*j,r+1.,2.94,shade)
		if big:
			for j in 10:
				var rot=Basis(Y,TAU*(j+.5)/10.)
				block(rot*Vector3(r-.27,134.,.0),Vector3(2.55,156.,7.31),DULL,METAL,rot)
		elif id=="quiet_e":
			for j in 5:cuff(h-44.+3.*j,r+1.,1.94,shade)
		elif id=="quiet_armory":
			cuff(119.,r+1.,16.81,DULL)
			for j in 9:cuff(120.+1.7*j,r+1.31,1.61,tint)
