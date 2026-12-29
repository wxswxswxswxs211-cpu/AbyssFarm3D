extends RefCounted
# Crops are assembled in metres. Each two-row cup has an interior disk, a
# wavy rim and a tilted axis. The curved panicles hang from real leaf sheaths.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
enum Part { BLADES, PANICLE, LOW, SHOOT, HEAD, RICE_OUTLINE, HERB_OUTLINE, SHEATH, LANCE }
const CUSTOM=Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
var anchor=PackedFloat32Array()
var brush:ShaderMaterial
var points=PackedVector3Array()
var normals=PackedVector3Array()
var uv=PackedVector2Array()
var tag=PackedVector2Array()
var near_=PackedInt32Array()
var mid_=PackedInt32Array()
var far_=false

func prepare(book):
	brush=ShaderMaterial.new()
	brush.shader=Shader.new()
	brush.shader.code=FileAccess.get_file_as_string("res://farm_canopy.gdshader")
	book.load_pair("harvest")
	book.load_pair("sward")
	brush.set_shader_parameter("print",book.pigments.harvest)
	brush.set_shader_parameter("ribs",book.grain.harvest)
	brush.set_shader_parameter("flags",book.pigments.sward)
	brush.set_shader_parameter("sides",book.grain.sward)

func add(p,normal,u,v,k,seed,hinge=Vector3.ZERO):
	anchor.append(hinge.x);anchor.append(hinge.y);anchor.append(hinge.z)
	points.append(p)
	normals.append(normal)
	uv.append(Vector2(u,v))
	tag.append(Vector2(float(k),seed))

func face(a,b,c,simple=true):
	near_.append(a);near_.append(b);near_.append(c)
	if simple:
		mid_.append(a);mid_.append(b);mid_.append(c)

func strip(root,tip,bend,rad,side,k,seed,steps=3):
	var first=points.size()
	var under=k==Part.SHOOT or k==Part.SHEATH
	var upper=k==Part.PANICLE
	for r in steps+1:
		var t=float(r)/steps
		var at=root.lerp(tip,t)+bend*4.*t*(1.-t)
		var direction=side.rotated(Y,(seed-.5)*t*.627 if not under else 0.)
		var w=rad*(1. if under or upper else .563+.598*sqrt(t))
		for s in 2:
			add(at+direction*w*(s*2.-1.),direction,s,1.-t,k,seed,root if upper else Vector3.ZERO)
		if r==0:continue
		var i=first+r*2
		face(i-2,i,i-1,steps==1);face(i-1,i,i+1,steps==1)
	if steps>1:
		var last=first+2*steps
		mid_.append_array(PackedInt32Array([first,last,first+1,first+1,last,last+1]))

func paddy():
	for j in (5 if far_ else 4):
		var dir=X.rotated(Y,.344+j*2.39996)
		var side=dir.cross(Y)
		var start=dir*(.137 if not far_ else .375)-Y*.067
		var end=start+Y*(.89+.091*cos(j*3.756))+dir*.152
		if far_:
			strip(start,end,Y*.034,.652,side,Part.RICE_OUTLINE,.147+.195*j,1)
			continue
		strip(start,end,dir*(-.076)+Y*.041,.337,side,Part.BLADES,.176+.219*j)
	if far_:return
	for j in 3:
		var dir=X.rotated(Y,2.379*j+.611)
		var foot=dir*(.077+.024*j)
		var node=foot+dir*.074+Y*(.736+.032*cos(j*5.))
		var tip=node+dir*(.109+.068*sin(j*3.773))+Y*(.292+.068*cos(j*4.86))
		# Stem in the shaded interior. Both views share exactly one heel.
		strip(foot,node,dir*(-.051),.0042,dir,Part.SHEATH,.671,2)
		for k in 2:
			var edge=dir.rotated(Y,1.48*k+.736)
			strip(node-Y*.071,tip,dir*(-.073),.093,edge,Part.PANICLE,float(j%2),2)
	for j in 7:
		var ray=X.rotated(Y,2.391*j)
		var side=ray.cross(Y)
		var at=ray*.067
		var knee=at+ray*.107+Y*(.594+.107*sin(j*1.611))
		var tip=knee+ray*.207+Y*(.127+.176*cos(j*1.714))
		var idx=points.size()
		for x in [[at-side*.0065,.0,1.],[at+side*.0065,1.,1.],[knee-side*.009,.0,.4],[knee+side*.009,1.,.4],[tip,.5,.0]]:
			add(x[0],side,x[1],x[2],Part.SHEATH,.682)
		face(idx,idx+2,idx+1,false)
		face(idx+1,idx+2,idx+3,false)
		face(idx+2,idx+4,idx+3,false)

func cup(bud,axis,side,k,radius,variant):
	var first=points.size()
	var normal=(Y+axis*(.182 if k==0 else -.445)+side*.218).normalized()
	var along=side.cross(normal).normalized()
	var rim=along.cross(normal).normalized()
	add(bud,normal,.5,.5,Part.HEAD,variant,bud)
	for band in 2:
		for j in 10:
			var a=float(j)*TAU/10.
			var span=Vector2(cos(a),sin(a))*(.237 if band==0 else .536)
			var curve=sin(3.*a+1.775*k)+.427*cos(5.*a)
			var rise=(.119+.049*curve if band==0 else .384+.148*curve)
			var point=bud+2.*radius*(along*span.x+rim*span.y)+normal*radius*rise
			var n=(normal-(along*cos(a)+rim*sin(a))*(.167+.243*band)).normalized()
			add(point,n,.5+span.x,.5+span.y,Part.HEAD,variant,bud)
	for j in 10:
		var i=first+1+j
		var next=first+1+(j+1)%10
		face(first,i,next,false)
		face(i,i+10,next,false)
		face(next,i+10,next+10,false)
		mid_.append_array(PackedInt32Array([first,i+10,next+10]))

func rosette(foot,tip,along,rim,variant,j):
	# Pointed lanceolate blade. The central ridge twists outward, with
	# slightly unequal shoulders on the opening and shaded sides.
	var idx=points.size()
	var angle=.173*cos(2.635*j+variant)
	var bow=Y*(.059-.007*j)+rim*angle*.078
	var across=.018-.00174*j
	var facing=Vector3.UP-along*.253
	add(foot,facing.normalized(),.5,.0,Part.LANCE,variant)
	for t in [.31,.683]:
		var side=rim.rotated(along,angle+t*.357)
		var normal=(facing+along*(t-.418)*1.07).normalized()
		var joint=foot.lerp(tip,t)+4.*t*(1.-t)*bow
		for sign_ in [-1.,.0,1.]:
			var size=across*(1.-.217*t+sign_*.097)
			var p=joint+side*sign_*size-normal*.0052*abs(sign_)
			add(p,(normal+side*sign_*.31).normalized(),.5+.5*sign_,t,Part.LANCE,variant)
	add(tip,(Y+along*.117).normalized(),.5,1.,Part.LANCE,variant)
	for e in [1,2]:
		face(idx,idx+e,idx+e+1,false)
		face(idx+e,idx+e+3,idx+e+1,false)
		face(idx+e+1,idx+e+3,idx+e+4,false)
		face(idx+e+3,idx+7,idx+e+4,false)
	mid_.append_array(PackedInt32Array([idx,idx+1,idx+3,idx+1,idx+7,idx+3]))

func flowers():
	for j in (4 if far_ else 3):
		var dir=X.rotated(Y,-.82+j*2.39996)
		var start=dir*(.139 if not far_ else .396)-Y*.036
		var end=start+dir*.135+Y*(.347+.092*sin(j*4.32) if not far_ else .748+.124*sin(j*4.32))
		if far_:strip(start,end,Y*.0,.621,dir.cross(Y),Part.HERB_OUTLINE,.101+.224*j,1)
		else:strip(start,end,Y*.038,.33,dir.cross(Y),Part.LOW,.16+.313*j)
	if far_:return
	for k in 2:
		var dir=X.rotated(Y,3.07*k)
		var side=dir.cross(Y)
		var start=dir*.044-Y*.034
		var bud=dir*(.208-.067*k)+Y*(.59+.164*k)
		var bend=dir*(-.046)+side*(.033-.057*k)
		var variant=.116 if k==0 else .73
		for edge in [side,dir]:strip(start,bud,bend,.00276,edge,Part.SHOOT,variant,3)
		for j in 4:
			var angle=dir.rotated(Y,j*2.44)
			var rim=angle.cross(Y)
			var f=.16+j*.174
			var foot=start.lerp(bud,f)+4.*f*(1.-f)*bend
			var tip=foot+angle*(.164-.017*j)+Y*(.042+.015*j)
			rosette(foot,tip,angle,rim,variant,j)
		cup(bud,dir,side,k,.071 if k==0 else .056,variant)

func mesh(rice:bool,reduced:bool):
	points.clear();normals.clear();tag.clear();uv.clear()
	near_.clear();mid_.clear();anchor.clear()
	far_=reduced
	if rice:paddy()
	else:flowers()
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_TEX_UV2]=tag
	data[Mesh.ARRAY_CUSTOM0]=anchor
	data[Mesh.ARRAY_INDEX]=near_
	var view=ArrayMesh.new()
	var levels={} if reduced else {.013:mid_}
	view.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],levels,CUSTOM)
	view.surface_set_material(0,brush)
	view.set_meta("medium",mid_.size()/3)
	return view
