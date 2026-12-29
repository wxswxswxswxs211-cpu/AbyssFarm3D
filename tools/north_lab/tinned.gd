extends "res://larder_mesh.gd"
# Separate stock, skirt, recessed seal and food. Keep the original pivot
# so the opener and both wrists trace precisely the same rim.
const FILL=82.61
const RECIPES=["tin0","tin3","tin6"]
const OIL_RING="c89551"
func prepare_batch(z,base,bake=true):
	dress(z,base)
	for k in RECIPES.size():
		start(129.,Y*45.)
		tin(k)
		keep(z,RECIPES[k],bake)

func tin(k):
	var tone=["9f4533","738244","395868"][k]
	# Rolled seam, side band, neck, upper seam and the inner lip.
	spin_wall([[3.7,.0],[3.7,33.,ALU],[3.01,35.,WELD],[3.01,37.,ROLLED],
		[3.7,39.,ALU],[3.5,49.,ALU],[2.51,51.,WELD],[2.07,55.43,"979681"],
		[.72,56.38,WELD],[.4,58.23,ALU],[.98,59.82,ROLLED],[2.53,60.,"c3c1a7"],
		[3.94,59.42,ALU],[4.24,57.31,WELD],[6.32,57.94,ALU],[7.42,58.41,tone,PAINT],
		[78.31,58.41,WHITE,20+k],[79.,57.82,tone,PAINT],[79.53,57.77,ALU],
		[80.7,58.67,ROLLED],[82.1,58.67,ALU],[83.,57.64,WELD],
		[84.1,57.7,ALU],[85.1,59.83,ROLLED],[87.3,60.,ALU],
		[89.03,59.21,ROLLED],[89.36,56.92,ROLLED],[88.72,56.15,WELD],
		[83.,55.92,ALU],[79.1,55.92,"786955"],[79.1,.0,"6b5737"]],32)
	close_piece("Body")
	begin()
	# An articulated disk, embossed rings and a dark score line.
	centre=Z*58.
	stamp=Transform3D(Basis.IDENTITY,centre)
	spin_wall([[-.41,.0],[-.41,36.73,"afa68d"],[.32,37.88,"928972"],
		[.33,38.6,"b0a78e"],[-.43,39.61,ROLLED],[-.43,44.5,"a6a088"],
		[.41,45.71,"958b74"],[.38,46.5,"ada484"],[-.41,47.86,ROLLED],[-.41,51.18,"a6a691"],[-.94,53.,WELD],[-.92,55.31,ALU],
		[-.49,56.72,ALU],[.12,57.31,ROLLED],[.66,56.81,"b6ad8c"],
		[.72,55.46,ALU],[.31,54.53,WELD],[.89,53.46,ALU],
		[.84,48.1,"b8b293"],[1.61,46.8,ROLLED],[1.58,45.7,ALU],
		[.62,44.55,WELD],[.62,39.74,ALU],[1.46,38.55,ROLLED],[1.37,37.71,ALU],
		[.51,36.78,WELD],[.49,.0,"b3af98",19]],32)
	# The uncut strip spans the last millimetre to the pivot.
	round_box(-Z*56.82-Y*.093,Vector3(10.82,.86,3.43),.29,"aeaa90",METAL,.092,2)
	close_piece("Seal")
	node.get_node("Seal").position=Vector3(.0,.09,-.058)
	begin()
	centre=Y*45.
	var fill=["9e5726","928242","97341a"][k]
	oval_disc(Y*FILL,56.09,56.09,fill,LIQUID,32)
	if k==0:stew()
	if k==1:peas()
	if k==2:sprats()
	close_piece("Contents")
	node.get_node("Contents").hide()

# Ingredients reach below the liquid level. Organic facets, a rounded
# shoulder and a raised ridge replace a flat printed disk.
func mound(p,rx,rz,rise,angle,ink,die,n,twist):
	var rows=[]
	for y in [-.61,.64,.92]:
		var row=[]
		var s=1. if y<0 else .77 if y<.8 else .51
		for j in n:
			var a=TAU*j/n
			var rad=(1.+twist*sin(3.*a+angle))*s
			var q=Vector3(rx*cos(a)*rad,rise*y,rz*sin(a)*rad)
			q.y+=twist*.71*rise*sin(2.*a+.071*p.z)
			var norm=Vector3(cos(a)/rx,.008 if y<0. else .096 if y<.8 else .323,sin(a)/rz).normalized()
			row.append([p+q.rotated(Y,angle),norm.rotated(Y,angle)])
		rows.append(row)
	for j in n:
		for i in 2:
			var a=rows[i][j-1]
			var b=rows[i][j]
			var c=rows[i+1][j]
			var d=rows[i+1][j-1]
			smooth_panel(a[0],b[0],c[0],d[0],a[1],b[1],c[1],d[1],ink,die)
		var last=rows[2]
		facet(last[j-1][0],last[j][0],p+Y*rise,V3,U3,O3,Y,Color(ink),die)

func stew():
	var rng=RandomNumberGenerator.new()
	rng.seed=891
	for k in 18:
		var a=2.407*k+.65
		var r=42.1*sqrt((k+.17)/18.)
		var p=Vector3(sin(a)*r,FILL,cos(a)*r)
		var high=3.16+rng.randf()*1.23
		var turn=a*1.25
		var hue=["ad6141","ab4323","dca15f","ce7649","b6663c"][k%5]
		mound(p,9.+rng.randf()*3.81,7.11+sin(a),high,turn,hue,MEAL,7,.136)
		if k%3==1:
			mound(p+Y*(high*.937),4.6,2.,.77,turn+.3,"ebc080",SEED,5,.09)
	for k in 11:
		var d=47.*sqrt((k+.4)/11.)
		var p=Y*FILL+Z.rotated(Y,k*2.31)*d
		mound(p,3.86,3.51,1.91,0.,"e4bd72" if k%2 else "da6d29",SEED,5,.1)

func peas():
	for i in 49:
		var a=2.39996*i
		var r=48.*sqrt((i+.23)/49.)+1.58*cos(i*34.11)
		a+=.047*sin(i*26.75)
		var p=Vector3(r*sin(a),FILL,r*cos(a))
		var hue=["818d34","a29239","97a044","8c953e","697226"][i%5]
		var w=5.24+sin(a)*.68
		mound(p,w,w+.35,2.57+sin(a*3.)*1.44,a,hue,SEED,6,.12)

func sprats():
	const HUES=["936451","ba7456","907968","bb8f73","bb673e"]
	for i in 5:
		var p=Vector3((i-2)*16.74,FILL,2.32*cos(i*2.))
		var size=36.-(i-2)*(i-2)*3.5
		var turn=.162*sin(i*2.1)+PI*float(i%2)
		# A short cut at the shoulder, a curved back, and a tapered tail.
		var last=[]
		for j in 8:
			var factor=[.68,.84,.99,.94,.762,.51,.24,.18][j]
			var u=[-.93,-.87,-.49,-.13,.35,.71,.89,.99][j]
			var now=[]
			for q in 7:
				var a=PI*q/6.
				var x=cos(a)*factor*7.45+sin(3.*u)*1.96
				var h=sin(a)*(3.26+1.47*factor)-.76-.51*u
				var at=p+Vector3(x,h,u*size).rotated(Y,turn)
				var axis=Vector3(cos(a),sin(a)*1.19,(.26 if j>=5 else -.3 if j==0 else -.04)).rotated(Y,turn).normalized()
				now.append([at,axis])
				if j==0 or q==0:continue
				var band=HUES[i]
				if q==3:band=["baa073","e5bf89","a4a292","dcc69d","b4a080"][i]
				elif q==4:band=["82705a","8c7f73","68716c","997854","86715c"][i]
				var b=last[q-1]
				var c=last[q]
				var d=now[q-1]
				smooth_panel(b[0],c[0],at,d[0],b[1],c[1],axis,d[1],band,16 if q in [3,4] else MEAL)
			if j==0 or j==7:
				var end=p+Vector3(sin(3.*u)*1.96,-1.44,u*size).rotated(Y,turn)
				for q in 6:facet(end,now[q][0],now[q+1][0],O3,U3,V3,(Z if j>0 else -Z).rotated(Y,turn),Color("c88156"),MEAL)
			last=now
		var fan=p+Vector3(.0,.51,size*.94).rotated(Y,turn)
		for side in [-1.,1.]:
			var heel=fan+Vector3(side*5.4,.29,5.45).rotated(Y,turn)
			var fore=fan+Vector3(.0,1.8,-3.).rotated(Y,turn)
			facet(fore,heel,fan+Z.rotated(Y,turn)*2.,O3,U3,V3,Y,Color("965e3a"),MEAL)
	for j in 12:
		var a=j*2.399
		mound(Y*FILL+Z.rotated(Y,a)*(44.2+4.*sin(a*3.)),4.,3.12,1.66,a,"db633b",SEED,6,.122)
