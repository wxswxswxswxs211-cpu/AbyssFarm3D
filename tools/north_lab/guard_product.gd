extends "res://tool_surface.gd"
# Dry film, greased leather, webbing, laminated shells and loop fabric.
# Scale stays in millimetres through modelling. One batch per product
# plus a separate moving glass surface on the police helmet.
const FILM=0
const LTH=2
const WEAVE=3
const MOULD=4
const CORDURA=5
const REFLECT=6
const RUB=7
const RIM_STEEL=8
const LINER=9
const STUD=10
const PIPING=11
const LENS=12
const LOOP=13
const VENT=14
const STAMP=16
const INSET="181b1c"
const HDWARE="45494a"
const BUCKLE="323634"
const STEEL_GREY="959692"
const GREASE="242423"
const RUSSET="673831"
const DRAB="535644"
const RUSK="86795e"
const FAWN="b4a890"
const BURNT="242526"
const VAULT="424641"
const FOG="e1dfd1"
func stock(z):
	var base=preload("res://field_mesh.gd").new()
	base.prepare(z)
	mount(z,base.cloth)
	var mat=ShaderMaterial.new()
	mat.resource_name="Dockside equipment"
	mat.shader=preload("res://guard.gdshader")
	for k in ["field","honing"]:mat.set_shader_parameter(k,pigment.get_shader_parameter(k))
	mat.set_shader_parameter("labels",z.materials.image("guard_marks"))
	for k in ["twill","saddle"]:
		mat.set_shader_parameter(k,z.materials.pigments.get("field_"+k) if "field_"+k in z.materials.pigments else z.materials.image("field_"+k+"_fiber"))
	pigment=mat

func pack_model(z,key,bake):
	if geo:close_piece("Body")
	for panel in node.get_children():
		if panel.name=="Vizor":
			var clear=ShaderMaterial.new()
			clear.shader=preload("res://guard_visor.gdshader")
			clear.set_shader_parameter("scratches",pigment.get_shader_parameter("honing"))
			panel.material_override=clear
		else:panel.material_override=pigment
	# Stow webbing inside a loose helmet. Both calibrated transforms
	# are retained when the actor mounts the socket in his or her rig.
	var lining=node.get_node_or_null("Lining")
	if lining:
		lining.scale=Vector3(.938,.177,.882)
		lining.position=Y*.025
	# Case.seal includes the stowed transform, as in bake_guard.write_source.
	if bake and Cast.apply(key,node):
		for panel in node.get_children():panel.lod_bias=.958
	save(z,key)
var seam_line=[]
func corner(p,n,uv,ink,cell):
	var q=stamp*p
	var outward=(stamp.basis*n).normalized()
	var axis=outward.abs().max_axis_index() if project<0 else project
	# Bind-space cloth coordinates survive both skeletal deformation and LOD.
	var coords=Vector2(q.x+.31*q.z,q.y-.61*q.z)
	if seam_line:
		ink.a=.02 if p==seam_line[0] or p==seam_line[1] else .98
	geo.set_color(ink)
	geo.set_normal(outward)
	geo.set_uv(uv if cell>=STAMP else coords*.001)
	geo.set_uv2(Vector2(float(cell)+.25*axis,edge_value))
	geo.add_vertex(q*.001)

func trim(o,w,h,col,cell,thickness=2.4,bevel=.6,r=4.,sides=2):
	round_box(o,Vector3(w,h,thickness),r,col,cell,bevel,sides)

func badge(o,w,h,k,edge=INSET):
	trim(o,w+3.,h+3.,edge,LOOP,2.6,.82,3.5,2)
	plane(o+Z*1.51,X*w,-Y*h,WHITE,STAMP+k)
func boss(o,out,r,hue=HDWARE,steps=8):
	roll(o,out,[[-1.45,r],[.0,r,INSET,RUB],[r*.22,r*.89,hue,STUD,.19],[r*.354,r*.58,hue,STUD,.063],[r*.354,.0,hue,STUD]],steps)
func spine(points,i):
	return (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()

# Topstitched tape follows an arbitrary arc. Keep a real underside
# for views into the chin strap, shoulders and carrying loops.
func tape(points,width,axis,color,kind=WEAVE,gauge=2.5):
	var prev=[]
	var normal
	for i in points.size():
		var p=points[i]
		var d=spine(points,i)
		var across=(axis[i] if axis is Array else axis).slide(d).normalized()
		var up=d.cross(across).normalized()
		var half=(width[i] if width is Array else width)*.5
		var line=[p-across*half,p+across*half,p+across*half-up*gauge,p-across*half-up*gauge]
		if i:
			if kind in [WEAVE,LOOP,CORDURA]:seam_line=[prev[0],line[0]]
			smooth_panel(prev[0],prev[1],line[1],line[0],normal,normal,up,up,color,kind)
			seam_line=[]
			quad(prev[1],prev[2],line[2],line[1],across,color,PIPING)
			quad(prev[2],prev[3],line[3],line[2],-up,color,kind)
			quad(prev[3],prev[0],line[0],line[3],-across,color,PIPING)
		if i==0 or i==points.size()-1:
			quad(line[0],line[1],line[2],line[3],d*(-1. if i==0 else 1.),color,PIPING)
		prev=line;normal=up

func welt(points,r,col,cell=PIPING,count=5):
	var last=[]
	var n=Y
	for i in points.size():
		var d=spine(points,i)
		if absf(d.dot(n))>.982:n=X if absf(d.x)<.9 else Z
		n=n.slide(d).normalized()
		var ring=[]
		for k in count:
			var a=n.rotated(d,k*TAU/count)
			ring.append([points[i]+a*r,a])
		if i:
			for k in count:
				var a=last[k-1];var b=last[k]
				var c=ring[k];var q=ring[k-1]
				smooth_panel(a[0],b[0],c[0],q[0],a[1],b[1],c[1],q[1],col,cell)
		last=ring
func frame_buckle(o,w,h,d,col=BUCKLE,belt=4.):
	for s in [-1.,1.]:
		trim(o+X*(w-belt)*s*.5,belt,h,col,MOULD,d,1.,2.,1)
		trim(o+Y*(h-belt)*s*.5,w-belt*2.,belt,col,MOULD,d,.89,2.,1)
	trim(o+Z*d*.14,w-2.*belt,belt,col,MOULD,d*.74,.6,1.8,1)
