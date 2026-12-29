extends RefCounted
# Three pruned fruit-tree forms shared by the farm and the street garden.
# Radius and centre at each bend also define the squirrel's climb.
const Stand=preload("res://grove_forms.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
var near_parts={}
var far_parts={}
var paths=[]
var aisles=[]
var leaf
var bark
var last_phase=-1.
var last=Vector4(-1.,.0,.0,.0)

func prepare(zone):
	if leaf:return
	zone.woods.setup(zone.materials)
	bark=zone.woods.paints.furrow
	leaf=ShaderMaterial.new()
	leaf.shader=Stand.shader("pome_leaf")
	zone.materials.load_pair("pome")
	leaf.set_shader_parameter("sheet",zone.materials.pigments.pome)
	leaf.set_shader_parameter("lamina",zone.materials.grain.pome)
	for idx in 3:
		var mid=Vector3(.068*idx-.074,1.146,-.049)
		var fork=mid+Vector3(.097,.687,.089*idx)
		paths.append([-Y*.108,Y*.096,mid*.477,mid,fork,fork+Vector3(-.153,.69,-.138)])
		form(idx,true)
		form(idx,false)

func weather(s):
	var climate=Vector4(s.season,s.snow_depth,s.wetness,s.overcast)
	var stage=Stand.growth(s)
	if climate==last and last_phase==stage:return
	last_phase=stage
	leaf.set_shader_parameter("growth",stage)
	last=climate
	leaf.set_shader_parameter("climate",climate)

const RADII=[.261,.184,.143,.121,.091,.047]
func surface(idx,world,turn,size):
	var points=paths[idx]
	var profile=[]
	for j in points.size():
		var v=points[j].rotated(Y,turn)*size+world
		profile.append(Vector4(v.x,v.y,v.z,RADII[j]*size))
	return {"rings":profile,"side":aisles[idx].rotated(Y,turn)}

# Find a gap between low branches once for each growth habit. Reuse
# this direction in local coordinates on every rotated orchard tree.
func clear_side(path,rays):
	var best=.0
	var facing=X
	for i in 48:
		var d=X.rotated(Y,i*TAU/48.)
		var clearance=1.
		for line in rays:
			for j in range(1,8):
				var a=line[0].lerp(line[1],j/7.)
				if a.y>2.227:continue
				var k=4 if a.y<=path[4].y else 5
				var f=clampf(inverse_lerp(path[k-1].y,path[k].y,a.y),.0,1.)
				var point=path[k-1].lerp(path[k],f)+d*(.087+lerpf(RADII[k-1],RADII[k],f))
				clearance=minf(clearance,(point-a).slide(Y).length())
		if clearance>best:
			best=clearance
			facing=d
	return facing

func form(idx,detail):
	var p=paths[idx]
	var rays=[]
	var bark_mesh=Stand.start()
	var sprays=Stand.start()
	var rng=RandomNumberGenerator.new()
	rng.seed=49373+idx*5367
	if detail:
		Stand.bole(bark_mesh,p,RADII,8,true)
		for k in 4:
			var out=X.rotated(Y,k*1.57+idx)
			Stand.bole(bark_mesh,[p[2]*.617,out*.391-Y*.024],[.086,.045],3)
	else:Stand.bole(bark_mesh,[p[0],p[3],p[5]],[.196,.116,.036],4)
	for i in 9:
		var twist=2.399*i+idx*.761+rng.randf_range(-.21,.21)
		var axis=X.rotated(Y,twist)
		var side=axis.cross(Y)
		var h=i/8.
		var root=p[3].lerp(p[4],.08+1.44*h) if i<6 else p[4].lerp(p[5],(i-6)*.47)
		var lift=rng.randf_range(.419,.724)
		var reach=(1.-.176*h)*(.966-.086*idx)
		var first=root+Y*lift+axis*reach*rng.randf_range(.475,.779)
		var second=first+(axis*.611+side*rng.randf_range(-.41,.41))*reach+Y*(.157+idx*.064)
		var top=second+axis*.326*reach+Y*(.334+.376*h+.053*idx)
		if i==8:
			first=p[5]+Y*.44
			second=first+axis*.287+Y*.443
			top=second+axis*.313+Y*(.43+.237*idx)
		if detail:
			rays.append([root,first]);rays.append([first,second])
			Stand.bole(bark_mesh,[root,first,second,top],[.074-.019*h,.043,.027,.009],4)
		else:
			Stand.bole(bark_mesh,[root,top],[.073,.016],3)
		var w=.36-.067*h+.022*cos(float(i))
		var shade=.614+.29*h+.104*cos(i*2.14)
		for j in [-1.,1.]:
			var start=first.lerp(second,.62+.224*j) if detail else root.lerp(top,.69)
			var outer=start+side*(j*.615)+axis*(.366*reach)+Y*(.509+.192*sin(twist+j))
			if detail:
				var crook=start.lerp(outer,.536)+Y*.134
				Stand.bole(bark_mesh,[start,crook,outer],[.031,.022,.006],3)
				Stand.spray(sprays,start,outer,axis,w*.949,j*1.1,.147,shade*.752,true)
				Stand.spray(sprays,crook,crook+axis*.31+side*.296*j+Y*.317,side,w,j*.62,.02,shade,false)
				Stand.spray(sprays,outer,outer+side*(j*.421)+axis*.344-Y*.374,axis,w*1.17,j*.81,.113,shade,true)
				Stand.spray(sprays,outer,outer+side*(j*.181)+axis*.112+Y*.594,side,w*1.19,j*.719,.028,shade+.067,true)
				Stand.spray(sprays,outer,outer-axis*.413+Y*.225,side,w*.94,.734*j,.0,shade,false)
			else:
				var end=outer+Y*.278+axis*.314
				Stand.spray(sprays,start,end,axis,.614,j*1.056,.0,shade,false)
				Stand.spray(sprays,start,end-Y*.534+side*j*.219,side,.558,.423*j,.0,shade*.831,false)
			Stand.spray(sprays,top,top+axis*.347+side*(j*.456)+Y*.162,side,w*1.32,j*1.051,.096,shade+.081,detail)
		Stand.spray(sprays,top,top+axis*.233+Y*.642,side,w*1.21,.452,.031,shade+.124,detail)
		if detail:Stand.spray(sprays,second,top+side*.213,side,w*1.22,.083,.024,shade,true)
	if detail:aisles.append(clear_side(p,rays))
	bark_mesh.index()
	sprays.index()
	bark_mesh.set_material(bark)
	sprays.set_material(leaf)
	var bank=near_parts if detail else far_parts
	bank["limb"+str(idx)]=bark_mesh.commit()
	bank["crown"+str(idx)]=sprays.commit()

# Keep the last stalk in physical contact with each harvestable prop.
func spur(owner,origin,tip,perch,base):
	var wood=Stand.start()
	var sprig=Stand.start()
	var elbow=(base+perch)*.5+Vector3(.021,.093,-.037)
	var nail=tip+Y*.122
	var stem=perch-Y*.026
	var across=(stem-base).cross(Y).normalized()
	var angle=across.cross(Y)
	Stand.bole(wood,[base,elbow,stem,nail,tip+Y*.023],[.059,.042,.026,.012,.005],5)
	var fork=stem+Y*.242-across*.156-angle*.061
	Stand.bole(wood,[elbow,fork],[.022,.007],4)
	Stand.spray(sprig,fork,fork-across*.391+Y*.179,angle,.186,.486,.036,.929,true)
	Stand.spray(sprig,fork,fork-angle*.321+Y*.181,across,.201,-.416,.026,.883,true)
	wood.set_material(bark)
	sprig.set_material(leaf)
	for m in [wood,sprig]:
		m.index()
		var draw=MeshInstance3D.new()
		draw.mesh=m.commit()
		owner.add_child(draw)
		draw.position=origin
		draw.visibility_range_end=148.
		if m==wood:draw.set_instance_shader_parameter("trained_tree",1.)
