extends "res://larder_mesh.gd"
# Housing, film, linen and wool keep independent specular responses.
# Units are mm before packing. Maps and ink are laid onto the base
# surfaces, except for sewn-on patches and the riveted serial plate.
const MILK="ebe0bf"
const PLATED="a8a79c"
const DUST="a9916a"
const FILED=7
const ROLL=8
const BAND=9
const AMBER=11
const LEAD=12
const MILITARY=13
const CORDUROY=14
const HEM=16
const CHINO=17
const ATLAS=25
const LABEL=26
var folded:Shader

func setup(z,base):
	mount(z,base)
	var grain=pigment
	pigment=ShaderMaterial.new()
	pigment.resource_name="Outfit"
	pigment.shader=preload("res://outfit.gdshader")
	for slot in ["field","honing"]:pigment.set_shader_parameter(slot,grain.get_shader_parameter(slot))
	pigment.set_shader_parameter("dies",z.materials.image("dispatch"))

func lay(z,key,bake=true):
	close_piece("Body")
	var mesh=node.get_node("Body")
	var coat=pigment.duplicate()
	coat.set_shader_parameter("wet_stage",0)
	# The two starter garments use the actual linked pattern in bind
	# coordinates. One shared shader, distinct dye and dimensions.
	if key in ["fold_tee","fold_pants"]:
		if not folded:
			folded=Shader.new()
			folded.code=pigment.shader.code.replace("// STARTER_PATTERN","#define FOLDED\n"+preload("res://starter_clothes.gd").PATTERN)
		coat.shader=folded
		for field in ["field","honing","dies"]:coat.set_shader_parameter(field,pigment.get_shader_parameter(field))
		coat.set_shader_parameter("garment",1 if key=="fold_tee" else 2)
		coat.set_shader_parameter("stock_colour",Color("435b65" if key=="fold_tee" else "303b40"))
	var key_= {"fold_tee":"fold_red","fold_winter":"fold_pants","wraps_L":"wraps","wraps_R":"wraps"}.get(key,key)
	coat.set_shader_parameter("catalogue",["MedKit_Gdt","PillBottle_Gdt","gauze","chart","fold_red","fold_green","fold_blue","fold_pants","wraps","dispatch_11"].find(key_))
	if key=="chart":coat.set_shader_parameter("atlas",z.materials.image("inland_chart"))
	mesh.material_override=coat
	if bake and Cast.apply(key,node):
		mesh.lod_bias=clampf(span*.00251,.35,1.33)
	if key in ["fold_tee","fold_pants"]:z.materials.set_meta(key,mesh.material_override)
	save(z,key)

# A stamp facing upward. Use this for the top of a closed field case,
# a pocket flap or a paper band, retaining the true side wall relief.
func horizontal(p,dims,radius,hue,die,edge=.0,facets=3,turn=.0):
	var old=stamp
	stamp*=Transform3D(Basis(Y,turn)*Basis(X,-PI*.5),p)
	round_box(O,Vector3(dims.x,dims.z,dims.y),radius,hue,die,edge,facets)
	stamp=old

func tubular(path,r,tone,tile,n=8):
	var previous=[]
	var direction=(path[1]-path[0]).normalized()
	var up=direction.cross(Y).normalized() if absf(direction.y)<.888 else direction.cross(X).normalized()
	for j in path.size():
		var mid=path[j]
		var forward=(path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		up=(up-forward*up.dot(forward)).normalized()
		var ring=[]
		for k in n:ring.append(up.rotated(forward,TAU*k/n))
		if j>0:
			for k in n:
				var a=path[j-1]+previous[k-1]*r
				var b=path[j-1]+previous[k]*r
				var c=mid+ring[k]*r
				var d=mid+ring[k-1]*r
				smooth_panel(a,b,c,d,previous[k-1],previous[k],ring[k],ring[k-1],tone,tile)
		if j==0 or j==path.size()-1:
			for k in n:
				facet(mid,mid+ring[k-1]*r,mid+ring[k]*r,O3,U3,V3,forward if j else -forward,Color(tone),tile)
		previous=ring
