extends "res://spun.gd"

# Round section with a flatter inside for the thumb. The centre hole
# remains open from both sides even at the pivot.
func handle_oval(center,sign_):
	var last=[]
	for i in 15:
		var angle=(i%14)*TAU/14.
		var side=Vector3(cos(angle),sin(angle),.0)
		var at=center+Vector3(side.x*14.43,side.y*17.017,.0)
		var edge=[]
		for k in 7:
			var arc=TAU*(k%6)/6.
			var normal=side*cos(arc)+Z*sin(arc)
			var skin=Color("af5035").lerp(Color("6b382a"),.513*maxf(.0,-cos(arc)))
			var p=at+side*(cos(arc)*4.046)+Z*(sin(arc)*4.44)
			edge.append([p,normal,Vector2(float(i)/14.,float(k)/6.),skin,PAINT])
		if i:seam(last,edge)
		last=edge
	# Tapered ferrule follows the shared scissor pivot.
	var a=center+Vector3(-sign_*5.4,15.9,.0)
	shaft(a,Vector3(.0,63.,sign_*2.6),4.3,"963d2b",PAINT,6,2.86)

# Fruit is asymmetric along the stem and fluted around the calyx. Use
# one strip of tint across the peel; drying keeps the same UVs.
func peel_curve(rows,key,ripe,flush):
	var n=10
	var rings=[]
	var plum=key in ["plum","prune"]
	for j in rows.size():
		var row=rows[j]
		var loop=[]
		for i in n:
			var a=TAU*i/n
			var fold=.032*cos(a*5.+.199*j) if key=="apple" else .014*sin(a*3.+.21*j)
			if plum:fold-=.058*pow(maxf(.0,cos(a)),11.)
			var lift=.0
			if key=="apple" and j==rows.size()-2:lift=1.632*cos(a*5.)
			var p=Vector3(cos(a)*row[1]*(1.+fold)+row[3],row[0]+lift,sin(a)*row[2]*(1.+fold))
			loop.append(p)
		rings.append(loop)
	var last=[]
	for j in rings.size():
		var loop=[]
		var h=float(j)/(rows.size()-1)
		for i in n+1:
			var k=i%n
			var p=rings[j][k]
			var axial=rings[mini(j+1,rows.size()-1)][k]-rings[maxi(j-1,0)][k]
			var across=rings[j][(k+1)%n]-rings[j][posmod(k-1,n)]
			var normal=axial.cross(across).normalized()
			var a=TAU*k/n
			var blush=clampf(.367+.348*sin(a*1.294+1.372*h)+.162*h+.136*cos(3.*a),.0,1.)
			var pigment=Color(ripe).lerp(Color(flush),blush)
			var value=.824+.18*sin(PI*h)
			pigment=Color(pigment.r*value,pigment.g*value,pigment.b*value)
			loop.append([p,normal,Vector2(float(i)/n,1.-h),pigment,SKIN])
		if j:seam(last,loop)
		last=loop
		if j==0 or j==rings.size()-1:
			var normal=Y*(-1. if not j else 1.)
			var base=Vector3(rows[j][3],rows[j][0]+(.8 if not j else -.76),.0)
			var center=[base,normal,Vector2(.5,.5),Color("826138"),SKIN]
			for i in n:
				var ends=[]
				for k in [i,i+1]:
					var p=loop[k][0]
					var uv=Vector2(.5,.5)+Vector2(p.x-base.x,p.z)*.016
					ends.append([p,normal,uv,loop[k][3],SKIN])
				put_verts(center,ends[0],ends[1])

func blade_leaf(origin,radius):
	var mid=origin+Vector3(radius*.431,-.041*radius,-.196*radius)
	var end=origin+Vector3(radius*.817,-radius*.213,-.28*radius)
	for s in [-1.,1.]:
		var edge=mid+Vector3(.0,-radius*.092+s*radius*.185,s*radius*.236)
		var face=(mid-origin).cross(edge-origin).normalized()
		for direction in [face,-face]:
			var shade=Color("6e8441" if s>.0 else "91a94d")
			facet(origin,edge,mid,Vector2(.0,.5),Vector2(.51,.01),Vector2(.47,.49),direction,shade,SKIN)
			facet(mid,edge,end,Vector2(.47,.49),Vector2(.51,.01),Vector2(1.,.5),direction,shade,SKIN)
