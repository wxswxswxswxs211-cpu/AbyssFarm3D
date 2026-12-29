extends RefCounted
# Pattern-cut watch cap. Dimensions in mm in head rest space. The folded
# band rolls continuously into the crown. The inside lip has its own return.
const SIDES=72
# height, radius allowance, crown shift in Z, knit arc length, occlusion
const PATTERN=[
	[30.,-8.,0.,0.,.25],[14.,-9.,0.,15.,.29],
	[6.,-9.,0.,23.,.38],[2.,-7.,0.,28.,.54],
	[.2,-4.,0.,32.,.66],[0.,.9,0.,37.,.72],
	[.95,5.2,0.,41.,.86],[3.5,8.,0.,45.,.96],
	[8.1,9.,0.,50.,1.],[17.,9.3,0.,59.,1.],
	[30.,10.,0.,72.,1.],[39.,10.4,0.,81.,1.],
	[43.,10.1,0.,85.,1.],[46.,9.,0.,88.,1.],
	[47.9,6.4,0.,92.,.95],[48.2,3.5,0.,95.,.81],
	[47.1,1.,0.,98.,.55],[44.,.1,0.,101.,.34],
	[43.,-.8,0.,103.,.27],[46.,-1.6,0.,106.,.31],
	[50.,-1.9,-.3,110.,.57],[54.,-1.5,-.8,114.,.83],
	[59.,-.9,-1.75,119.,.95],[66.,-.3,-3.5,126.,.99],
	[73.,-1.4,-5.,133.,1.],[80.,-3.,-7.,140.,1.],
	[87.,-5.5,-9.,148.,1.],[94.,-8.3,-11.,155.,1.],
	[101.,-12.9,-13.5,163.,1.],[108.,-19.,-16.,172.,1.],
	[114.,-27.,-18.,182.,1.],[119.,-36.,-20.,192.,1.],
	[123.,-47.,-22.,204.,1.],[125.,-58.,-23.,215.,1.],
	[126.,-69.,-24.,226.,.95],[125.,-79.,-25.,236.,.9],
	[123.,-84.,-25.6,242.,.82],[122.,-87.,-26.,245.,.75]
]

var form:int
var yarn:ShaderMaterial

func build(z):
	yarn=ShaderMaterial.new()
	yarn.resource_name="Skagen"
	yarn.shader=preload("res://knit.gdshader")
	yarn.set_shader_parameter("dye",Color("3c4a5a"))
	for pair in [["yarn","wool_color"],["normal_gl","wool_normal"],["depth","wool_depth"],["nap","wool_rough"]]:
		yarn.set_shader_parameter(pair[0],z.materials.image(pair[1]))
	for variant in 3:
		form=variant
		var tag=["watchcap_m","watchcap_f","watchcap"][form]
		var root=Node3D.new()
		var panel=MeshInstance3D.new()
		panel.name="Body"
		# Worn caps share the unaltered fitted surface. A loose cap
		# can also be seen across a shop or a street.
		panel.mesh=preload("res://stores.gd").levels(tailor()) if tag=="watchcap" else tailor()
		panel.mesh.resource_name=tag
		root.add_child(panel)
		panel.owner=root
		var packed=PackedScene.new()
		var err=packed.pack(root)
		assert(err==OK)
		z.cache[tag]=packed
		root.free()

func gather(a:float,cut:Array)->Vector3:
	var h:float=cut[0]
	var hood:=smoothstep(39.,122.,h)
	var top:=maxf(.0,(88.+cut[1])/88.)
	var c:=cos(a)
	var s:=sin(a)
	# Elasticity is concentrated in the return. The ribs follow the bias of
	# the turn-up and progressively relax under the three knitted gores.
	var back:=1.-smoothstep(-.83,.6,c)
	var tuck:=smoothstep(47.,66.,h)*(1.-smoothstep(78.,99.,h))
	var band:=1.-smoothstep(42.,55.,h)
	var edge:=1.-smoothstep(47.,130.,h)
	var hang:=edge
	var width:=85.4 if form==0 else 82.9
	var length:=114. if form==0 else 107.8
	var front:=18.1*c-2.35*s+1.25*cos(3.*a-.72)+1.3*sin(2.*a)
	var hem:=front*edge
	var sag:=sin(2.*a+h*.071)+.43*cos(3.*a-h*.106)
	var draw:=smoothstep(42.,117.,h)
	var turn:=a-.39+.018*sag-.00068*h
	var dart:=pow(.5+.5*cos(6.*turn),8.)
	var loose:=pow(.5-.5*c,2.)
	var ease:=.86*sin(3.*a-.063*h)+.56*cos(a*5.+.033*h)
	var push:=1.-smoothstep(.015,.21,top)
	var crease:=h-69.-6.6*c+9.*s+4.4*sin(3.*a+.45)
	var rumple:=exp(-pow(absf(crease)/6.4,2.))
	var roll:=exp(-pow(absf(crease-11.)/8.4,2.))
	var strain:=back*(3.6*roll-4.7*rumple+1.05*tuck*sag)
	var pull:=top*(ease+strain+draw*(.75-4.6*dart))
	# Allow for the occipital ridge above the folded return.
	if form!=2:
		var nape:=smoothstep(38.,48.,h)*(1.-smoothstep(58.,82.,h))
		pull+=nape*back*(6.1 if form==0 else 4.6)
		pull-=smoothstep(53.,77.,h)*(1.-smoothstep(80.,114.,h))*maxf(0.,c)*3.1
	var rise:=h*(1.-.128*band)
	var y:float=(1659. if form==0 else 1660.5)+rise+hem
	y+=hood*(15.8+top*(1.3*cos(a+.13)+1.7*sag-6.4*dart-9.1*top))
	y-=loose*hood*(3.8*top+5.2*tuck)
	y+=1.7*sin(3.*a+.015*h)*edge
	var lift:=smoothstep(47.,111.,h)
	var ry:float=(top-1.)*(1.-.26*band)+1.
	var x:float=s*(width*ry+pull)+hood*(-7.2+top*4.1*sin(2.*a+.26))
	var z:float=c*(length*ry+pull)- (70. if form==0 else 62.5)+cut[2]
	z-=lift*10.6-smoothstep(90.,125.,h)*6.7
	z-=c*maxf(c,.0)*top*lift*7.8
	# Set a narrow crown seam into each dart. The crest lies slightly aft.
	y-=push*1.45
	if form==1:
		x+=hood*3.1
		y+=hood*(1.4+2.4*top*s)
		z-=3.8*hood
	if form==2:
		# On a table the elastic relaxes, the back collapses into two
		# folds and the contact ring settles under the weight of the hat.
		x=x*1.167+hood*7.8
		z=(z+62.5)*1.077-hood*2.6
		var press:=smoothstep(43.,70.,h)*(1.-smoothstep(76.,117.,h))
		y=(h+hood*(5.1+top*(8.*c+2.*sag-dart*5.3)))+minf(1.,h*.09)*hang*(4.4+3.*s+sin(a*4.))
		z+=8.4*press*loose*(sin(h*.27+2.*s)+.6)
		x+=s*press*(2.3*cos(h*.157)+1.35*ease)
	return Vector3(x,y,z)*.001

func tailor():
	var rows=PATTERN.size()
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(yarn)
	var points=PackedVector3Array()
	for r in rows:
		for i in SIDES:
			points.append(gather(TAU*(float(i)/SIDES-.5),PATTERN[r]))
	# Relax the shoulders along the meridians. Leave the rolled hem,
	# centre seam and lip crisp without introducing a hard ridge at the nape.
	for pass_idx in 2:
		var previous=points.duplicate()
		for r in range(21,rows-2):
			for i in SIDES:
				var k=r*SIDES+i
				points[k]=previous[k]*.44+(previous[k-SIDES]+previous[k+SIDES])*.28
	for r in rows:
		var row=r*SIDES
		var stride=SIDES+1
		for i in stride:
			var j=i%SIDES
			var ix=row+j
			var p=points[ix]
			var d=points[row+(j+1)%SIDES]-points[row+posmod(j-1,SIDES)]
			var lo=p-points[maxi(0,r-1)*SIDES+j]
			var hi=points[mini(rows-1,r+1)*SIDES+j]-p
			var norm=d.cross(lo.normalized()+hi.normalized()).normalized()
			var fraction=float(i)/SIDES
			var h:float=PATTERN[r][0]
			var v=.976-float(PATTERN[r][3])*.00166
			surface.set_uv(Vector2(.002+.996*fraction,v))
			surface.set_normal(norm)
			surface.set_color(Color(PATTERN[r][4],1. if r<=18 else .0,smoothstep(60.,112.,h),1.))
			surface.add_vertex(p)
			if i<SIDES and r<rows-1:
				var v0=r*stride+i
				for q in [v0,v0+stride,v0+1,v0+1,v0+stride,v0+stride+1]:
					surface.add_index(q)
	var first=(rows-1)*(SIDES+1)
	var middle=Vector3.ZERO
	for k in SIDES:middle+=points[(rows-1)*SIDES+k]/SIDES
	for k in SIDES:
		surface.set_normal(Vector3.UP)
		surface.set_color(Color(.66,0.,1.,1.))
		surface.set_uv(Vector2(.002+.996*(float(k)+.5)/SIDES,.566))
		surface.add_vertex(middle-Vector3.UP*.00036)
		for idx in [first+k,first+SIDES+1+k,first+k+1]:surface.add_index(idx)
	surface.generate_tangents()
	return surface.commit()
