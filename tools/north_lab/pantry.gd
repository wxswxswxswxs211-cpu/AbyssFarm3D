extends RefCounted
# Local centimetre-scale props. Packed once, shared by the world, hands and icons.
var root:Node3D
var mats={}
const STEEL="9c9c92"
const EDGE="d4cdb4"
const IRON="464949"
const CASE="93442f"
func build(z):
	for key in ["tin0","tin3","tin6","lighter","flip","opener"]:
		root=Node3D.new()
		if key.begins_with("tin"):tin(int(key[3])/3)
		elif key=="opener":opener()
		else:lighter(key=="flip")
		var packed=PackedScene.new()
		for n in root.find_children("*","",true,false):n.owner=root
		packed.pack(root)
		z.cache[key]=packed
		root.free()

func finish(col):
	if col is Material:return col
	if not mats.has(col):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(col)
		if col in [EDGE,IRON,STEEL]:
			m.roughness=.46
			m.metallic=.49
		mats[col]=m
	return mats[col]
func part(mesh,at,col,parent=root):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=finish(col)
	parent.add_child(node)
	node.position=at
	return node
func box(at,size,col,parent=root):
	var geo=BoxMesh.new()
	geo.size=size
	return part(geo,at,col,parent)
func disc(at,r,h,col,parent=root,n=16):
	var geo=CylinderMesh.new()
	geo.radial_segments=n
	geo.rings=1
	geo.top_radius=r
	geo.bottom_radius=r
	geo.height=h
	return part(geo,at,col,parent)
func tin(k):
	var r=.058
	disc(Vector3(0,.044,0),r,.083,STEEL,root,32)
	var sleeve=disc(Vector3(0,.044,0),r+.0006,.068,label(k),root,32)
	sleeve.mesh.cap_top=false
	sleeve.mesh.cap_bottom=false
	sleeve.rotation.y=PI*.5
	for y in [.002,.0075,.08,.085]:
		disc(Vector3(0,y,0),r+.002,.0026,EDGE if y==.085 or y==.002 else STEEL,root,32)
	var stew=Node3D.new()
	root.add_child(stew)
	stew.name="Contents"
	disc(Vector3(0,.086,0),.056,.002,["733e27","868043","9d6034"][k],stew,32)
	var ingredients=[["b06c4b","cb9563","86462d","e1b076"],["b8b05b","79924a","df8b2f","779250"],["d3a970","d8913a","a65635","aa8248"]][k]
	for i in 44:
		var radius=.048*sqrt((i+.4)/44.)
		var center=Vector3(sin(i*2.4)*radius,.087,cos(i*2.4)*radius)
		var flake=disc(center,.004+.00068*(i%5),.003+.0003*(i%4),ingredients[i%4],stew,7 if k==1 else 5)
		flake.rotation=Vector3(.14*sin(i),i*.8,.12*cos(i))
		flake.scale.x=.67 if k!=1 else 1.
	var seal=Node3D.new()
	root.add_child(seal)
	seal.name="Seal"
	seal.position=Vector3(0,.090,-r)
	disc(Vector3(0,0,r),r,.002,STEEL,seal,32)
	for ridge in [.017,.033,.049,.057]:
		var ring=TorusMesh.new()
		ring.inner_radius=ridge-.0011;ring.outer_radius=ridge+.0011
		ring.rings=32;ring.ring_segments=5
		part(ring,Vector3(0,.001,r),EDGE,seal)
func label(k):
	# Original two-sided print: mountain crest and a different food emblem on each recipe.
	var base=["793529","355143","2d4555"][k]
	var ink=["b34b32","669252","c28237"][k]
	var emblem=[
		'<path fill="#943b2a" d="M-48 -4l-23 -18 31 7 7 8h26l7 -8 31 -7 -21 20 9 8 -15 4 -6 14 -11 4 -14 -4 -7 -14 -16 -4z"/><path fill="#fce7af" d="M-28 15h24v6h-24z"/>',
		'<g fill="#4d773c"><path d="M-22 18Q-59 12 -60 -18Q-21 -19 -22 18M-17 23Q-15 -21 26 -21Q18 14 -17 23"/><circle cx="15" cy="15" r="7"/></g>',
		'<path fill="#31434e" d="M-74 0l20 -16v11Q-20 -34 23 0Q-16 32 -54 6v10z"/><circle cx="6" cy="-3" r="3" fill="#f4d99f"/>'][k]
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="192" viewBox="0 0 1024 192"><rect width="1024" height="192" fill="#'+base+'"/>'
	for x in [0,512]:
		svg+='<g transform="translate(%d 0)">'%x
		svg+='<path fill="#'+ink+'" d="M0 14h512v164H0z"/><path fill="#e3c691" d="M0 7h512v4H0zM0 181h512v4H0zM0 138L78 67l45 38 45 -41 44 46 118 -19 83 -28 99 64v51H0z"/>'
		svg+='<path fill="#'+base+'" d="M0 156l63 -38 66 15 56 -11 40 37 95 -25 47 16 63 -37 82 38v27H0z"/>'
		svg+='<circle cx="256" cy="97" r="79" fill="#f1dfb4" stroke="#382c25" stroke-width="6"/><circle cx="256" cy="97" r="70" fill="none" stroke="#'+ink+'" stroke-width="3"/>'
		svg+='<g transform="translate(275 91)">'+emblem+'</g><path fill="#422e23" d="M225 129h62v4h-62zM234 138h44v3h-44zM234 51h44v3h-44z"/></g>'
	svg+='</svg>'
	var img=Image.new()
	img.load_svg_from_string(svg)
	img.generate_mipmaps()
	var wrap=StandardMaterial3D.new()
	wrap.albedo_texture=ImageTexture.create_from_image(img)
	wrap.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	wrap.roughness=.78
	return wrap

func lighter(flip):
	var w=.043 if flip else .029
	var d=.017
	var tone="616d5c" if flip else "ac412b"
	var h=.049 if flip else .06
	for side in [-1.,1.]:
		disc(Vector3(side*(w-d)*.5,h*.5,0),d*.5,h,tone,root,10)
	box(Vector3(0,h*.5,0),Vector3(w-d,h,d),tone)
	box(Vector3(0,.002,0),Vector3(w-.003,.003,d+.0002),IRON)
	box(Vector3(0,h+.001,0),Vector3(w-.002,.003,d),STEEL)
	for s in [-1.,1.]:
		box(Vector3(0,h*.57,s*.00865),Vector3(.011,.011,.0006),"debd7c").rotation.z=.785
		box(Vector3(0,h*.57,s*.0091),Vector3(.007,.007,.0004),tone).rotation.z=.785
		for y in [.009,.012]:box(Vector3(0,y,s*.0086),Vector3(w*.48,.0008,.0006),EDGE)
	if flip:
		var hinge=Vector3(-w*.5,h,0)
		for j in 3:disc(hinge+Vector3(0,0,(j-1)*.0057),.0023,.005,EDGE).rotation.x=PI*.5
		var lid=Node3D.new()
		root.add_child(lid);lid.position=hinge;lid.rotation.z=1.95
		box(Vector3(.021,.012,0),Vector3(.042,.024,d),tone,lid)
		box(Vector3(.021,.001,0),Vector3(.04,.002,d*.84),IRON,lid)
	var cap_h=.018 if flip else .012
	box(Vector3(-.006,h+cap_h*.55,0),Vector3(.014,cap_h,.014),STEEL)
	for j in 3:
		for y in 2:
			disc(Vector3(-.01+j*.004,h+.006+y*.004,0),.0014,.0145,"232221",root,8).rotation.x=PI*.5
	disc(Vector3(.005,h+.01,0),.0055,.015,IRON).rotation.x=PI*.5
	disc(Vector3(.005,h+.01,0),.0022,.016,EDGE).rotation.x=PI*.5
	box(Vector3(.011,h+.005,0),Vector3(.013,.005,.012),CASE if not flip else STEEL)

func opener():
	# Handles trail away from the cutting wheel at the origin.
	for side in [-1.,1.]:
		var arm=Node3D.new()
		root.add_child(arm)
		arm.rotation.z=side*.103
		box(Vector3(.058,side*.005,0),Vector3(.119,.006,.017),STEEL,arm)
		box(Vector3(.098,side*.006,0),Vector3(.079,.012,.02),CASE,arm)
		box(Vector3(.062,side*.006,0),Vector3(.005,.0123,.0203),EDGE,arm)
		for x in [.071,.126]:
			disc(Vector3(x,side*.006,0),.0027,.021,EDGE,arm,8).rotation.x=PI*.5
	for i in 12:
		var a=i*PI/6.
		box(Vector3(.003+.012*cos(a),.012*sin(a),.008),Vector3(.005,.004,.007),IRON).rotation.z=a
	for p in [Vector3(.003,0,.008),Vector3(.028,.005,-.005)]:
		disc(p,.011,.009,STEEL).rotation.x=PI*.5
		disc(p,.004,.011,EDGE).rotation.x=PI*.5
	disc(Vector3(0,-.009,-.009),.013,.002,EDGE)
	disc(Vector3(0,.012,0),.003,.024,IRON)
	box(Vector3(0,.024,0),Vector3(.012,.006,.038),IRON)
	for s in [-1.,1.]:box(Vector3(0,.026,s*.017),Vector3(.014,.008,.01),STEEL)
