extends "res://tool_surface.gd"
# Every blade has two faces, a spine, a secondary grind and a fine edge.
# Sections are measured in mm from the pommel, towards positive Y.
const SIZES={"paring":189.,"cleaver":297.,"hunter":276.,"folding":204.,"utility":233.}
func prepare_batch(z,fallback,bake=true):
	mount(z,fallback)
	for key in SIZES:
		start(SIZES[key])
		match key:
			"paring":fruit_knife()
			"cleaver":butcher()
			"hunter":sheath_knife()
			"folding":jackknife()
			"utility":trail_knife()
		finish(z,key,bake)

func bevel(rows,tone,ground,land=.58,port=false,fuller=false):
	var prev=[]
	var last
	var flat=1 if not fuller else 3
	for k in rows.size():
		var row=rows[k]
		var line=[]
		var y=row[0]
		var t=row[3]
		var width=row[2]-row[1]
		var grind=row[4] if row.size()>4 else land
		var section=[[.0,.707],[.045,1.]]
		if fuller:section.append_array([[.18,.677],[.296,1.]])
		section.append_array([[grind,1.],[.954,.193],[1.,.0]])
		for sample in section:
			line.append(Vector3(row[1]+width*sample[0],y,t*sample[1]))
		if k>0:
			for s in [-1.,1.]:
				var z=Vector3(1.,1.,s)
				for j in line.size()-1:
					var tile=HONE if j==flat+1 else EDGE if j==flat+2 else PLATE if j==flat else METAL
					var hue=ground if j==flat+1 else BRIGHT if j==flat+2 else tone
					if j==0:hue=POLISH
					if fuller and j in [1,2]:hue="546063" if j==1 else "959b98"
					if tile==EDGE:edge_value=.33
					if port and j==flat and is_equal_approx(y,289.):
						hanging_eye(prev[j]*z,prev[j+1]*z,line[j+1]*z,line[j]*z,s,hue)
					else:quad(prev[j]*z,prev[j+1]*z,line[j+1]*z,line[j]*z,Z*s,hue,tile)
					edge_value=.0
			quad(prev[0],line[0],line[0]*Vector3(1.,1.,-1.),prev[0]*Vector3(1.,1.,-1.),-X+Y*signf(row[1]-last[1])*.023,POLISH,HONE)
		if (k==0 or k==rows.size()-1) and row[3]>.0:
			var norm=-Y if k==0 else Y
			var opposite=Vector3(1.,1.,-1.)
			for j in line.size()-1:
				quad(line[j],line[j+1],line[j+1]*opposite,line[j]*opposite,norm,BLADE,HONE)
		last=row;prev=line

# A through-bore, including the narrow polished radius on both exits.
func hanging_eye(a,b,c,d,s,hue):
	var center=Vector3(-1.2,277.,a.z)
	var outer=[]
	var corners=[a,b,c,d]
	for i in 4:
		for j in 5:
			outer.append(corners[i].lerp(corners[(i+1)%4],j*.2))
	for i in 20:
		var n=X.rotated(Z,TAU*(i-1)/20.-PI*.75)
		var m=X.rotated(Z,TAU*i/20.-PI*.75)
		var p=center+n*5.58
		var q=center+m*5.58
		quad(outer[i-1],outer[i],q,p,Z*s,hue,PLATE)
		var h=center+n*5.16-Z*(.33*s)
		var k=center+m*5.16-Z*(.33*s)
		quad(p,q,k,h,Z*s-n-m,SILVER,HONE)
		if s>0:
			var z=Vector3(1.,1.,-1.)
			quad(h,k,k*z,h*z,-n-m,STEEL,METAL)

# Full-tang construction with two independent scales. Heights of the
# rivets follow the scales rather than a constant handle thickness.
func cheeks(outline,thickness,lining,col,material,fasteners,radius,relief=.0):
	sheet(outline,-lining,lining,POLISH,METAL,.179)
	for s in [-1.,1.]:
		var z=Z*s
		var lo=lining-.089 if s>0 else -thickness
		var hi=thickness if s>0 else -lining+.089
		sheet(outline,lo,hi,col,material,minf(3.2,thickness*.27))
		for rivet in fasteners:
			var p=Vector3(rivet[0],rivet[1],s*thickness)
			var r=rivet[2] if rivet.size()>2 else radius
			roll(p,z,[[-.24,r],[.02,r,"412e20",OXIDE],[.071,r*.77,"c7a367",GOLD],[.15,r*.59,SILVER],[.16,.0,POLISH]],10)
			if relief>.0:
				shaft(p+z*.146,p+z*.206,r*.244,"583d23",GOLD,7)

func fruit_knife():
	# Drop point and a short satin bolster, waxed red-pear scales.
	var outline=[[-9.2,.0],[4.2,.0],[9.91,1.5],[12.09,4.4],[11.1,8.51],[8.42,16.],
		[7.45,28.],[8.7,45.4],[9.94,61.],[9.31,72.1],[7.7,81.7],[8.95,88.26],[12.4,93.7],
		[11.82,99.],[-10.77,99.],[-12.14,82.4],[-12.3,57.],[-13.58,26.4],[-14.,11.],[-13.8,5.12]]
	cheeks(outline,10.38,1.14,"85432f",GRAIN,[[-2.5,14.6],[-1.52,48.32],[-1.06,78.23]],2.44)
	grip([[93.54,-10.68,12.94,-9.68,9.68],[94.9,-11.51,14.,-10.44,10.44],
		[95.93,-11.51,14.,-10.46,10.46,NAVY],[96.84,-11.5,14.,-10.5,10.5],
		[100.36,-11.26,13.51,-9.82,9.82],[103.,-10.24,12.29,-6.61,6.61],
		[103.4,-9.94,11.97,-5.19,5.19]],BLADE,METAL,.73)
	bevel([[101.,-9.1,9.1,1.29],[108.,-9.2,10.2,1.29],[109.23,-9.21,11.5,1.29],
		[126.,-9.47,11.53,1.29],[141.,-9.4,11.24,1.26],[158.,-9.,9.93,1.01],
		[169.,-8.24,7.74,.83],[180.,-7.16,2.7,.495],[189.,-5.25,-5.25,.0]],"abb1b1","e3e3dc",.466)
	for s in [-1.,1.]:
		punch(Vector3(-4.39,118.,1.367*s),Y*23.3,X*s*6.93,4 if s>0 else 5,STEEL)
		punch(Vector3(-2.1,31.,10.49*s),Y*20.91,X*s*5.96,17,"c1975b")

func butcher():
	var outline=[[-12.2,.0],[10.9,.0],[15.22,2.5],[16.1,6.51],[15.82,11.6],[12.52,23.],
		[11.4,47.],[13.41,61.1],[14.71,73.],[14.4,83.1],[12.17,99.21],[13.7,110.4],
		[13.32,113.9],[-13.92,113.9],[-15.26,94.],[-16.36,67.],[-18.,21.],[-17.34,5.26]]
	cheeks(outline,13.32,2.1,"73442c",GRAIN,[[-.7,18.],[.43,57.],[-.47,95.]],3.94,1.)
	grip([[109.,-14.19,14.67,-11.01,11.01],[111.,-16.31,16.3,-13.5,13.5],
		[114.,-16.44,16.4,-13.26,13.26,OX],[115.,-16.57,16.4,-13.22,13.22,"b0935e",GOLD],
		[120.,-16.09,16.,-12.47,12.47],[123.,-15.7,15.19,-7.36,7.36],
		[123.,-14.7,14.81,-6.5,6.5]],POLISH,METAL,.66)
	bevel([[118.,-14.,13.6,2.21],[125.,-15.,15.3,2.21],[128.,-15.9,22.49,2.21],
		[130.2,-16.12,66.21,2.21],[132.67,-16.56,72.94,2.21],[137.28,-16.66,74.19,2.21],
		[177.,-16.72,75.85,2.21],[221.,-16.47,76.,2.21],[263.,-15.3,75.,2.21],
		[289.,-14.4,72.46,2.21],[294.45,-13.64,71.3,2.21],[297.,-11.92,66.8,2.21]],"a1a8a8","d1d4d0",.793,true)
	for s in [-1.,1.]:
		punch(Vector3(.2,157.,s*2.34),Y*34.,X*s*15.,6 if s>0 else 8,OX)
		punch(Vector3(11.,157.,s*2.34),Y*29.,X*s*4.53,5,NAVY)
		plane(Vector3(-10.76,211.,s*2.305),Y*89.,X*s*.72,STEEL,HONE)

func sheath_knife():
	# Worn brass pommel and oval guard around stacked leather washers.
	grip([[.0,-11.,11.,-9.42,9.42],[2.,-14.78,14.78,-11.64,11.64],[5.,-16.,16.,-12.4,12.4],
		[11.,-16.,16.,-12.5,12.5],[14.,-15.66,14.53,-12.37,12.37,"765433"],
		[16.,-15.72,14.52,-12.25,12.25]],"ae8554",GOLD,.84)
	for s in [-1.,1.]:screw(Vector3(.0,8.,12.43*s),Z*s,2.91,"855f3a",.0,false)
	var rows=[]
	for j in 17:
		var t=j/16.
		var y=16.+j*6.53
		var w=13.9+sin(t*PI)*2.72+.91*cos(t*TAU*2.68)
		var x=-2.*sin(t*TAU)
		var z=11.54+sin(t*PI)*3.03
		for pair in [[-.55,.94],[.4,.977],[1.63,1.],[5.06,.984]]:
			var k=pair[1]
			var tint=("#38251b" if j%2 else "#423024") if pair[0]<.12 else ["#6c4130","#764432","#855135","#734431","#825137"][j%5]
			rows.append([y+pair[0],x-w*k,x+w*k,-z*k,z*k,tint,2])
	grip(rows,SADDLE,HIDE,.824,14)
	grip([[119.,-16.,16.,-12.,12.],[120.,-16.4,16.3,-12.36,12.36],[121.,-16.4,16.4,-12.4,12.4],
		[122.83,-15.8,15.8,-12.8,12.8,OX,METAL],[124.,-16.2,17.34,-13.5,13.5],
		[125.29,-21.,26.9,-14.,14.],[128.6,-27.5,27.5,-15.,15.],[131.8,-26.7,26.2,-14.3,14.3],
		[132.53,-23.62,24.1,-13.87,13.87]],"bd9359",GOLD,.8,20)
	grip([[131.,-16.,17.,-11.,11.],[134.,-15.72,16.93,-8.43,8.43],[135.,-13.41,15.51,-6.57,6.57]],POLISH,METAL,.65)
	bevel([[133.,-14.,13.2,2.65],[139.,-14.1,13.6,2.65],[141.,-14.3,14.64,2.65],[143.,-14.3,17.6,2.65],
		[146.,-14.51,20.82,2.65],[184.,-14.44,21.32,2.65],[203.,-14.12,21.36,2.65],
		[220.,-13.83,20.2,2.63],[234.,-10.23,17.91,2.26],[251.,-7.22,12.3,1.719],
		[265.,-6.14,4.84,1.12],[276.,-6.02,-6.02,.0]],"596064","b5bdbe",.55,false,true)
	for s in [-1.,1.]:
		punch(Vector3(.21,167.,2.743*s),Y*38.2,X*s*6.41,10 if s>0 else 8,"c5bbae")

func joint(x,y,side,r,top):
	var h=Vector3(x,y,top*side)
	var z=Z*side
	roll(h,z,[[-.75,r],[.0,r,EBONY],[.36,r*.84,POLISH],[.51,r*.76,BLADE],
		[.41,r*.53,STEEL],[.41,.0,"282f32",OXIDE]],16)
	screw(h+z*.48,z,r*.44,STEEL,.728,true,10)

func jackknife():
	# Lockback with hollow liners, two scales, thumb studs and a bowed clip.
	var side=[[-6.,.0],[5.,.0],[10.73,2.72],[13.98,8.44],[13.5,18.72],[9.31,55.44],
		[8.07,70.65],[10.6,77.64],[7.89,84.82],[8.11,90.5],[15.2,95.1],[16.,99.7],
		[13.6,106.76],[7.33,109.61],[-6.39,109.52],[-12.59,105.13],[-14.6,87.03],[-16.,50.53],
		[-15.32,24.73],[-13.25,10.23],[-10.1,3.59]]
	for s in [-1.,1.]:
		sheet(side,-4.51 if s<0. else 2.31,-2.31 if s<0. else 4.51,POLISH,METAL,.71)
		var copy=[]
		for pair in side:copy.append([pair[0]*.94,55.+(pair[1]-55.)*.962])
		sheet(copy,-9.64 if s<0. else 4.47,-4.47 if s<0. else 9.64,"495647",WEB,1.64)
		joint(-1.,98.86,s,7.04,9.635)
		joint(-3.6,12.92,s,3.77,9.63)
		joint(-7.31,74.13,s,2.46,9.63)
		joint(4.65,25.03,s,2.25,9.63)
		joint(4.31,11.9,s,2.25,9.63)
		for j in 9:
			var y=33.+j*3.53
			var a=Vector3(7.74,y,9.73*s)
			plane(a,X*.54*s+Y*.25,-Y*2.26+X*4.19,EBONY,OXIDE)
		# Thumb stud on the ricasso.
		roll(Vector3(-5.,119.,.0),Z*s,[[1.2,2.53],[3.71,2.43,OX],[4.,3.46,BRASS,GOLD],
			[5.1,3.46,SILVER],[5.3,3.06,POLISH],[6.,3.42,BLADE],[6.7,3.36,SILVER],[6.7,.0,OX]],12)
	shaft(Vector3(1.,9.,-3.),Vector3(1.,9.,3.),4.3,OX)
	sheet([[-14.75,26.1],[-10.68,12.6],[-8.,60.],[-11.,99.2],[-14.16,84.]],-2.29,2.29,OX,METAL,.58)
	round_box(Vector3(-4.,48.,-10.45),Vector3(8.97,74.,2.15),4.11,STEEL,METAL,.74)
	round_box(Vector3(-4.,51.,-11.5),Vector3(2.33,37.,.25),.82,OX,OXIDE,.09)
	punch(Vector3(-3.64,47.33,9.76),Y*30.,X*8.,9,"bcad8b",true)
	bevel([[96.,-9.,7.1,1.91],[108.,-9.7,9.21,1.94],[112.,-11.,7.55,1.94],
		[115.,-11.7,11.45,1.94],[117.,-12.,14.,1.94],[143.,-12.35,13.48,1.94],
		[162.,-12.2,12.3,1.93],[175.,-11.91,10.07,1.748],[191.,-7.2,4.89,1.27],[204.,-2.4,-2.4,.0]],"596167","949ca1",.412)
	for j in 7:
		shaft(Vector3(-11.8,116.+j*1.9,-1.21),Vector3(-11.8,116.+j*1.9,1.21),.72,OX,OXIDE,7)

func trail_knife():
	# Long full tang with blackened linen scales. The grip centre and
	# cutting point agree with KnifeForm after the bounds are centred.
	var path=[[-12.7,.0],[-1.,.0],[7.21,1.81],[10.72,6.93],[10.13,12.8],[7.33,20.14],
		[8.02,29.], [10.02,39.31],[10.73,57.82],[9.32,68.4],[7.53,76.91],
		[6.77,86.32],[9.48,92.16],[13.51,97.01],[12.79,102.],[-15.18,102.],
		[-16.41,83.3],[-16.46,58.24],[-17.32,32.2],[-18.,16.2],[-17.02,5.81]]
	cheeks(path,9.67,1.713,"343335",WEB,[[-3.8,15.4],[-2.,51.31],[-4.76,83.91]],3.16,1.)
	grip([[96.,-15.3,14.31,-9.11,9.11],[99.,-15.3,18.,-9.7,9.7],[103.,-15.14,17.36,-9.8,9.8],
		[105.,-14.93,15.6,-7.15,7.15],[106.,-14.81,12.,-6.45,6.45]],"797879",METAL,.54)
	bevel([[102.,-14.71,10.26,1.94],[115.,-14.22,10.04,1.94],[118.3,-13.91,13.9,1.94],
		[121.,-13.84,14.98,1.94],[152.,-13.74,14.32,1.94],[172.,-13.67,13.43,1.94],
		[190.,-13.45,11.22,1.63],[208.,-13.1,6.47,1.32],[224.,-11.67,-2.41,.761],
		[233.,-10.,-10.,.0]],"868f92","c3c6c6",.537)
	for s in [-1.,1.]:
		punch(Vector3(-5.87,136.,s*2.02),Y*31.,X*s*6.24,13 if s>0 else 11,OX)
