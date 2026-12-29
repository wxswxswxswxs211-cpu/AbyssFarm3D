extends RefCounted

const EYES=["细长","微眯","自然","杏眼","圆眼"]
const EARS=["小巧","贴耳","自然","舒展","招风"]
const TATTOOS=["无","双环","潮汐","山脊","北星","船锚"]

# Geometry for all five fitted face channels lives on the new head itself.
# Keep matching neutral channels on the sleeves and garment surfaces.
static func add_keys(mesh:ArrayMesh):
	mesh.add_blend_shape("Eyes")
	mesh.add_blend_shape("Ears")

static func append_shapes(src:ArrayMesh,a:Array,shapes:Array,part:String,female:bool=false):
	var relative=src.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE
	if part in ["Jacket","Shirt"]:
		var rest:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		_collar(a,rest,female)
		if not relative:
			for target in shapes:_collar(target,rest,female)
	var neutral=[]
	neutral.resize(Mesh.ARRAY_MAX)
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
		if a[channel]==null:continue
		neutral[channel]=a[channel]
		if relative:
			neutral[channel]=a[channel].duplicate()
			if channel==Mesh.ARRAY_TANGENT:neutral[channel].fill(0.)
			else:neutral[channel].fill(Vector3.ZERO)
	for i in 2:shapes.append(neutral.duplicate())

# Legacy triangles reached all the way to the previous jaw. Fold them
# inside the new neck, matching across the collar and its summer morph.
static func _collar(a:Array,rest:PackedVector3Array,female:bool):
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX].duplicate()
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL].duplicate()
	for i in points.size():
		var p=rest[i]
		if p.y<1.487 or absf(p.x)>.077:continue
		var v=points[i]
		var axis=Vector3(0.,v.y,-.078 if female else -.085)
		var amount=smoothstep(1.488,1.538,p.y)
		var inset=clampf((v-axis).length()-.036,.0,.07)
		points[i]=v.move_toward(axis,inset*amount+.006*amount)
		var n=Vector3(p.x,.05*(p.y-1.45),p.z-axis.z).normalized()
		normals[i]=normals[i].lerp(n,.85).normalized()
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals

static func apply(body:MeshInstance3D,material:ShaderMaterial,style:Dictionary):
	var opening=(int(style.eyes)-2)*.5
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

# portrait.gdshader shades the rest-space coordinates authored in
# append_shapes. The old low-resolution face atlas is no longer sampled.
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

vec3 arm_ink(vec3 skin,vec3 encoded,vec3 socket){
	vec3 v=encoded*vec3(1.,2.,1.)-vec3(.0,.0,.5)-socket;
	float along=dot(v,vec3(-.683,.583,-.374));
	vec2 around=vec2(dot(v,vec3(.649,.761,0.)),dot(v,vec3(-.284,.243,.927)));
	return sleeve_ink(skin,around,along);
}
"""
