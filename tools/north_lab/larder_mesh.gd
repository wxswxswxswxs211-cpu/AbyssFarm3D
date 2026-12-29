extends "res://tool_surface.gd"
# Profiling in millimetres. The printed portion shares vertices with the
# wall and always deforms with it. No floating paper or coplanar decals.
const TEA="bbac88"
const ICE="bdd1ce"
const ALU="b7b6a9"
const ROLLED="e4dbc3"
var pressed_foot=false
var unwrap_scale=Vector3.ONE
const LEAFLET=27
const STITCH=28
const LIQUID=13
const SEED=14
const PET=12
const IRON=1
const NYLON=10
const MALT="446032"
const SKYLIGHT="6d969f"
const WELD="585c57"
const MEAL=8
const BROWN=9

func dress(z,fallback):
	if z.materials.has_meta(&"larder"):
		cloth=fallback
		pigment=z.materials.get_meta(&"larder")
		return
	mount(z,fallback)
	var original=pigment
	pigment=ShaderMaterial.new()
	pigment.shader=preload("res://larder.gdshader")
	pigment.resource_name="Larder"
	for channel in ["field","honing"]:
		pigment.set_shader_parameter(channel,original.get_shader_parameter(channel))
	pigment.set_shader_parameter("dies",z.materials.image("provisions"))
	z.materials.set_meta(&"larder",pigment)

func corner(p,n,uv,ink,cell):
	var q=stamp*p
	if pressed_foot and q.y<12. and q.length_squared()>20.:
		var a=atan2(q.x,q.z)
		var foot=.5-.5*cos(a*6.)
		q.y+=4.4*foot*(1.-smoothstep(4.5,12.,q.y))
		q-=Vector3(q.x,.0,q.z)*(.043*foot*(1.-smoothstep(1.,12.,q.y)))
	var outward=(stamp.basis*n).normalized()
	var axis=outward.abs().max_axis_index() if project<0 else project
	var r=(q-centre)*unwrap_scale
	var coords=Vector2(r.y,r.z) if axis==0 else Vector2(r.y,r.x) if axis==2 else Vector2(r.x,r.z)
	geo.set_color(ink)
	geo.set_normal(outward)
	geo.set_uv(uv if cell>=LEAFLET else coords/span+Vector2(.5,.5))
	geo.set_uv2(Vector2(cell+.25*axis,edge_value))
	geo.add_vertex(q*.001)

func keep(z,key,bake=true):
	if geo:close_piece("Body")
	var parts=node.find_children("*","MeshInstance3D",true,false)
	# The glass and water shells alone use the alpha pass. Keep the two
	# opaque label regions solid and leave all other items in depth prepass.
	var coat=pigment
	var graphics=["tin0","tin3","tin6","soda","soda_pine","glass","pet"]
	if key in graphics:
		coat=pigment.duplicate()
		if key in ["glass","pet"]:
			if not z.materials.has_meta(&"transmission"):
				var layer=Shader.new()
				layer.code="#define THIN_WALL\n"+pigment.shader.code
				z.materials.set_meta(&"transmission",layer)
			coat.shader=z.materials.get_meta(&"transmission")
			for channel in ["field","honing","dies"]:coat.set_shader_parameter(channel,pigment.get_shader_parameter(channel))
		coat.set_shader_parameter("product",float(20+graphics.find(key)))
	for m in parts:m.material_override=coat if m.name=="Body" else pigment
	if bake and Cast.apply(key,node):
		var bias=clampf(span*.00354,.37,1.29)
		for m in parts:m.lod_bias=bias
	save(z,key)

# [height, radius, colour, finish]. Negative slopes form the inside
# of a rim. Reserve flat end normals for the faces of the rolled metal.
func spin_wall(rows,n=28,o=Vector3.ZERO):
	roll(o,Y,rows,n)

func oval_disc(at,w,h,c,die,n=24,normal=Y):
	var prev=at+X*w
	for i in range(1,n+1):
		var a=i*TAU/n
		var p=at+X*(w*cos(a))+Z*(h*sin(a))
		facet(at,prev,p,O3,U3,V3,normal,Color(c),die)
		prev=p

# A collar following a sloped wall, with a soft cylindrical normal.
func skin(o,rows,n=24):
	var ring=[]
	for j in rows.size():
		var r=rows[j]
		var next=[]
		for k in n:
			var angle=k*TAU/n
			var u=sin(angle)
			var v=cos(angle)
			var x=r[1]*u
			var z=r[2]*v
			var tip=Vector3(u/r[1],0.,v/r[2]).normalized()
			next.append([o+Vector3(x,r[0],z),tip])
		if j==0:
			oval_disc(o+Y*r[0],r[1],r[2],r[3],r[4],n,-Y)
			ring=next
			continue
		var prev=rows[j-1]
		var span_h=maxf(.04,r[0]-prev[0])
		for k in n:
			var a=ring[k-1]
			var b=ring[k]
			var d=next[k-1]
			var c=next[k]
			var na=(a[1]*span_h+Y*a[1].dot(a[0]-d[0])).normalized()
			var nb=(b[1]*span_h+Y*b[1].dot(b[0]-c[0])).normalized()
			smooth_panel(a[0],b[0],c[0],d[0],na,nb,nb,na,r[3],r[4])
		ring=next
	var end=rows[-1]
	oval_disc(o+Y*end[0],end[1],end[2],end[3],end[4],n)

func rivet(p,axis,r,hue):
	roll(p,axis,[[-r*.39,.0],[-r*.39,r,hue],[.0,r,hue],[r*.168,r*.834,hue,METAL,.23],[r*.168,.0,hue]],10)
