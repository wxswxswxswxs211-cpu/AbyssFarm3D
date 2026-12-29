extends RefCounted
# Low-poly ribbons and elliptical cross sections in model space.
# Lengthwise UVs carry the direction of the coat across each seam.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var st:SurfaceTool
var pivot=O
var skinned=false
var section=0
var pigment:StandardMaterial3D

# The same small, tileable undercoat can carry different markings. No per-frame
# texture changes. Broad locks break up the silhouette before individual hairs.
static func finish_map(plumes=false):
	var tex=Image.create(128,128,false,Image.FORMAT_RGB8)
	tex.fill(Color("e1e0dc"))
	var dice=RandomNumberGenerator.new()
	dice.seed=42870 if plumes else 71381
	var shades=[Color("bdbab8"),Color("ceccc8"),Color("e4e3df"),Color("efeeeb"),Color("fbf9ef")]
	for layer in 3:
		for i in [245,863,1972][layer]:
			var start=dice.randi_range(0,127)
			var level=dice.randi_range(0,127)
			var length=dice.randi_range(5,16) if layer==0 else dice.randi_range(3,8) if layer==1 else dice.randi_range(1,4)
			var width=4 if layer==0 else 2 if layer==1 else 1
			var fall=dice.randf_range(-.23,.23)+.12*sin(level*PI/16.)
			var tone=shades[dice.randi()%5]
			for k in length:
				var ofs=roundi(fall*k)
				for l in maxi(1,width-int(float(k)*width/length)):
					tex.set_pixel((start+k)%128,posmod(level+ofs+l,128),tone)
	if plumes:
		# Contour feather fields. The last quarter of the sheet stays plain
		# for keratin, eyes, beaks, legs and the outside of the flight tips.
		for row in 8:
			for col in 12:
				var a=col*8+((row%2)*4)+dice.randi_range(-1,1)
				var center=row*16+dice.randi_range(-2,2)
				for y in range(-8,8):
					var end=8-int(y*y*.049)
					for x in end:
						var u=posmod(a+x,96)
						var v=posmod(center+y,128)
						var c=tex.get_pixel(u,v)
						var factor=.844 if x==end-2 else .963 if x<end-2 else 1.087
						if y==0 and x<end-1:factor+=.079
						tex.set_pixel(u,v,c*factor)
	tex.fill_rect(Rect2i(116,116,12,12),Color.WHITE)
	tex.generate_mipmaps()
	var result=StandardMaterial3D.new()
	result.resource_name="Barbs" if plumes else "GuardCoat"
	result.albedo_texture=ImageTexture.create_from_image(tex)
	result.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	result.vertex_color_use_as_albedo=true
	result.vertex_color_is_srgb=true
	result.roughness=.92
	result.metallic_specular=.178
	result.cull_mode=BaseMaterial3D.CULL_DISABLED
	return result

func begin(mat,skin=false):
	pigment=mat
	skinned=skin
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(pigment)

func commit():
	st.index()
	return st.commit()

func vertex(p:Vector3,n:Vector3,c:Color,uv:Vector2,bone):
	st.set_normal(n)
	st.set_color(c)
	st.set_uv(uv)
	if skinned:
		if bone is Array:
			st.set_bones(PackedInt32Array([bone[0],bone[1],0,0]))
			st.set_weights(PackedFloat32Array([1.-bone[2],bone[2],0.,0.]))
		else:
			st.set_bones(PackedInt32Array([bone,0,0,0]))
			st.set_weights(PackedFloat32Array([1.,0.,0.,0.]))
	st.add_vertex(p-pivot)

func tri(a,b,c):
	var n=(b[0]-a[0]).cross(c[0]-a[0])
	if n.length_squared()<1.e-20:return
	if n.dot(a[1]+b[1]+c[1])>0.:
		var d=c;c=b;b=d
	vertex(a[0],a[1],a[2],a[3],a[4])
	vertex(b[0],b[1],b[2],b[3],b[4])
	vertex(c[0],c[1],c[2],c[3],c[4])

const WHITE=Vector2(.95,.95)
func patch(points:Array,normal:Vector3,col,bone=0):
	var n=normal.normalized()
	var c=Color(col)
	var a=[points[0],n,c,WHITE,bone]
	for i in range(1,points.size()-1):
		tri(a,[points[i],n,c,WHITE,bone],[points[i+1],n,c,WHITE,bone])

func disc(center,normal,horiz,w,h,col,bone=0,count=7):
	var n=normal.normalized()
	var x=horiz.slide(n).normalized()
	var y=n.cross(x)
	var pts=[]
	for j in count:
		var phi=TAU*j/count
		pts.append(center+x*(cos(phi)*w)+y*(sin(phi)*h))
	patch(pts,n,col,bone)

func leaf(a,b,span,ridge,col,inner,bone=0):
	var middle=a.lerp(b,.456)
	var peak=middle+ridge
	var n=ridge.normalized()
	patch([peak,a,middle-span,b],n-span.normalized()*.41,col,bone)
	patch([peak,b,middle+span,a],n+span.normalized()*.41,inner,bone)

# [centre, width radius, depth radius, shade or [dorsal, flank, ventral],
#  optional bone or [proximal, distal, distal weight]]. Seam is underneath.
func sections(rows,n=8,tangent=Z,density=103.,offset=Vector2.ZERO,across=X):
	var last=[]
	var length=.0
	var texel=offset+Vector2(2.+float(posmod(section*17,23)),float(posmod(section*37,60)))
	section+=1
	var radius=.0
	for row in rows:radius=maxf(radius,(row[1]+row[2])*.5)
	for i in rows.size():
		var row=rows[i]
		var at:Vector3=row[0]
		var back=rows[maxi(0,i-1)]
		var fore=rows[mini(i+1,rows.size()-1)]
		if i:length+=at.distance_to(back[0])
		var flow:Vector3=fore[0]-back[0]
		var axis:Vector3=tangent if not tangent.is_zero_approx() else flow.normalized()
		var x=across.slide(axis).normalized()
		var y=axis.cross(x)
		var radius_scale=maxf(absf(flow.dot(axis)),.0001)
		var ring=[]
		for k in n+1:
			var f=TAU*(float(k)/n-.5)
			var u=sin(f);var v=cos(f)
			var coord=at+x*(row[1]*u)+y*(row[2]*v)
			var flare=(fore[1]-back[1])*u*u+(fore[2]-back[2])*v*v
			var tilt=clampf((flare+flow.dot(x)*u+flow.dot(y)*v)/radius_scale,-2.5,2.5)
			var normal=(x*u+y*v-axis*tilt).normalized()
			var tint
			if row[3] is Array:
				var tones=row[3]
				tint=Color(tones[1]).lerp(Color(tones[0] if v>0. else tones[2]),smoothstep(.14,.81,absf(v)))
			else:tint=Color(row[3])
			var b=row[4] if row.size()>4 else 0
			var uv=(texel+Vector2(length,TAU*radius*float(k)/n)*density)/128. if density>0. else WHITE
			var pt=[coord,normal,tint,uv,b]
			ring.append(pt)
			if i and k:
				tri(last[k-1],ring[k-1],pt)
				tri(last[k-1],pt,last[k])
		last=ring
