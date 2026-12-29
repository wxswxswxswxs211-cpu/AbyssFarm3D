extends "res://sidearm_fit.gd"
# A continuous pad, opposed thumb and softly flared wrist. Axes are in
# millimetres from the hand socket, X into the grasp and Z along the arm.
# The cut choices describe an actual object section, not the outer box.
const PEN=1
const VIAL=2
const POT=3
const FLASK=4
const PAGE=5
const BAG=6
const TYPE={
	"nw_meter":PEN,"nw_boost":PEN,"nw_iodine":VIAL,"nw_vita":POT,
	"nw_filter":FLASK,"nw_pouch":BAG,"nw_compass":PAGE,"nw_tabs":PAGE,
	"nw_char":PAGE,"nw_pad":PAGE
}
# Centre of the section in the fitted grip. A strip is pinched close to
# its short edge. A bag is held around the seam rather than its centre.
const SOCKET=[
	Vector3.ZERO,Vector3(17,8,60),Vector3(24,7,63),Vector3(31,6,65),
	Vector3(38,7,67),Vector3(18,3,64),Vector3(43,9,66)
]
const SECTION=[Vector2.ZERO,Vector2(10,10),Vector2(18,18),Vector2(26,26),
	Vector2(34,34),Vector2(14,9),Vector2(36,36)]
var cut=0
var c:Vector3
var radii:Vector2

static func kind(g):
	var id=g.carry if g.carry else g.active
	return TYPE.get(g.WORLD[id][1],0) if id and id in g.WORLD else 0

static func seat(key,plane,size,box):
	# The grip point stays inside the label edge during a read or sip.
	match key:
		"nw_compass":plane.x=box.end.x-.0035;plane.y=box.position.y+size.y*.225
		"nw_char","nw_tabs","nw_pad":
			plane.x=box.end.x-.011
			plane.y=box.position.y+size.y*.217
		"nw_pouch":plane.x=box.end.x-.038
		"nw_meter":plane.y=box.position.y+size.y*.84
		"nw_boost":plane.y=box.position.y+size.y*.283
	return plane

func make(node,basic,type,female):
	cut=type
	c=SOCKET[cut]
	radii=SECTION[cut]
	var result=fit_mesh(node,basic,1.,female)
	assert(result!=basic)
	result.set_meta("held_shape",type)
	return result

# Continuous ring normals follow the rounded-square section. The end
# caps taper into neighbouring rings. Texture V tracks the width over
# the four metacarpals, U remains compatible with the existing mitten.
func section(o,u,v,w,h,t,block=.0,arm_ratio=.0,tip=.0):
	var band=[]
	var count=12 if t>=20. else 16
	var end=u.cross(v).normalized()
	var slope=1.-block*.49
	mark=t
	for j in count:
		var a=TAU*j/count
		var dx=cos(a);var dy=sin(a)
		var x=signf(dx)*pow(absf(dx),slope)
		var y=signf(dy)*pow(absf(dy),slope)
		var point=o+(u*(x*w)+v*(y*h))*slim
		if t>1.6 and t<12.:
			# Slight separation of the two central pads without finger tubes.
			var dip=exp(-pow(absf(y-.4)*9.,2.))+exp(-pow(absf(y+.416)*9.,2.))
			point-=u*(dip*x*smoothstep(2.,5.,t)*1.21)
		var n=(u*signf(dx)*pow(absf(dx),2.-slope)/w+v*signf(dy)*pow(absf(dy),2.-slope)/h).normalized()
		n=(n+end*tip).normalized()
		ring_uv=Vector2(t,y)
		band.append(put(point,n,arm_ratio))
	bridge(band,absf(tip)>.87)

func shaped_lower(upper):
	prev=outer_ring(upper)
	section(Vector3(2.,2.,-152.),X,U,36.,39.7,-7.,0.,1.)
	section(Vector3(1.,2.,-123.),X,U,33.,37.6,-6.,0.,1.)
	sleeve(31.6,35.6)

func lower():
	prev=lip()
	shape_rim(36.8*slim,40.8*slim)
	sleeve(34.,38.)

func sleeve(w,h):
	section(Vector3(1,1,-91),X,U,w,h,-5.,.04,.98)
	section(Vector3(.5,1,-66),X,U,29.,35.,-4.,.085,.92)
	section(Vector3(-.7,1,-46),X,U,26.,34.,-3.,.11,.78)
	section(Vector3(-.9,1,-29),X,U,23.7,32.6,-2.,.095,.63)
	section(Vector3(-.6,1,-14),X,U,22.7,32.2,-1.,.07,.46)
	cuff()

func cuff():
	if current[Mesh.ARRAY_TEX_UV]==null:
		current[Mesh.ARRAY_TEX_UV]=PackedVector2Array()
		current[Mesh.ARRAY_TEX_UV].resize(current[Mesh.ARRAY_VERTEX].size())
	section(Vector3(0,1,0),X,U,22.6,32.3,0.,.13,.275)

func palm():
	var a=c.x-radii.x
	var y=c.y-.6
	section(Vector3(-1,1,10),X,U,21.9,34.1,.69,.2,.13)
	section(Vector3(-5,1.7,21),X,U,19.4,36.8,1.1,.32,.05)
	section(Vector3(a-18.,y*.38,32),X,U,17.3,38.7,1.8,.47)
	section(Vector3(a-15.92,y*.43,c.z-16.),X,U,15.8,39.,2.56,.67)
	section(Vector3(a-15.2,y*.55,c.z-5.),X,U,15.4,39.7,3.11,.74)
	var extent=[0.,2.91,2.82,2.54,2.13,1.59,1.68][cut]
	if cut==PAGE:
		# Sandwich a thin package between a nearly flat pad and thumb.
		section(Vector3(a-13.,2.,c.z+8.),(X-.18*Z).normalized(),U,12.8,38.,3.68,.63)
		section(Vector3(a-9.,2.,c.z+15.),(X-.69*Z).normalized(),U,9.6,36.,4.22,.61)
		section(Vector3(a+2.,.5,c.z+18.),(.108*X-Z).normalized(),U,9.4,34.,5.68,.73)
		section(Vector3(c.x+1.,-.5,c.z+18.6),-Z,U,9.3,32.,6.88,.8)
		section(Vector3(c.x+17.,.0,c.z+19.),-Z,U,9.2,30.,8.12,.77)
		section(Vector3(c.x+27.,1.,c.z+19.6),-Z,U,8.,24.,9.82,.65,.0,.27)
		section(Vector3(c.x+32.,2.,c.z+20.),-Z,U,4.,17.,10.9,.49,.0,1.27)
		return
	for i in 12:
		var f=float(i)/11.
		var r=f*extent
		var u=X*cos(r)-Z*sin(r)
		var edge=smoothstep(.74,1.,f)
		var h=lerpf(39.1,28.4,f)-edge*6.
		var w=lerpf(15.2,8.8,smoothstep(.0,.63,f))-3.9*edge
		var o=Vector3(c.x-(radii.x+w)*cos(r),y*(.58-f*2.),c.z+(radii.y+w)*sin(r))
		if cut==BAG:o+=Vector3(-4.*sin(r*2.),0.,3.*sin(r*2.))
		o.y-=smoothstep(.17,.68,f)*3.8
		section(o,u,U,w,h,3.53+7.38*f,.63,.0,1.41*edge*edge)

func thumb():
	prev=[]
	section(Vector3(-3.,7,11),X,U,15.4,22.,20.,.13,.046,-1.)
	var z=c.z-radii.y
	var fat=smoothstep(17.,36.,radii.x)
	var height=22.5+fat*2.9
	var a=c.x-.36*radii.x
	var b=clampf(a,14.,26.)
	# The heel grows into the radial side of the palm. Two shoulders
	# carry the arc around the near tangent of the object.
	var bridge_axis=(X*.64-Z).normalized()
	section(Vector3(5.,10.,13.),bridge_axis,U,17.2,22.2,20.84,.13,.04)
	section(Vector3(12.,12.,z*.48-1.),bridge_axis,U,15.1,18.8,21.68,.12,.024)
	section(Vector3(b-1.,15.5,z*.68-1.7),(X*.76-Z).normalized(),U,12.2,15.3,22.21,.18)
	section(Vector3(b+5.,height-4.,z-11.7),-Z,U,10.97,12.8,23.3,.18)
	var drift=10.2 if cut==PAGE else 8.8
	var tip_x=c.x+drift+(1.-fat)*4.9
	for j in 6:
		var s=float(j)/5.
		var r=lerpf(.0,.85*s,.97 if cut not in [BAG,PAGE] else .0)
		var line=lerpf(b+7.,tip_x,s)
		var p=Vector3(line,height+3.*s,z-10.+.96*s+(1.-cos(r))*9.)
		section(p,(X*sin(r)-Z*cos(r)).normalized(),U,10.-s-4.*smoothstep(.58,1.,s),12.3-2.4*s-4.2*smoothstep(.65,1.,s),23.72+s*3.58,.34,.0,1.6*smoothstep(.67,1.,s))
