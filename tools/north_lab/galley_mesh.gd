extends "res://spun.gd"
# Galley bench. RGB is pigment, RG in the relief plate is the surface normal,
# B gives roughness and A is bare metal. Coated surfaces suppress the metal.
const SHEET=0
const LID=1
const GEAR=2
const ENAMEL=3
const OAK=4
const VARNISH=5
const RUBBER=6
const EDGE=7
const STEEL="e1e3dc"
const CUTLERY="d1d4cb"
const CAST="666e6e"
const PATINA="827965"
const CHROME="f9f7eb"
const HOLE="282a29"
const LABEL="f5edda"

func prepare(z):
	var book=z.materials
	book.load_pair("galley")
	cloth=StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo=true
	cloth.vertex_color_is_srgb=true
	cloth.resource_name="Galley"
	cloth.albedo_texture=book.pigments.galley
	cloth.normal_texture=book.grain.galley
	cloth.normal_enabled=true
	cloth.normal_scale=.66
	cloth.roughness_texture=cloth.normal_texture
	cloth.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	cloth.metallic=.79
	cloth.metallic_texture=cloth.normal_texture
	cloth.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
	cloth.metallic_specular=.41
	cloth.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	cloth.texture_repeat=false

func print_on_paper(tex,polish=.74):
	chart=StandardMaterial3D.new()
	chart.resource_name="KitchenPrint"
	chart.albedo_texture=tex
	chart.roughness=polish
	chart.metallic_specular=.27
	chart.texture_filter=cloth.texture_filter
	chart.texture_repeat=false

# Continuous cylinder ink with two fronts. Put the paper join on the side.
func sleeve_wrap(r,lo,hi,n,top=.0,bottom=1.):
	begin(true)
	for i in n:
		var u0=float(i)/n
		var u1=float(i+1)/n
		var a=TAU*(u0-.25)
		var b=TAU*(u1-.25)
		var p=Vector3(sin(a),0.,cos(a))*r
		var q=Vector3(sin(b),0.,cos(b))*r
		quad(p+Y*hi,q+Y*hi,q+Y*lo,p+Y*lo,p+q,WHITE,0,u0,top,u1,bottom)

# A press profile uses millimetres from bottom to rim and back inside.
# Optional paint and finish per row. End stamps are projected on the caps.
func press(rows,n=20,cap=-1,paint=STEEL,cell=SHEET,sweep_height=.0):
	var stock=[]
	for row in rows:
		stock.append([row[0],row[1],row[1],row[2] if row.size()>2 else paint,row[3] if row.size()>3 else cell])
	casing(stock,n,cap,[],sweep_height)

# Single outward-facing stamp (e.g. punched vent or soup surface).
# u, v span the circle, v.cross(u) is its visible normal.
func die(at,u,v,col,cell,n):
	var half=Vector2(.5,.5)
	for j in n:
		var a=TAU*j/n
		var b=TAU*((j+1)%n)/n
		var r=Vector2(cos(a),sin(a))
		var s=Vector2(cos(b),sin(b))
		facet(at,at+u*r.x+v*r.y,at+u*s.x+v*s.y,half,half+r*.49,half+s*.49,v.cross(u),Color(col),cell)

# Continuous stamped loop, through-hole visible from below the pull tab.
func pull_tab():
	const N=12
	var section=[[-1.13,6.43],[-.52,7.14],[.31,6.68],[.31,4.33],[-1.13,4.33]]
	for i in N:
		var a=TAU*i/N
		var b=TAU*((i+1)%N)/N
		var p=Vector3(cos(a),0.,1.34*sin(a))
		var q=Vector3(cos(b),0.,1.34*sin(b))
		for k in section.size():
			var l=section[k];var m=section[(k+1)%section.size()]
			var normal=[p+q,p+q,Y,-p-q,-Y][k]
			quad(p*l[1]+Y*l[0],q*l[1]+Y*l[0],q*m[1]+Y*m[0],p*m[1]+Y*m[0],normal,STEEL,SHEET,float(i)/N,1.,float(i+1)/N,.0)
