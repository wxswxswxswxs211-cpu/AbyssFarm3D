extends RefCounted
# The same stone fan which replaces the removed terrain triangles carries
# the physical shell. No separate blocking plane spans the entrance.
const H=preload("res://hollow_plan.gd")
const Stone=preload("res://wild_crags.gd")
const U=Vector3.UP
const R=Vector3.RIGHT
const F=Vector3.FORWARD
var side=preload("res://field_guide.gd").new()
var rng=RandomNumberGenerator.new()
var kind=0
var room:Node3D
var shell:MeshInstance3D
var faces=0

func begin(k,g,root):
	kind=k
	room=root
	rng.seed=192157+6961*k
	shell=MeshInstance3D.new()
	shell.name="Veins"
	shell.material_override=g.zone.woods.paints.gneiss.duplicate()
	shell.material_override.set_shader_parameter("cavern",k+1)
	side.geo=SurfaceTool.new()
	side.geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	side.geo.set_uv(Vector2.ZERO);side.geo.set_uv2(Vector2.ZERO)
	room.add_child(shell)
	var d=4.
	var row=profile(d)
	gate(row,.0,1.)
	for i in (31 if kind else 30):
		d+=2.
		var next=profile(d)
		var q=Vector3(H.centre(kind,d),H.floor_at(kind,d)+1.72,-d+1.)
		var cover=minf(d,H.SPAN[1]-d+2.) if kind else d
		var dim=.36+.64*smoothstep(3.,16.,cover)
		var col=Color(dim,dim,dim)
		for j in 12:
			var aim=q-(row[j]+next[j+1])*.5
			side.panel(row[j],row[j+1],next[j+1],next[j],aim,col)
		paving(row,next,col)
		row=next
	if kind:gate(row,H.SPAN[kind],-1.)
	else:
		var at=Vector3(H.centre(kind,d),H.floor_at(kind,d)+1.42,-d-.7)
		for j in 12:
			side.tri(row[j],row[j+1],at,-F,Color.WHITE)
		side.tri(row[0],row[-1],at,-F,Color.WHITE)
	side.geo.index()
	shell.mesh=side.geo.commit()
	side.geo=null
	var body=StaticBody3D.new()
	body.name="Bedrock"
	body.set_meta("surface","stone")
	body.set_meta("impact_offset",.017)
	var solid=CollisionShape3D.new()
	solid.shape=shell.mesh.create_trimesh_shape()
	solid.shape.backface_collision=true
	body.add_child(solid);room.add_child(body)
	body.force_update_transform()
	faces=shell.mesh.surface_get_array_index_len(0)>2020
	outcrop(g)

func profile(d):
	var middle=H.centre(kind,d)
	var y=H.floor_at(kind,d)
	var w=H.wide(kind,d)
	var roof=H.height(kind,d)
	var row=[]
	for i in 13:
		var angle=PI*i/12.
		var x=-cos(angle)
		var v=sin(angle)
		if not kind:
			x=clampf(x*1.46,-1.,1.)
			v=clampf(v*1.22,.0,1.)
		var shift=rng.randf_range(-.13,.13) if kind else rng.randf_range(-.057,.057)
		var h=.0 if i in [0,12] else roof*v*(1.+shift*.91)
		var drift=.0 if i in [0,12] else rng.randf_range(-.42,.42)
		row.append(Vector3(middle+w*x*(1.+shift),y+h,-d+drift))
	return row

func paving(a,b,col):
	var c=(a[0]+a[-1])*.5
	var d=(b[0]+b[-1])*.5
	side.panel(a[0],b[0],d,c,U,col)
	side.panel(a[-1],b[-1],d,c,U,col)

func gate(row,d,direction):
	var rim=[]
	for i in 13:
		var u=minf(i,12-i)
		var inside=clampf(u*.25,.0,1.)
		var x=clampf((i-6)*5.,-10.,10.)
		var y=H.floor_at(kind,d)+inside*(H.RIDGE[kind]+direction*H.GRADE[kind]*10.)
		rim.append(Vector3(x,y,-d-direction*10.*inside))
	var out=U*.72-F*direction
	for i in 12:
		var tint=Color(.47,.47,.47)
		# The fan folds inward at the spring line. Aim lower normals
		# into the portal and upper normals towards the outside slope.
		var n=out if i>=4 and i<8 else (-F*direction+R*(1. if i<6 else -1.)*.418)
		side.panel(rim[i],rim[i+1],row[i+1],row[i],n,tint)
	paving(rim,row,Color(.11,.11,.11))

func outcrop(g):
	var rock=Stone.new()
	rock.start(g,room,"LooseShale",858+kind)
	for end in (2 if kind else 1):
		var d=H.SPAN[kind] if end else .0
		var sense=-1. if end else 1.
		var w=H.wide(kind,d+sense*4.)
		for sign_ in [-1.,1.]:
			for j in 5:
				var r=rng.randf_range(.72,2.04)
				var y=H.floor_at(kind,d)
				var v=Vector3(sign_*(w+1.12+r+rng.randf_range(.0,2.5)),y+.68+j*.55,-d+sense*(2.7-j*2.09))
				rock.rock(v,Vector3(r,r*1.62,r*1.38),Vector3(-.09,float(j),.174*sign_))
		# Broken shoulder columns and a cap conceal the smooth survey line.
		var base=H.floor_at(kind,d)
		var top=H.height(kind,d+sense*4.)
		for sign_ in [-1.,1.]:
			for j in 6:
				var a=rng.randf_range(1.22,3.19)
				var tall=rng.randf_range(2.17,5.08)*(1.26 if kind else 1.)
				var x=w+a*.9+.19 if j<3 else w+a*2.19+.25
				var shift=rng.randf_range(.42,1.51)
				var centre=Vector3(x*sign_,base+tall*(.61+.7*(j%3)),-d-sense*(2.64+shift+(j%3)*1.78))
				rock.rock(centre,Vector3(a,tall,a+.46),Vector3(rng.randf_range(-.28,.18),rng.randf_range(-.27,.36),sign_*rng.randf_range(-.19,.14)))
		for j in 16:
			var x=(j%8-3.5)*2.95+rng.randf_range(-1.321,.848)
			var width=rng.randf_range(2.,4.2)
			var tall=rng.randf_range(1.82,4.21)
			var rise=.0 if j<8 else 4.62
			var inner=top+1.3 if absf(x)<w+width else top*.48
			var v=Vector3(x,base+inner+rise+tall*.74,-d-sense*(5.+rise*.571+rng.randf_range(-1.,.86)))
			rock.rock(v,Vector3(width,tall,2.98),Vector3(.079,float(j)*.82,.164*sin(j)))
		for j in 28:
			var x=rng.randf_range(-7.96,7.96)
			var u=rng.randf_range(.0,7.)
			if absf(x)<1.43:continue
			var r=rng.randf_range(.052,.35)
			var floor_=H.floor_at(kind,d-sense*u)
			rock.rock(Vector3(x,floor_,-d+sense*u),Vector3(r,r*.48,r*.79),Vector3(.08,x,.145),r>.26)
	rock.end()
