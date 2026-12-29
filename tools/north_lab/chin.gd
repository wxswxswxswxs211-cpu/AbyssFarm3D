extends MeshInstance3D
# Stubble lives in the skin material. Rooted ribbons cover only the outer
# fibres of a longer beard. Their scalp is the current portrait's chin.
const Head=preload("res://visage.gd")
const Hair=preload("res://hair_styles.gd")
static var coverage:ImageTexture
static var groom:Shader
static var sockets={}
var dye_index=-1
var last=Vector4i(-1,-1,-1,-1)
var rest:Vector3
var root_count=0
var min_height=2.
var max_reach=.0

static func atlas():
	if coverage==null:
		var lines=Image.load_from_file("res://finishes/whiskers.png")
		lines.generate_mipmaps()
		coverage=ImageTexture.create_from_image(lines)
	return coverage

func fit(origin:Vector3):
	rest=origin
	if groom==null:
		groom=Shader.new()
		groom.code=FileAccess.get_file_as_string("res://whiskers.gdshader")
	var yarn=ShaderMaterial.new()
	yarn.shader=groom
	yarn.set_shader_parameter("tufts",atlas())
	material_override=yarn
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end=13.5

# Inputs are the unchanged facial landmarks (millimetres). Preserve the
# vermilion border, philtrum, nostril openings, ears and throat.
static func roots(v:Vector3):
	var x=absf(v.x)
	var y=v.y
	var z=v.z
	var edge=1532.+.55*maxf(0.,13.-z)+.24*maxf(0.,x-20.)
	var jaw=smoothstep(edge,edge+10.,y)*smoothstep(-57.,-17.,z)
	var side=smoothstep(24.,64.,x)
	var rim=1573.+34.*side+15.*(1.-smoothstep(-43.,-15.,z))
	var cheek=smoothstep(14.,28.,x)*(1.-smoothstep(rim-13.,rim+6.,y))
	var lip=smoothstep(1559.,1569.,y)
	var chin=(1.-smoothstep(12.,35.,x))*(1.-lip)
	var bed=maxf(chin,cheek)*jaw*smoothstep(.83,1.28,Vector2(x/23.,(y-1578.)/13.).length())
	var moustache=smoothstep(1582.,1587.,y)*(1.-smoothstep(1590.,1596.,y))
	moustache*=(.42+.58*smoothstep(.0,4.,x))*(1.-smoothstep(17.,27.,x))*smoothstep(20.,35.,z)
	return maxf(bed,moustache)

# Deterministic, area-weighted barycentric roots. The same roots follow
# jaw morphs, and cutting and regrowing never causes a new random pattern.
static func pattern(family:int):
	if sockets.has(family):return sockets[family]
	var scalp=Head.fetch(false,family).head
	var source:PackedVector3Array=scalp.a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=scalp.a[Mesh.ARRAY_NORMAL]
	var altered:PackedVector3Array=scalp.poses[0][Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=scalp.a[Mesh.ARRAY_INDEX]
	var separate=altered[0].length()<.3
	var random=RandomNumberGenerator.new()
	random.seed=175311+family
	var out=[]
	for i in range(0,ids.size(),3):
		var a=ids[i];var b=ids[i+1];var c=ids[i+2]
		var at=source[a]
		if at.y>1.638 or at.y<1.507 or at.z<-.07:continue
		var along=source[b]-at;var down=source[c]-at
		var area=.5*along.cross(down).length()*1000000.
		var count=floori(area*.074+random.randf())
		for j in count:
			var u=sqrt(random.randf())
			var w=random.randf()*u
			var v=u-w
			var p=at+along*v+down*w
			var density=roots(p*1000.)
			if density<=.001 or random.randf()>sqrt(density):continue
			var n=(normals[a]*(1.-u)+normals[b]*v+normals[c]*w).normalized()
			if n.z<-.45 or n.y>.66:continue
			var change=altered[a]*(1.-u)+altered[b]*v+altered[c]*w
			if not separate:change-=p
			out.append([p,n,change,density])
	sockets[family]=out
	return out

func renew(cut:int,age:float,chin:float,family:int,style:int,dye:int=0):
	var wear=clampi(floori(age/14580.),0,17)
	var growth=wear+[0,3,11,23][cut]
	var key=Vector4i(cut,wear,roundi(chin*4.),family)
	if dye_index!=style*10+dye:
		dye_index=style*10+dye
		material_override.set_shader_parameter("pigment",Hair.tone(style,dye))
	if key==last:return
	last=key
	root_count=0
	min_height=2.
	max_reach=.0
	if growth<10:
		mesh=null
		return
	var length=clampf(.0051+.00118*(growth-10),.005,.034)
	var strands=SurfaceTool.new()
	strands.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rnd=RandomNumberGenerator.new()
	rnd.seed=504331
	var distant=PackedInt32Array()
	for e in pattern(family):
		var start:Vector3=e[0]+e[2]*chin
		var normal:Vector3=e[1]
		var fill:float=e[3]
		var front=1.-smoothstep(.014,.061,absf(start.x))
		var centre=1.-smoothstep(1.55,1.581,start.y)
		var moustache=start.y>1.579 and absf(start.x)<.025
		var side=signf(start.x)
		var nudge=rnd.randf_range(-.137,.137)
		var amount=lerpf(.48,1.,centre)*(.59+.41*front)
		var size=length*amount*(.75+.25*front)
		var flow=Vector3(-side*.14+nudge,-1.,.144+.04*front)
		if moustache:
			flow=Vector3(side*.81+nudge,-1.,.14)
			size=minf(.004,length*.34)
		elif start.y<1.549 and start.z<.01:
			flow=Vector3(-side*.18+nudge,-.73,.76)
		var span=flow-normal*flow.dot(normal)
		var arc=span.normalized()+normal*.205
		var tangent=arc.cross(normal).normalized()
		if tangent.length_squared()<.5:continue
		var width=rnd.randf_range(.00158,.00295)*(.72+.28*fill)*(.67+.33*centre)
		var band=rnd.randi_range(0,63)
		var pigment=rnd.randf_range(.54,1.31)
		var length_=size*rnd.randf_range(.62,1.16)*(.66+.34*fill)
		var lift=normal*rnd.randf_range(.00012,.00056)
		var end=flow.normalized()*.61+arc.normalized()*.39
		if end.dot(normal)<.095:end+=normal*(.095-end.dot(normal))
		var tip=start+end.normalized()*length_+lift
		var mid=start+arc.normalized()*length_*.45+lift
		min_height=minf(min_height,tip.y)
		max_reach=maxf(max_reach,start.distance_to(tip))
		var base=root_count*6
		var shade=Color(pigment*.7,fill,front,.045 if moustache else .43+.57*centre)
		for row in 3:
			var pivot:Vector3=[start+normal*.00007,mid,tip][row]
			var extent=tangent*width*[.89,1.,.72][row]
			var direction=normal.lerp(Vector3(.18*side,-.512,.82),row*.14)
			for col in 2:
				var offset=-1. if col==0 else 1.
				strands.set_normal((direction+offset*tangent*.068).normalized())
				strands.set_color(shade)
				var tile=Vector2(band%8,band/8)
				strands.set_uv((tile+Vector2(.5+offset*.493,.014+.486*row))*.125)
				strands.add_vertex(pivot+extent*offset-rest)
		for idx in [0,1,2,2,1,3,2,3,4,4,3,5]:strands.add_index(base+idx)
		if root_count%2==0:
			for idx in [0,1,4,4,1,5]:distant.append(base+idx)
		root_count+=1
	if root_count==0:
		mesh=null
		return
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,strands.commit_to_arrays(),[],{.00146:distant})
	mesh=result
