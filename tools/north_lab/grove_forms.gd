extends RefCounted
# One set of shared meshes for the street planters, forest cells and
# station scatter. Local y is a fraction of the height of the whole tree.
# The origin of the trunk stays aligned with the collision cylinder.
const MODELS={
	"pine_tree_snow":["needles","furrow"],
	"tree03":["silverleaf","silver"],"tree04_winter":["silverleaf","silver"],
	"bush01_winter":["thicket"],"bush02":["thicket"],"bush03_winter":["thicket"]
}
const Understory=preload("res://field_herbs.gd")
var sward:ArrayMesh
var near_parts={}
var distant_parts={}
var paints={}
var layers={}
var weather_code=Vector4(-1.,0.,0.,0.)
var last_air=-200.
var last_phase=-1.

# Vertex shaping is evaluated equally for matching wood and leaves.
# Trees of a given species keep the same instance buffer across LODs.
const HABIT="""
instance uniform float trained_tree = 0.;
vec3 tree_habit(vec3 v,vec3 origin,float temper,bool spruce) {
	if(trained_tree>.5)return v;
	float habit=sin(dot(origin.zx,vec2(.516,.295)));
	float tip=smoothstep(.298,.98,v.y);
	vec2 drift=vec2(.042*habit,.061*temper)*tip;
	float spread=(spruce?.973:1.019)+temper*(spruce?.17:.205);
	v.xz*=mix(1.,spread,smoothstep(.217,.51,v.y));
	float band=smoothstep(.17,.31,v.y);
	float canopy_run=smoothstep(.01,.19,length(v.xz));
	v.xz+=drift+vec2(.025*sin(v.y*9.+2.*habit),.019*cos(v.y*13.+2.*temper))*canopy_run*band;
	v.y+=.027*habit*sin(7.17*v.y)*canopy_run*band;
	return v;
}
// Auxiliary twigs reduce to the exact branch point before the CPU
// retires a cluster. Use the main eye even on the shadow passes.
instance uniform float bud_radius=0.;
vec3 approach(vec3 vertex,vec3 joint,float range_to_camera) {
	if(bud_radius<=.0)return vertex;
	return mix(vertex,joint,smoothstep(bud_radius*.61,bud_radius,range_to_camera));
}

vec3 fir_habit(vec3 v,vec3 pos,float span) {
	if(trained_tree>.5){
		v.y-=.012*(1.-v.y);
		v.xz*=1.115;
	}else{
		float clear=clamp((3.54-span*.232)/max(span,1.),.0,.138);
		float skirt=sin(dot(pos.zx,vec2(.729,.84)));
		float minimum=clamp(.045+(2.26+.267*skirt)/max(1.,span),.148,.287);
		v.y+=(clear+.074+.061*(1.+skirt))*(1.-v.y);
		v.y+=max(.0,minimum-v.y)*.786;
		v.xz*=.992+.099*sin(pos.x*.49+v.y*11.4);
	}
	return v;
}

vec3 hazel_habit(vec3 v,vec3 pos,float temper,float storm,float time) {
	float phase=dot(pos.xz,vec2(.63,.21))+v.y*3.7;
	float air_speed=sin(time*1.38-phase)+.31*sin(time*3.19-2.3*phase);
	v.xz*=1.+.179*temper;
	v+=vec3(.031,-.019,.017)*air_speed*(.36+storm)*v.y*v.y;
	return v;
}
"""

static func shader(file):
	var s=Shader.new()
	s.code=FileAccess.get_file_as_string("res://"+file+".gdshader").replace("// tree habit",HABIT)
	return s

func setup(book):
	if not paints.is_empty():return
	sward=Understory.cluster()
	var boughs=shader("coast_grove")
	var stone=shader("grove_surface")
	for key in ["needles","silverleaf","thicket","rushes","silver","furrow","gneiss"]:
		var ink=ShaderMaterial.new()
		ink.resource_name="grove/"+key
		if key in ["silver","furrow","gneiss"]:
			ink.shader=stone
			ink.set_shader_parameter("grain",int(key=="silver")+2*int(key=="gneiss"))
			book.load_pair(key)
			ink.set_shader_parameter("summer_tex",book.pigments[key])
			ink.set_shader_parameter("relief",book.grain[key])
		elif key=="rushes":
			ink=Understory.dress(book,Understory.Site.UNDERWOOD)
			ink.resource_name="grove/"+key
		else:
			ink.shader=boughs
			ink.set_shader_parameter("family",["needles","silverleaf","thicket"].find(key))
			ink.set_shader_parameter("mask",book.image(key))
			ink.set_shader_parameter("lamina",book.image(key+"_nr"))
		paints[key]=ink
	var shrub=start()
	var ground=tools()
	thicket(shrub,ground)
	finish_boost(ground,"Scrub","furrow","thicket")
	shrub.index()
	near_parts.thicket=shrub.commit()
	for detail in [false,true]:
		var parts=near_parts if detail else distant_parts
		var trunk=start()
		var crown=start()
		var kit=tools() if detail else []
		conifer(trunk,crown,detail,kit)
		if detail:finish_boost(kit,"Spruce","furrow","needles")
		trunk.index();crown.index()
		parts.needles=crown.commit()
		parts.furrow=trunk.commit()
		trunk=start()
		crown=start()
		kit=tools() if detail else []
		birch(trunk,crown,detail,kit)
		if detail:finish_boost(kit,"Birch","silver","silverleaf")
		trunk.index();crown.index()
		parts.silverleaf=crown.commit()
		parts.silver=trunk.commit()

func model(book,id):
	setup(book)
	var n=Node3D.new()
	for key in MODELS[id]:
		var draw=MeshInstance3D.new()
		draw.name=key
		draw.mesh=near_parts[key]
		draw.extra_cull_margin=.17
		draw.material_override=paints[key]
		n.add_child(draw)
	return n

static func growth(s):
	# A new reference date starts with the appropriate stage. These
	# instants also follow natural midnight rollover and saved time.
	return (posmod(s.day,s.SEASON_DAYS)+floor(s.minute/15.)/96.)/s.SEASON_DAYS

func weather(s):
	var value=Vector4(s.season,s.snow_depth,s.wetness,s.overcast)
	var phase=growth(s)
	if weather_code==value and s.air==last_air and last_phase==phase:return
	last_phase=phase
	weather_code=value
	last_air=s.air
	for m in paints.values():
		m.set_shader_parameter("climate",weather_code)
		m.set_shader_parameter("air",last_air)
		if m.shader==paints.silverleaf.shader or m==paints.rushes:m.set_shader_parameter("growth",phase)

static func start():
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_uv(Vector2.ZERO)
	tool.set_uv2(Vector2.ZERO)
	tool.set_normal(Vector3.UP)
	return tool

static func ray(a):
	return Vector3.RIGHT.rotated(Vector3.UP,a)

# One ring per change in direction. Reusing the two flanking rings at
# each bend also avoids light leaks around the forks in a bare winter tree.
static func bole(tool,path,widths,sides,flute=false,layer=0.):
	var along=(path[1]-path[0]).normalized()
	var tangent=along.cross(Vector3.FORWARD if absf(along.z)<.82 else Vector3.RIGHT).normalized()
	var prev=[]
	var face=[]
	tool.set_uv2(Vector2(layer,1.))
	tool.set_uv(Vector2(widths[0],0.))
	for i in path.size():
		var a=maxi(i-1,0)
		var b=mini(i+1,path.size()-1)
		along=(path[b]-path[a]).normalized()
		tangent=(tangent-along*tangent.dot(along)).normalized()
		var step=(widths[a]-widths[b])/maxf(.0001,path[b].distance_to(path[a]))
		var ring=[]
		var normals=[]
		for j in sides:
			var angle=j*TAU/sides
			var axis=tangent.rotated(along,angle)
			var pad=1.
			if flute:
				var toe=1.-smoothstep(.018,.093,path[i].y)
				pad+=.042*sin(3.*angle+.36)+toe*(.41*maxf(.0,cos(4.*angle+.34))-.13)
			ring.append(path[i]+axis*widths[i]*pad)
			normals.append((axis+along*step*pad).normalized())
		if i:
			for k in sides:
				var h=(k+1)%sides
				tool.set_normal(face[k]);tool.add_vertex(prev[k])
				tool.set_normal(normals[k]);tool.add_vertex(ring[k])
				tool.set_normal(face[h]);tool.add_vertex(prev[h]);tool.add_vertex(prev[h])
				tool.set_normal(normals[k]);tool.add_vertex(ring[k])
				tool.set_normal(normals[h]);tool.add_vertex(ring[h])
		face=normals
		prev=ring

static func band(tool,a,b,v,w,u0,u1):
	for xy in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
		tool.set_uv(Vector2(lerpf(u0,u1,xy.x),xy.y))
		tool.add_vertex((a+v*(2.*xy.y-1.)).lerp(b+w*(2.*xy.y-1.),xy.x))

# The midrib of each spray runs away from the trunk. Roll the leaf
# clusters around this axis, with an upturned or trailing tip.
static func spray(tool,a,b,across,width,roll,bend,shade,detail,root_width:=.72):
	var axis=(b-a).normalized()
	var flank=(across-axis*axis.dot(across)).normalized()*width
	var u=flank.rotated(axis,roll)
	# The branch's longitudinal tangent and lateral axis also define
	# the orientation of the folded laminae in the offline normal plate.
	tool.set_normal(axis.cross(u).normalized())
	tool.set_tangent(Plane(axis,1.))
	tool.set_uv2(Vector2(shade,roll))
	if detail:
		var mid=(a+b)*.5+Vector3.UP*bend
		var v=flank.rotated(axis,roll*.71)
		band(tool,a,mid,u*root_width,v,0.,.5)
		band(tool,mid,b,v,flank.rotated(axis,roll*.4)*.82,.5,1.)
	else:
		band(tool,a,b,u*.94,u,0.,1.)

# Spruce has tiers of outward sweeping boughs with short pendant tips.
# Keep open space below the green skirt for a player looking up the trunk.
static func conifer(trunk,crown,detail,kit):
	if detail:roots(kit,true)
	var up=Vector3.UP
	if detail:
		bole(trunk,[Vector3.ZERO,up*.049,up*.082,up*.433,up*.974],[.035,.019,.014,.0107,.0011],8,true)
		for k in 5:
			var dir=ray(k*2.38)
			var joint=up*(.156+.033*k)
			var end=joint+dir*(.051+.022*sin(k*3.74))-up*(.008+.019*cos(k*2.143))
			bole(trunk,[joint,end],[.0041,.0012],3)
	else:bole(trunk,[Vector3.ZERO,up*.975],[.016,.002],4)
	var tiers=[.0,.096,.166,.267,.352,.435,.564,.698,.826,.906,1.] if detail else [.0,.166,.352,.564,.826,1.]
	for t in tiers:
		var at=.267+.687*t
		var spokes=(6 if t<.53 else 5 if t<.84 else 4) if detail else 4
		for j in spokes:
			var k=j+roundf(t*63.)*6.
			var a=TAU*j/spokes+t*32.88+.183*sin(k*4.1)
			var along=ray(a)
			var side=along.cross(up)
			var size=(.033+.209*pow(1.-t,.743))*(.943+.121*cos(k*5.03))
			var root=up*(at+.023*sin(k*3.49))
			var decay=1.-t
			var slope=-.054+.072*t+(.005+.026*decay)*cos(2.912*k)
			var tip=root+along*size+up*slope
			var roll=.407*sin(k*2.324)+.221
			var width=.014+.446*size
			var bright=.53+.37*t+.152*sin(k*3.922)
			var bend=-.021*decay-.003
			var broad=detail and t<.89
			spray(crown,root,tip,side,width if detail else width*1.3,roll,bend,bright,broad,.29 if broad else .63)
			if broad:
				fir_sprouts(kit,root,(root+tip)*.5+up*bend,tip,along,side,width,bright,k,decay)
				var tail=tip-up*(.032+size*.147)+side*(size*.286*sin(k))
				var fork=(root+tip)*.5+up*bend
				spray(crown,fork,tail,side,width*.75,signf(sin(k+1.))*1.24+roll,.0,bright*.77,false)
				if t<.397:
					var spur=side*signf(sin(k+1.))
					var lower=fork+spur*size*.452+along*.023-up*(.041+.012*cos(k))
					spray(crown,root.lerp(fork,.68),lower,along,width*.61,.98*cos(k),.0,bright*.89,false)
	for j in 3:
		var d=ray(j*2.0944)
		spray(crown,up*.884,up*1.018+d*.011,d.cross(up),.023,.26,.0,.98,false)

# The primary forks start at different heights. Extend a second leader
# on the light side of the tree so the silhouette is not a round tuft.
static func birch(trunk,crown,detail,kit):
	if detail:roots(kit,false)
	var up=Vector3.UP
	var low=Vector3(.012,.296,-.009)
	var high=Vector3(-.023,.584,.008)
	var peak=Vector3(.048,.922,.029)
	if detail:
		var foot=Vector3(.003,.083,-.002)
		bole(trunk,[Vector3.ZERO,foot*.568,foot,low,high,peak],[.041,.026,.019,.016,.011,.0019],8,true)
	else:bole(trunk,[Vector3.ZERO,low,high,peak],[.024,.016,.011,.002],3)
	var limbs=[0,1,2,3,4,5,6,7,8,9,10,11] if detail else [0,1,3,4,6,9,11]
	for i in limbs:
		var t=i/11.
		var a=i*2.399+.18*sin(i*.794)
		var along=ray(a)
		var side=along.cross(up)
		var root=low.lerp(high,t*2.) if t<.5 else high.lerp(peak,(t-.5)*1.71)
		var length=(.239-.165*t*t)*(.97+.143*cos(i*3.48))
		var top=1. if i in [1,4,6] else .0
		var elbow=root+along*length*.45+up*(.096+.067*top-.075*t+.036*cos(i*2.762))
		var tip=elbow+along*length*.55+side*.033*sin(i*1.33)+up*(.088+.074*top-.059*t+.031*sin(i*1.341))
		var shade=.587+.303*t+.136*sin(a+.4)
		var r=.0089-.0043*t+.002*top
		if detail:
			bole(trunk,[root,elbow,tip],[r,.0049,.0014],3)
		else:bole(trunk,[root,tip],[r,.0019],3)
		var w=.111-.052*t
		if detail:ribbons(kit,elbow,tip,along,side,w,shade,i)
		var leader=tip+up*(.154-.043*t)+along*.041
		spray(crown,tip,leader,side,w,.977*sin(a),-.006,shade+.134,detail and top>.0)
		for j in [-1.,1.]:
			var end=tip+side*(j*w*.948)+along*w*.81-up*w*(1.19+.447*sin(i*4.1+j))
			spray(crown,tip,end,side,w*1.09,j*.877,.031,shade,detail and i<9)
			if detail:
				var fork=elbow+side*(j*w*1.11)+along*.054+up*(.036+.054*sin(i*1.93+j))
				spray(crown,elbow,fork,along,w*.89,-j*1.274,.014,shade*.813,i%2==0,.36)
				var tassel=fork-up*(.116+.059*sin(a+j))+along*.043+side*j*.044
				spray(crown,fork,tassel,side,w*.92,.731*j+.379*sin(a),.0,shade*.897,false)
		if detail and top>0.:
			var fork=elbow+along*.014-side*.062+up*.157
			bole(trunk,[elbow,fork],[.0049,.0012],3)
			spray(crown,fork,fork+up*.14+side*.039,along,w,-.74,.024,shade,true)
			spray(crown,fork,fork-side*.098+along*.059-up*.097,along,w,.513,.014,shade,true)
		if detail and top>0.:spray(crown,elbow,tip+up*.019,side,w,.34,.009,shade*.93,false)
		if not detail:spray(crown,root.lerp(tip,.47),tip-side*.094+up*.048,along,w,.72,.0,shade*.81,false)
	spray(crown,peak-up*.032,peak+up*.142+Vector3(.055,.0,.0),Vector3.BACK,.089,.86,.01,.96,detail)

static func thicket(tool,kit):
	for i in 12:
		var radial=ray(i*2.39996)
		var side=radial.cross(Vector3.UP)
		var height=.611+.246*cos(i*5.623)+.041*sin(i*1.307)
		var end=Vector3.UP*height+radial*(.62-.277*height+.146*sin(i*2.871))
		var base=radial*.091
		spray(tool,base,end,side,.227,.826*sin(i*1.821),.083,.56+.25*cos(i),true,.181)
		var joint=(base+end)*.5+Vector3.UP*.083
		wands(kit,base,joint,end,side,radial,i)
		spray(tool,joint,end+side*.174+Vector3.UP*.148,side,.173,-1.5,.0,.76,false)

# An additional pair of surfaces for a few trees around the walker. Build
# once per species. Each spray knows its point of attachment (CUSTOM0).
func finish_boost(kits,tag,wood,leaf):
	var merged=ArrayMesh.new()
	for i in 2:
		kits[i].set_material(paints[wood if i==0 else leaf])
		kits[i].index()
		kits[i].commit(merged)
	layers[tag]=merged

static func tools():
	var kit=[]
	for i in 2:
		var work=SurfaceTool.new()
		work.begin(Mesh.PRIMITIVE_TRIANGLES)
		work.set_custom_format(0,SurfaceTool.CUSTOM_RGB_FLOAT)
		work.set_uv(Vector2.ZERO)
		work.set_uv2(Vector2.ZERO)
		work.set_normal(Vector3.UP)
		kit.append(work)
	return kit

static func anchor(kit,p:Vector3):
	var start_point=Color(p.x,p.y,p.z,1.)
	for tool in kit:tool.set_custom(0,start_point)

# Root buttresses wander over the surface rather than terminating at the
# straight open rim of the cylinder. The base falls into the original soil.
static func roots(kit,pine):
	for j in 7:
		var a=j*2.4+.209*cos(j)
		var aim=ray(a)
		var side=aim.cross(Vector3.UP)
		var k=(1. if pine else 1.08)+.14*cos(4.273*j)
		var root=Vector3.UP*(.074+.017*cos(1.68*j))+aim*.008
		var toe=Vector3.UP*.045+aim*.021*k+side*.004*sin(j*2.1)
		var turn=toe+aim*(.019+.009*cos(j*1.7))+side*.013*sin(7.*j)-Vector3.UP*.011
		anchor(kit,root)
		bole(kit[0],[root,toe,turn,turn+aim*.026-Vector3.UP*.022],[.0053,.0071,.0043,.0011],4)

# The defoliated limbs still connect to the wood. Needles overhang their
# last attachment. Small, upward fans at the outer ends catch low light.
static func fir_sprouts(kit,p,q,r,dir,side,rad,lift,k,decay):
	anchor(kit,p)
	var elbow=q.lerp(r,.618)+Vector3.UP*.006
	var girth=.00375*decay+.00161
	bole(kit[0],[p,q,elbow,r],[girth,girth*.711,girth*.348,.00057],3,false,1.)
	var flip=signf(cos(2.34*k))
	for s in [-1.,1.]:
		var at=p.lerp(q,.89) if flip==s else q
		var tip=at+rad*(side*(.667*s)+dir*.213)-Vector3.UP*(.014+.023*decay+.013*sin(k*2.316+s))
		bole(kit[0],[at,tip],[girth*.653,.00043],3,false,1.)
		spray(kit[1],at,tip,dir,.56*rad,1.321*s+.169*cos(k),-.012,lift-.081,true,.31)
		var curl=elbow+side*(.548*s*rad)+dir*.022+Vector3.UP*(.028+.009*cos(k*3.54))
		spray(kit[1],elbow,curl,side,rad*.454,.847*flip,.0,lift+.063,false,.43)
		if decay>.46:
			var tail=tip+dir*rad*.71+side*s*rad*.261-Vector3.UP*rad*.41
			spray(kit[1],tip,tail,side,.417*rad,s*.557,.0,lift-.148,false)

static func ribbons(kit,elbow,tip,along,side,w,shade,k):
	var up=Vector3.UP
	for s in [-1.,1.]:
		var base=tip.lerp(elbow,.353) if s<0 else tip
		anchor(kit,base)
		var b=base+side*s*(.763+.174*sin(k*3.778+s))*w+along*(.034+.042*cos(k*1.839))
		b+=up*(.012+.04*cos(k*1.568+s*.679))
		var c=b+side*w*s*(.471+.257*sin(k))+.294*w*along-up*.042
		var d=c+side*s*w*.381+along*.011-up*(.042+.039*w)
		bole(kit[0],[base,b,c,d],[.0028,.0019,.00096,.00035],4)
		var vane=b+up*(.072+.051*sin(k+s))+side*s*.071
		bole(kit[0],[b,vane],[.002,.00051],3)
		spray(kit[1],b,vane,along,.481*w,1.09*sin(k),.014,shade+.113,true,.27)
		spray(kit[1],c,d+along*.039-up*w*.694,side,.653*w,.451+.902*cos(k),.018,shade-.043,true,.49)
		var out=b+along*.061+side*s*w*.443-up*.083
		bole(kit[0],[b,out],[.00173,.00037],3)
		spray(kit[1],b,out,side,.587*w,.948*s,.021,shade-.094,true,.33)
		spray(kit[1],d,d+side*.027+along*w*.731-up*.065,along,.438*w,.847*s,.0,shade-.128,false)
		if k%3!=1:
			var low=elbow+side*s*w*1.01-up*.021
			anchor(kit,elbow)
			bole(kit[0],[elbow,low],[.0029,.00078],3)
			spray(kit[1],low,low+side*.038+along*w-up*w,side,.671*w,.823*s,.012,shade-.126,true)

static func wands(kit,base,joint,end,side,radial,i):
	anchor(kit,base)
	bole(kit[0],[base,joint,end],[.012,.006,.0017],4,false,2.)
	for s in [-1.,1.]:
		var split=base.lerp(joint,.614) if s<0. else joint
		var twig=split+radial*(.12+.119*cos(i))+Vector3.UP*.156+s*side*(.147+.071*sin(3.1*i))
		var tip=twig+radial*.133+side*s*.092+Vector3.UP*(.112+.088*cos(i))
		bole(kit[0],[split,twig,tip],[.0061,.0032,.00113],3,false,2.)
		var light=.612+.19*sin(i*3.41)
		spray(kit[1],twig,tip,side,.115,1.344*s,.028,light,true,.46)
		spray(kit[1],twig,tip-radial*.134+side*.102*s,radial,.136,-.45*s,.0,light+.12,false)
		spray(kit[1],split,twig+radial*.077,side,.122,.627*s,.024,light-.117,true)
