extends RefCounted

const EYES=["细长","微眯","自然","杏眼","圆眼"]
const EARS=["小巧","贴耳","自然","舒展","招风"]
const TATTOOS=["无","双环","潮汐","山脊","北星","船锚"]

# Both heads have the same seams. Match the atlas landmarks so all copies
# of a split corner move together, even when their normals differ.
static func add_keys(mesh:ArrayMesh):
	mesh.add_blend_shape("Eyes")
	mesh.add_blend_shape("Ears")

static func append_shapes(src:ArrayMesh,a:Array,shapes:Array,part:String,female:bool=false):
	var relative=src.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE
	if part in ["Face","Jacket","Shirt"]:
		var rest:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		_refine(a,rest,female,part=="Face")
		if not relative:
			for target in shapes:
				_refine(target,rest,female,part=="Face")
	var neutral=[]
	neutral.resize(Mesh.ARRAY_MAX)
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
		if a[channel]==null:continue
		neutral[channel]=a[channel]
		if relative:
			neutral[channel]=a[channel].duplicate()
			if channel==Mesh.ARRAY_TANGENT:neutral[channel].fill(0.)
			else:neutral[channel].fill(Vector3.ZERO)
	for key in ["Eyes","Ears"]:
		var shape=neutral.duplicate()
		if part=="Face":
			var points:PackedVector3Array=neutral[Mesh.ARRAY_VERTEX].duplicate()
			for i in points.size():
				var p:Vector3=a[Mesh.ARRAY_VERTEX][i]
				var uv:Vector2=a[Mesh.ARRAY_TEX_UV][i]*512.
				var shift=_socket(uv) if key=="Eyes" else _auricle(p)
				shift.x*=signf(p.x)
				points[i]+=shift*.001
			shape[Mesh.ARRAY_VERTEX]=points
		shapes.append(shape)

# The chin and the jacket's upper edge share positions across materials.
# Raise the two corners, then taper back into the neck on both surfaces.
# Each imported normalized shape stores absolute coordinates, so it needs
# the exact same corrections as the neutral mesh.
static func _refine(a:Array,rest:PackedVector3Array,female:bool,face:bool):
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX].duplicate()
	for i in points.size():
		var p=rest[i]
		var x=absf(p.x)
		if absf(p.y-1.5226)<.0006 and p.z>.02 and x<.001:
			# The centre of the old jacket projects below the new chin.
			# Fold the under-chin triangle back toward the throat.
			points[i]+=Vector3(0.,.013,-.026)
		elif absf(p.y-1.53967)<.0006 and p.z<-.03 and p.z>-.05 and x<.04:
			# This corner is shared by Face, Jacket and Shirt.
			points[i].y+=.016 if female else .011
		elif p.y>1.53 and p.y<1.54 and p.z>.01:
			if x<.001:
				points[i]+=Vector3(0.,.008,-.005) if female else Vector3(0.,.004,-.002)
			else:
				var corner=Vector3(-.009,.019,-.003) if female else Vector3(-.006,.013,-.002)
				corner.x*=signf(p.x)
				points[i]+=corner
		elif face and p.y>1.57 and p.y<1.59 and x>.05 and p.z>-.02:
			points[i].x-=signf(p.x)*(.004 if female else .002)
			points[i].y+=.003
		elif face and p.y>1.57 and p.y<1.59 and p.z>.026:
			points[i].z+=.002
		elif face and p.z>.055 and p.y<1.62:
			points[i].z-=.005 if female else .003
	a[Mesh.ARRAY_VERTEX]=points
	if not face:return
	# Weld only the lighting at the mirrored centre seam. Retain some
	# faceting at the temples and ears to match the low-poly silhouette.
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL].duplicate()
	var sums={}
	for i in points.size():
		var key=Vector3i((rest[i]*10000.).round())
		sums[key]=sums.get(key,Vector3.ZERO)+normals[i]
	for i in points.size():
		var p=rest[i]
		var key=Vector3i((p*10000.).round())
		var mean:Vector3=sums[key]
		if mean.length_squared()<.0001:continue
		var blend=lerpf(.27,.86 if female else .72,smoothstep(-.096,.012,p.z))
		if absf(p.x)<.001 and p.z>0.:blend=1.
		normals[i]=normals[i].lerp(mean.normalized(),blend).normalized()
	a[Mesh.ARRAY_NORMAL]=normals

# Offsets in millimetres. Inner canthus, outer canthus and supraorbital
# ridge surround the three triangles under each painted eyelid.
static func _socket(uv:Vector2)->Vector3:
	if uv.distance_to(Vector2(379.5,124.4))<.45:return Vector3(1.2,-2.8,1.6)
	if uv.distance_to(Vector2(378.1,115.6))<.45:return Vector3(-1.6,-2.4,2.)
	if uv.distance_to(Vector2(375.5,120.4))<.45:return Vector3(0.,3.5,2.2)
	return Vector3.ZERO

static func _auricle(p:Vector3)->Vector3:
	# The lobule has two different UVs. Use its common rest position.
	if absf(p.x)<.068 or p.z<-.115 or p.z>-.06 or p.y<1.60 or p.y>1.68:
		return Vector3.ZERO
	if p.z>-.085:
		return Vector3(2.,5.,4.) if p.y>1.64 else Vector3(1.,-4.,2.)
	if p.y<1.64:return Vector3(10.,-11.,0.)
	return Vector3(17.,12.,-3.) if p.z>-.103 else Vector3(4.,8.,-2.)

static func apply(body:MeshInstance3D,material:ShaderMaterial,style:Dictionary):
	var opening=(int(style.eyes)-2)*.5
	# Leave room for the back edge of the helix on the smallest ear.
	var spread=[-.43,-.22,0.,.5,1.][int(style.ears)]
	body.set_blend_shape_value(body.find_blend_shape_by_name("Eyes"),opening)
	body.set_blend_shape_value(body.find_blend_shape_by_name("Ears"),spread)
	material.set_shader_parameter("opening",opening)

# The weapon rigs use different bind poses and already occupy COLOR.rgb.
# Store the two transverse distances in UV2, and wrist distance in alpha.
# Interpolate in Cartesian space so no triangle straddles an angle seam.
static func mark_view(arrays:Array,romero:bool,joints:Dictionary,right_bones:Dictionary):
	var axes=[]
	for side in ["L","R"]:
		var prefix="Bip01 "+side+" " if romero else ("Left" if side=="L" else "Right")
		var hand=prefix+"Hand"
		var elbow=prefix+("ForeTwist" if romero else "ForeArm")
		if not joints.has(hand) or not joints.has(elbow):return
		var wrist:Vector3=joints[hand]
		var axis=wrist.direction_to(joints[elbow])
		var tangent=axis.cross(Vector3.UP).normalized()
		if side=="L":tangent=-tangent
		axes.append(Transform3D(Basis(Vector3.UP.slide(axis).normalized(),tangent,axis),wrist).affine_inverse())
	var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var stride=int(bones.size()/colors.size())
	var coords=PackedVector2Array()
	for i in colors.size():
		var v:Vector3=arrays[Mesh.ARRAY_VERTEX][i]
		# The Romero left wrist crosses the centre line. Use bone
		# ownership to prevent a seam on the bent arm.
		var right=right_bones.has(bones[i*stride])
		var local:Vector3=axes[int(right)]*v
		coords.append(Vector2(local.x,local.y))
		colors[i].a=clampf(.25+local.z,0.,1.)
	arrays[Mesh.ARRAY_TEX_UV2]=coords
	arrays[Mesh.ARRAY_COLOR]=colors

const FACE_SHADER="""shader_type spatial;
render_mode cull_disabled;
uniform bool mira;
uniform float opening=0.;
uniform vec3 complexion:source_color=vec3(1.);
uniform sampler2D atlas:source_color,filter_nearest_mipmap;

void fragment(){
	vec3 tex=texture(atlas,UV).rgb;
	vec2 xy=UV*512.;
	float v=length((xy-vec2(396.,128.))/vec2(19.,28.));
	if(v<1. && xy.x>385.0) {
		vec2 grain=floor(xy);
		vec3 clean=vec3(.53,.283,.19)*(.97+.022*cos(grain.y*4.+grain.x*2.)+.17*(1.-v));
		tex=mix(tex,clean,smoothstep(385.,390.,xy.x)*(mira?.97:.78));
		float t=abs(xy.y-126.6)/(mira?4.65:4.9);
		float line=xy.x-391.31+.30*t*t-.095*cos(t*6.);
		float depth=max(0.,1.-t*t);
		float width=(line<0.?.58-.16*cos(t*7.):.81)*depth;
		float lip=(1.-smoothstep(width-.18,width+.14,abs(line)))*(1.-smoothstep(.84,1.05,t));
		tex=mix(tex,line<0.?vec3(.28,.076,.061):vec3(.52,.17,.126),lip*(mira?.85:.68));
		tex=mix(tex,vec3(.092,.028,.022),(1.-smoothstep(.035,.19,abs(line)))*(1.-smoothstep(.82,1.08,t)));
	}
	// The face uses a sideways, mirrored 512 px atlas. Paint the lids
	// around the deformed eye socket. Keep the source brows and temples.
	vec2 eye=vec2(120.4-xy.y,xy.x-381.24);
	float aa=clamp(length(fwidth(eye))*.33,.075,1.);
	vec3 skin=tex*complexion;
	if(abs(eye.x)<5.4 && eye.y> -6.5 && eye.y<3.25){
		float x=eye.x/(2.91-.16*opening);
		float y=eye.y+(.19-.056*opening)*eye.x;
		float arch=max(0.,1.-x*x);
		float rise=(.98+.41*opening)*pow(arch,.75-.15*opening);
		float lid=max(-y-rise,y-.78*rise);
		float edge=max(lid,(abs(x)-1.)*2.7);
		float fade=(1.-smoothstep(3.7,5.35,abs(eye.x)))*(1.-smoothstep(2.5,4.24,abs(eye.y+1.6)));
		vec3 socket=vec3(.426,.225,.144)*(.8+.25*smoothstep(-1.7,1.7,y));
		skin=mix(skin,socket*complexion,fade*.78);
		float tail=abs(eye.x-.8);
		float brow=y+2.94-.08*tail*tail;
		float taper=(mira?.56:.71)*(1.-smoothstep(1.25,4.05,tail));
		float hair=(1.-smoothstep(taper-.16,taper+.14,abs(brow)))*(1.-smoothstep(3.45,4.35,tail));
		skin=mix(skin,vec3(.055,.026,.016)*complexion,hair*.85);
		float rim=1.-smoothstep(.0,aa+.22,edge-(y<0.?.32:.08));
		skin=mix(skin,vec3(.045,.021,.018)*complexion,rim);
		vec2 pupil=eye+vec2(.045,.14);
		float iris=length(pupil*vec2(.96,.91));
		vec3 pigment=mira?vec3(.055,.10,.092):vec3(.105,.061,.029);
		vec3 disc=mix(pigment,vec3(.011,.009,.008),smoothstep(.80,1.24,iris));
		disc=mix(vec3(.006,.005,.005),disc,smoothstep(.48,.76,iris));
		vec3 white=vec3(.44,.365,.30)*(.74+.26*smoothstep(-.8,.3,y));
		vec3 gaze=mix(disc,white,smoothstep(1.29-aa,1.29+aa,iris));
		gaze+=vec3(.37,.35,.31)*(1.-smoothstep(.09,.31+aa*.45,length(pupil+vec2(.39,.37))));
		skin=mix(skin,gaze,1.-smoothstep(-aa,aa,edge));
	}
	ALBEDO=skin;
	ROUGHNESS=.89;
}"""

const INK_SHADER="""
uniform int tattoo=0;
float ink_segment(vec2 p,vec2 a,vec2 b){
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}

// Coordinates in millimetres along and around the forearm. Two repeats
// put the same device on the inside and outside of each arm.
vec3 ink_pattern(vec3 skin,vec2 coord,float aa){
	float y=coord.y-119.;
	float x=coord.x;
	float d=100.;
	if(tattoo==1){
		d=min(abs(y+25.)-12.,abs(y-2.)-4.);
	}else if(tattoo==2){
		float wave=sin(x*.15)*6.5+sin(x*.3)*2.4;
		d=min(abs(y-wave)-4.8,abs(abs(y-wave)-15.)-2.5);
	}else if(tattoo==3){
		float crest=abs(x-4.)*1.22-24.;
		float peak=abs(abs(x)-25.)*.95-10.;
		d=min(abs(y+min(crest,peak))-4.,abs(y+24.)-3.);
		d=min(d,length(vec2(x+19.,y-20.))-7.);
	}else{
		vec2 p=vec2(abs(x),y);
		if(tattoo==4){
			vec2 q=abs(p);
			float crosshair=min(q.x+.23*q.y-10.,q.y+.30*q.x-9.);
			d=min(max(crosshair,6.-length(q)),abs(length(q)-23.)-2.4);
			d=min(d,length(q-vec2(22.,24.))-3.1);
		}else if(tattoo==5){
			d=abs(length(p-vec2(0.,32.))-7.)-3.;
			d=min(d,ink_segment(p,vec2(0.,-30.),vec2(0.,25.))-3.5);
			d=min(d,ink_segment(p,vec2(0.,12.),vec2(16.,12.))-3.);
			d=min(d,ink_segment(p,vec2(0.,-31.),vec2(22.,-18.))-3.5);
			d=min(d,ink_segment(p,vec2(22.,-18.),vec2(25.,-7.))-3.5);
			d=min(d,ink_segment(p,vec2(25.,-7.),vec2(16.,-11.))-2.8);
		}
	}
	vec3 ink=vec3(.009,.017,.020)+skin*.068;
	return mix(skin,ink,.93*(1.-smoothstep(-aa,aa,d)));
}

vec3 sleeve_ink(vec3 skin,vec2 around,float along){
	// Exclude fingers and the folded upper sleeve of the shotgun rig.
	if(along<.054 || along>.18 || length(around)>.092)return skin;
	float angle=atan(around.y,around.x);
	float x=(fract((angle-.88)/PI+.5)-.5)*125.6637;
	float aa=clamp(length(fwidth(vec3(around,along)))*320.,.65,3.5);
	return ink_pattern(skin,vec2(x,along*1000.),aa);
}

vec3 arm_ink(vec3 skin,vec3 encoded){
	vec3 v=encoded*vec3(1.,2.,1.)-vec3(.539898,1.118635,.459797);
	float along=dot(v,vec3(-.683,.583,-.374));
	vec2 around=vec2(dot(v,vec3(.649,.761,0.)),dot(v,vec3(-.284,.243,.927)));
	return sleeve_ink(skin,around,along);
}
"""
