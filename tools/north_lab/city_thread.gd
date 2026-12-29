extends RefCounted
# Adult residents retain their wardrobe when a chase crosses the district.
# The rack and the worn mesh use the same immutable selection.
const Mirth=preload("res://fever_mirth.gd")
const DAILY=8
const LOOKS=[
	["斜襟机车皮衣","百褶裙与黑丝袜","cityzip",0,"292a31","3d3137","151316",2],
	["象牙白罗纹衫","格纹裙与酒红袜","cityrib",1,"e6d5b8","7d3843","462630",9],
	["蓝灰飞行夹克","牛仔短裤与菱格袜","citybomber",3,"516376","435269","22232b",6],
	["莓红赛道夹克","拉链裙与点纹袜","cityzip",2,"833335","302931","211b21",4],
	["海军条纹短衫","百褶裙与竖纹袜","cityrib",0,"d4c5a8","343749","3a3840",3],
	["苔绿绗缝夹克","斜裹裙与灰丝袜","citybomber",1,"586451","776550","49434a",8],
	["靛青翻领外套","皮裙与后缝丝袜","cityzip",2,"354d65","492e25","221c1d",7],
	["烟紫针织衫","灯芯绒短裤与麻花袜","cityrib",3,"987184","392f38","706358",5],
	["酒红缎领礼服","金边礼服长裤","outer",3,"763448","2a2831","221215",5],
	["午夜蓝丝绒短外套","菱纹舞裙与后缝袜","cityzip",0,"233357","41344a","2a1922",3]
]
const SALON=["221c1c","583526","302222","735139","54342a","332c28","6b4932","36252a","976644","734331","433028","291e19"]
const LANDMARKS={
	"port_flat":0,"west_avenue_0_1":1,"cedar_road":2,"west_lane_0_4":3,
	"watch_parade":4,"west_avenue_4_4":5,"west_avenue_3_9":6,"quay_watch":7
}

static func style(id:String,k:int,job:int)->int:
	if job!=0 or id.is_empty() or k not in [0,1,3]:return -1
	if id in Mirth.COSTUMES:return Mirth.COSTUMES[id]
	if id in LANDMARKS:return LANDMARKS[id]
	if id.begins_with("west_avenue_") or id.begins_with("west_lane_"):
		var n=int(id.get_slice("_",2))
		var j=int(id.get_slice("_",3))
		if k==0 and (n*5+j)%3!=0:return -1
		if k==3 and (n+j)%4==1:return -1
		return (j*3+n*5+(4 if "lane" in id else 0))%DAILY
	if id in ["watch_stairs","watch_yard","west_slope_7","stop","west","cedar_gate","1","yard","west_column"]:
		return hash("market-street/"+id)%DAILY
	return -1

static func dye(id:String,which:int):
	var palette=LOOKS[which]
	var n=hash("weft/"+id)
	return Color(palette[4]).darkened(float((n>>5)%13)*.011).lerp(Color(palette[5]),float(n%5)*.029)

static func bind(mat:ShaderMaterial,which:int):
	mat.set_shader_parameter("avenue",which)
	if which<0:return
	mat.set_shader_parameter("shell_dye",Color(LOOKS[which][5]))
	mat.set_shader_parameter("hose_dye",Color(LOOKS[which][6]))


# Move only a dangling arm that is intersecting the garment. Work relative
# to the pelvis so banking on a slope or bending to strike does not drag a
# hand away from an attack target. All lengths come from the rig in metres.
static func clear_wrists(sk:Skeleton3D,which:int):
	if which<0:return
	var panel=LOOKS[which][3]
	if panel==3:return
	var pelvis=sk.find_bone("pelvis")
	var frame=sk.get_bone_global_pose(pelvis)*sk.get_bone_global_rest(pelvis).affine_inverse()
	var margin=[.259,.248,.226][panel]
	for suffix in ["_l","_r"]:
		var joint=sk.find_bone("upperarm"+suffix)
		var upper=sk.get_bone_global_pose(joint)
		var wrist=sk.get_bone_global_pose(sk.find_bone("hand"+suffix)).origin
		var point=wrist.lerp(sk.get_bone_global_pose(sk.find_bone("ring_01"+suffix)).origin,1.07)
		var q=frame.affine_inverse()*point
		if q.y<.566 or q.y>1.13 or absf(q.z+.05)>.242 or absf(q.x)>.333:continue
		var rad_x=lerpf(margin,.184,smoothstep(.699,.997,q.y))+.055
		var rad_z=.225-.079*smoothstep(.807,1.035,q.y)
		var dz=absf(q.z+.05)/rad_z
		var free=rad_x*pow(maxf(.0,1.-pow(dz,2.55)),1./2.55)
		var step=clampf(free-absf(q.x),.0,.127)
		step*=smoothstep(.566,.687,q.y)*(1.-smoothstep(.984,1.13,q.y))
		if step<.00015:continue
		var current=point-upper.origin
		var target=current+frame.basis.x*step*(1. if suffix=="_l" else -1.)
		upper.basis=Basis(Quaternion(current.normalized(),target.normalized()))*upper.basis
		sk.set_bone_global_pose(joint,upper)


# Aim for the same silhouette on both adult player rigs. Offset the
# garment and its absolute morphs together so changes to the face or the
# figure can't move it back into the waistband.
static func tailor(piece,design:int,is_female:bool):
	var a=piece[0]
	var p=a[Mesh.ARRAY_VERTEX]
	var delta=PackedVector3Array()
	delta.resize(p.size())
	for i in p.size():
		var v=p[i]
		var w=(1.-smoothstep(.965,1.16,v.y))*(1.-smoothstep(.211,.255,absf(v.x)))
		if w<.0001:continue
		var rx=.178 if is_female else .188
		var depth=.123 if is_female else .132
		var radius=maxf(.001,pow(pow(absf(v.x)/rx,2.46)+pow(absf(v.z+.059)/depth,2.46),1./2.46))
		var rim=[.997,.976,.977][design]
		var top=rim+.104*pow(clampf((v.y-.864)/.244,.0,1.),2.)
		if design==0:top+=.009*sin(v.x*14.)
		var ease=clampf([1.061,1.068,1.084][design]/radius,.809,1.177)
		var q=v+Vector3(v.x*(ease-1.),top-v.y,(v.z+.059)*(ease-1.))*w
		if design==2:
			var drape=.086*exp(-pow((q.y-1.086)/.064,2.))
			q.z+=(v.z+.061)*drape
			q.x+=v.x*drape
		delta[i]=q-v
		p[i]=q
	a[Mesh.ARRAY_VERTEX]=p
	for shape in piece[1]:
		var pts=shape[Mesh.ARRAY_VERTEX]
		if not pts or pts.size()!=p.size():continue
		for i in pts.size():pts[i]+=delta[i]
		shape[Mesh.ARRAY_VERTEX]=pts

static func cut(which:int):
	return ["cityzip","cityrib","citybomber"].find(LOOKS[which][2]) if which>=0 else -1


# The full trousers must reappear after the skirt is removed. Only recess
# the hidden lining, preserving the knee and the visible stocking band.
static func recess(a):
	var p=a[Mesh.ARRAY_VERTEX]
	var c=a[Mesh.ARRAY_COLOR]
	for j in p.size():
		if p[j].y<=.747 or roundi(63.*c[j].r)!=12:continue
		var w=smoothstep(.747,.969,p[j].y)
		p[j].x-=p[j].x*.167*w
		p[j].z-=(p[j].z+.055)*.267*w
	a[Mesh.ARRAY_VERTEX]=p

static func lining(book,src):
	if not book.has("linings"):book.linings={}
	if not src in book.linings:
		var mesh=ArrayMesh.new()
		var a=src.surface_get_arrays(0)
		recess(a)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.resource_name=src.resource_name+"_lined"
		book.linings[src]=mesh
	return book.linings[src]

static func mount_lower(out:ArrayMesh,index:int,mat,shape:ArrayMesh):
	# Recode the rest-space data for the survivor shader instead of hiding
	# a second trouser leg. This also feeds the first-person lower-body view.
	var a=shape.surface_get_arrays(0)
	if not shape.resource_name.ends_with("citylegs30"):recess(a)
	var cols=PackedColorArray()
	for i in a[Mesh.ARRAY_VERTEX].size():
		var p=a[Mesh.ARRAY_VERTEX][i]
		var section=roundi(63.*a[Mesh.ARRAY_COLOR][i].r)
		cols.append(Color(absf(p.x),.5*p.y,p.z+.5,1. if section==18 else .0))
	a[Mesh.ARRAY_COLOR]=cols
	var neutral=[]
	neutral.resize(Mesh.ARRAY_MAX)
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
		neutral[channel]=a[channel]
	var shapes=[]
	for i in out.get_blend_shape_count():shapes.append(neutral)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,shapes)
	out.surface_set_material(index,mat)
