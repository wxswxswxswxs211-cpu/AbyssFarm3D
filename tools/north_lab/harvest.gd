extends "res://larder_mesh.gd"
# Full profiles and local wear, from the orchard to the fireplace.
# Contours in mm, ordered from the underside, over the shoulder and
# into a stem well or cut. Keep offsets on the natural grip axis.
const BASKET=["apple","pear","prune","plum"]
const KINDLING=["logpiece","pole","skewer","spit","supper"]
const HARVEST=BASKET+KINDLING+["venison"]
const LOSSES=18
const BRANCH=16
const BUD=17
const FOLIAGE=19
func prepare_batch(z,base,bake=true):
	mount(z,base)
	var original=pigment
	pigment=ShaderMaterial.new()
	pigment.resource_name="Harvest"
	pigment.shader=preload("res://harvest_skin.gdshader")
	for channel in ["field","honing"]:pigment.set_shader_parameter(channel,original.get_shader_parameter(channel))
	for key in HARVEST:
		unwrap_scale=Vector3.ONE
		if key in BASKET:fruit(BASKET.find(key))
		elif key=="venison":
			start(210.,Y*36.)
			joint(false,1.,0.,true)
		elif key=="logpiece":billet()
		else:rod(key)
		keep(z,key,bake)

# Smooth normals run with each profile, including the concave top and
# the shallow longitudinal furrow on the two varieties of stone fruit.
func sweep(rows,tones,tiles,start_centre,end_centre,ends=null):
	var rings=[]
	var n=rows[0].size()
	for i in rows.size():
		var row=rows[i]
		var directions=[]
		for j in n:
			var along=row[(j+1)%n]-row[j-1]
			var above=rows[i+1][j] if i+1<rows.size() else row[j]
			var below=rows[i-1][j] if i>0 else row[j]
			directions.append(along.cross(above-below).normalized())
		rings.append(directions)
		if i==0:continue
		var a=rows[i-1]
		var b=rows[i]
		var na=rings[i-1]
		var nb=rings[i]
		for j in n:
			smooth_panel(a[j-1],a[j],b[j],b[j-1],na[j-1],na[j],nb[j],nb[j-1],tones[i],tiles[i])
	var first=ends[0] if ends else [tones[0],tiles[0]]
	var last=ends[1] if ends else [tones[-1],tiles[-1]]
	for j in n:
		facet(start_centre,rows[0][j-1],rows[0][j],O3,V3,U3,-Y,Color(first[0]),first[1])
		facet(end_centre,rows[-1][j-1],rows[-1][j],O3,V3,U3,Y,Color(last[0]),last[1])

func fruit(k):
	var h=[98.,111.,71.,63.][k]
	var levels=[81.,95.,60.4,54.][k]
	var w=[41.9,46.8,30.4,27.1][k]
	start(h)
	unwrap_scale=Vector3(.894,1.,.894)
	var apple=k==0
	var stone=k>=2
	var density=28 if stone else 32
	var tone=["a82e25","afaa4f","7c3446","4d455f"][k]
	var hue=["86521f","826235","742f36","4f3749"][k]
	var form=[
		[[.059,.07],[.037,.136],[.015,.217],[.009,.312],[.034,.419],[.08,.596],[.142,.715],[.213,.813],[.296,.896],[.397,.958],[.497,.984],[.601,1.],[.698,.985],[.789,.954],[.879,.895],[.949,.752],[.983,.638],[1.,.498],[.996,.382],[.96,.276],[.891,.174],[.848,.109],[.832,.064]],
		[[.032,.069],[.015,.146],[.005,.269],[.021,.401],[.054,.546],[.101,.711],[.157,.84],[.239,.964],[.326,1.],[.408,.985],[.5,.939],[.581,.839],[.666,.689],[.738,.566],[.816,.477],[.88,.427],[.933,.397],[.967,.346],[.995,.267],[1.,.191],[.996,.112],[.969,.052]],
		[[.021,.076],[.035,.236],[.063,.397],[.098,.546],[.148,.648],[.236,.805],[.315,.897],[.414,.963],[.529,1.],[.651,.967],[.766,.921],[.864,.825],[.931,.674],[.974,.475],[.998,.325],[1.,.205],[.977,.118],[.965,.071]],
		[[.003,.084],[.008,.221],[.042,.391],[.09,.549],[.15,.696],[.227,.82],[.315,.911],[.418,.977],[.51,1.],[.615,.983],[.708,.945],[.809,.851],[.888,.742],[.938,.608],[.973,.458],[.995,.337],[1.,.217],[.974,.125],[.942,.056]]
	][k]
	var rows=[]
	var shades=[]
	var dies=[]
	for i in form.size():
		var lev=form[i][0]
		var ring=[]
		for j in density:
			var a=j*TAU/density
			var lobe=cos(5.*a+.29+lev*.43)
			var r=w*form[i][1]*(1.+sin(3.*a+lev*1.35)*.015+cos(a*4.-lev*.91)*.007)
			var y=lev*levels
			if stone:
				var seam=pow(maxf(.0,cos(a-3.51+.27*lev)),73.)
				r*=1.-.083*seam-.022*sin(2.*a+.4)
				y-=minf(1.,lev*10.)*1.46*seam
				if i==0:y=.0
			else:
				var lobing=pow(absf(lev*2.-1.),2.12)
				r*=1.+(.009+.029*lobing)*lobe
				y+=lobing*lobe*(1.52 if apple else .596)
			var x=sin(a)*r
			var z=cos(a)*r*[1.034,1.061,1.032,1.021][k]
			var tilt=7.4*lev*lev if k==1 else 1.61*sin(3.*lev+.5*k)
			ring.append(Vector3(x+tilt,maxf(.0,y),z))
		rows.append(ring)
		shades.append(hue if i==0 or i>=form.size()-1 else tone)
		dies.append(20+k)
	var p=rows[-1][0].lerp(rows[-1][density/2],.5)
	sweep(rows,shades,dies,Y*maxf(.0,form[0][0]*levels),p-Y*.25)
	twig(p,h,k)
	if k!=2:
		var leaf_core=p.lerp(Vector3([-7.,-1.7,4.83,-3.26][k],h,1.5),.667)+Vector3(1.57,-.24,.788)
		leaf(leaf_core,k)

func twig(p,h,k):
	var size=[2.04,3.18,1.45,1.33][k]
	var rows=[]
	var shades=[]
	var dies=[]
	for i in 7:
		var f=i/6.
		var shift=p.lerp(Vector3([-7.,-1.7,4.83,-3.26][k],h,1.5),f)
		shift+=Vector3(sin(f*PI)*1.82,-.73*(1.-f),.91*sin(f*PI))
		var rad=size*[1.35,1.08,1.,.858,1.,1.25,.962][i]
		var ring=[]
		for j in 8:
			var a=j*TAU/8
			ring.append(shift+Vector3(sin(a)*rad,.0,cos(a)*rad*.86))
		rows.append(ring)
		shades.append("57402a" if i<4 else "756137")
		dies.append(BUD)
	sweep(rows,shades,dies,(rows[0][0]+rows[0][4])*.5,(rows[-1][0]+rows[-1][4])*.5,[["4a2e1d",BUD],["c19d64",BUD]])

func leaf(p,k):
	# Narrow fold, tilted midrib and a curled, irregular edge.
	var length_=[39.,34.,0.,23.1][k]
	var cross_=[9.2,11.,0.,5.2][k]
	var axis=Vector3(1.,.0,-.31).rotated(Y,.36-.53*k).normalized()
	var down=axis.cross(Y).rotated(axis,-.411 if k!=3 else .379)
	var last=[]
	for i in 12:
		var u=i/11.
		var v=pow(maxf(.078,sin(PI*u)),.83)
		var centre_line=p+axis*(length_*u)+down*(1.82*sin(PI*u))
		centre_line.y+=sin(u*PI)*2.48-u*u*(7.1 if k==0 else 4.8)
		var row=[]
		for j in 5:
			var offset=(j-2)*.5
			var pt=centre_line+down*offset*cross_*v*(1.+.109*sin(3.*i+j))
			pt.y+=absf(offset)*1.69*v
			if j==2:pt.y+=.28*v
			row.append(pt)
			if i==0 or j==0:continue
			var dark=["3f5025","4d662b","61732f","475a25"][j-1]
			var lower="5b6938"
			var u0=last[j-1]
			var u1=last[j]
			var u2=row[j]
			var u3=row[j-1]
			quad(u0,u1,u2,u3,Y,dark,FOLIAGE)
			var back=Y*.19
			quad(u0-back,u1-back,u2-back,u3-back,-Y,lower,FOLIAGE)
			if j==1:quad(u0,u3,u3-back,u0-back,-down,dark,FOLIAGE)
			if j==4:quad(u1,u2,u2-back,u1-back,down,dark,FOLIAGE)
			if i==1:quad(u0,u0-back,u1-back,u1,-axis,dark,FOLIAGE)
			if i==11:quad(u3,u3-back,u2-back,u2,axis,dark,FOLIAGE)
		last=row

func joint(cooked,factor,seed,loose):
	var rows=[]
	var tones=[]
	var dies=[]
	var width=100. if loose else 56.*factor
	var depth=64. if loose else 47.*factor
	var h=73. if loose else 70.*(.91+factor*.09)
	var n=28 if loose else 18
	var low=Vector3(-7.,.0,2.) if loose else Vector3(3.,.0,-1.)
	var high=Vector3(-6.,h,-3.) if loose else Vector3(-1.,h,-2.)
	# A pale fat cap follows the thick rear of the cut. Lateral
	# centres depart from the needle without breaking the pierced core.
	var slabs=[[.0,.461],[.044,.821],[.168,.925],[.318,.991],[.393,.993],[.446,.968],
		[.566,.992],[.771,.982],[.905,.934],[.949,.882],[.971,.616],[.991,.339]]
	for i in slabs.size():
		var lv=slabs[i][0]
		var row=[]
		for j in n:
			var a=j*TAU/n
			var lobe=.071*sin(3.*a+seed+lv*1.17)+.046*cos(5.*a-1.63*lv)+.038*sin(2.*a+seed)
			var r=slabs[i][1]*(1.+lobe)
			var dim=clampf(lv*10.,.0,1.)*clampf((1.-lv)*13.,.0,1.)
			var x=width*sin(a)*r
			var z=depth*cos(a)*r
			if loose:
				z-=.142*depth*pow(sin(a),2.)+.142*x
				x+=sin(a*2.)*width*.092
			var y=lv*h+dim*(3.29*cos(a*2.+lv*2.+seed)+2.74*sin(5.*a+seed))
			row.append(Vector3(x,y,z))
		rows.append(row)
		var sinew=i==5
		var skin="7c401e" if cooked else "7b2223"
		var edge="9d5829" if cooked else "9f4e42"
		tones.append((edge if sinew else skin) if i>1 else "754024" if cooked else "923334")
		dies.append(GRILL if cooked else CUT)
	var cap="7c4025" if cooked else "8d3030"
	sweep(rows,tones,dies,low,high,[[cap,dies[0]],[cap,dies[0]]])

func billet():
	start(411.)
	var rough="b6a082"
	var rows=[]
	var colors=[]
	var dies=[]
	var stops=[0.,1.5,3.5,23.,79.,132.,183.,219.,267.,322.,381.,405.,409.,411.]
	for i in stops.size():
		var y=stops[i]
		var next=[]
		for j in 32:
			var a=j*TAU/32.
			var bark=1.+.06*cos(3.*a-.4)+.022*sin(8.*a+1.3)+.017*sin(7.*a-y*.0061)
			var r=(96.-.0071*y)*bark
			if i==0 or i==stops.size()-1:r-=9.2
			elif i==1 or i==stops.size()-2:r-=4.3
			var p=Vector3(r*sin(a)+1.6*cos(y*.021),y,r*cos(a)+1.2*sin(y*.014))
			if i>0 and i<stops.size()-1:p.y+=minf(1.,minf(y*.46,(411.-y)*.46))*1.25*sin(8.*a+.3)
			next.append(p)
		rows.append(next)
		colors.append(rough if i>1 and i<stops.size()-1 else "976e49")
		dies.append(BARK if i>1 and i<stops.size()-1 else GRAIN)
	sweep(rows,colors,dies,Y*.0,Y*411.,[["d4ae7c",SAWN],["dcbd89",SAWN]])
	for j in 4:
		var a=[-.46,1.87,3.51,5.17][j]
		var dir=Vector3(sin(a),.0,cos(a))
		var spot=Y*[282.,173.,348.,101.][j]
		var slope=(dir+.34*Y).normalized()
		var root=77.*dir+spot
		roll(root,slope,[[.0,.0],[.0,16.5,"66503f",BARK],[17.,19.67,"846d52",BARK],
			[24.,14.,rough,BARK],[26.,10.82,"60452a",BARK],[25.1,8.2,"926e4c",GRAIN],[25.4,.0,"856848",BUD]],12)

func rod(key):
	var spindle=key=="spit" or key=="supper"
	start(1130.)
	unwrap_scale=Vector3(6.8,1.,6.8) if spindle else Vector3(15.,1.,15.)
	var rows=[]
	var colors=[]
	var dies=[]
	var shape=[[0.,17.4],[2.,19.8],[37.,20.1],[145.,19.7],[231.,18.62],[277.,19.8],[305.,20.3],
		[350.,18.3],[428.,18.2],[562.,17.4],[627.,18.2],[714.,18.3],[771.,19.3],[833.,17.1],[880.,16.7]]
	if key=="pole":shape.append_array([[957.,16.56],[1025.,16.1],[1097.,15.6],[1127.,15.48],[1130.,14.2]])
	else:shape.append_array([[902.,16.3],[919.,15.4],[986.,13.37],[1053.,9.03],[1103.,4.12],[1129.95,.68]])
	for i in shape.size():
		var y=shape[i][0]
		var blade=key!="pole" and y>=902.
		var wood="b48a59" if blade else "61452d"
		var sheet_=[]
		for j in 14:
			var a=TAU*j/14.
			var shift=sin(y*.007)*3.+cos(y*.015)*1.84
			var r=shape[i][1]*(1.+.046*sin(a*3.+.35)+.028*sin(a*6.+y*.004))
			var x=sin(a)*r+shift
			var depth=cos(a)*r+.9*cos(y*.031)+sin(y*.011)*2.36
			var jag=7.4*sin(a*3.)+3.84*cos(a*2.) if y==919. else .0
			if y==902.:jag=2.18*sin(a*4.)
			sheet_.append(Vector3(x,y+jag,depth))
		rows.append(sheet_)
		colors.append("d4b17a" if blade and y>1000. else wood)
		dies.append(GRAIN if blade else BRANCH)
	var a0=(rows[0][0]+rows[0][7])*.5
	var top=(rows[-1][0]+rows[-1][7])*.5
	sweep(rows,colors,dies,a0,top,[["cfad77",SAWN],["ddbf84",SAWN]])
	for k in 3:
		var axis=Vector3(cos(k*2.64),.86,sin(k*2.64)).normalized()
		var pivot=Y*[269.,764.,80.][k]+axis*10.
		var h=[20.,16.,15.][k]
		roll(pivot,axis,[[0.,.0],[.0,7.34,"3a2b1c",BRANCH],[h*.68,6.8,"725539",BRANCH],
			[h,5.82,"56432d",BRANCH],[h,4.3,"967050",GRAIN],[h+.4,.0,"c19d5f",SAWN]],8)
	if spindle:
		for j in 3:
			stamp=Transform3D(Basis(Y,.77*j+.07)*Basis(Z,.052-.08*j),Vector3([-2.,4.,-2.][j],824.+j*77.,.0))
			joint(key=="supper",[.99,1.,.853][j],j*1.37,false)
		stamp=ID
	elif key=="skewer":
		for j in 8:
			var y=477.+j*5.552
			var pad=Vector3(3.01*sin(y*.007)+cos(y*.015)*1.84,y,sin(y*.011)*2.36+cos(y*.031)*.9)
			var axis=Vector3(.013*sin(j*4.52),1.,.039*cos(j*3.)).normalized()
			roll(pad,axis,[[.0,.0],[.0,19.7,"6f5131",LOSSES],[1.17,20.85,"a4814f",LOSSES],
				[4.19,20.61,"a38456",LOSSES],[5.28,19.3,"73512e",LOSSES],[5.28,.0,"654c31",LOSSES]],10)
