extends "res://sidearm_fit.gd"
# Grip sections in wrist space, measured in millimetres. The same hand
# mesh is posed around each section, including during inspection.
const PEN=1
const VIAL=2
const POT=3
const FLASK=4
const PAGE=5
const BAG=6
const TYPE={
	"sewing_case":PAGE,"cleaning_case":PAGE,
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
static func kind(g):
	var id=g.carry if g.carry else g.active
	return TYPE.get(g.WORLD[id][1],0) if id and id in g.WORLD else 0

static func seat(key,plane,size,box):
	# The grip point stays inside the label edge during a read or sip.
	match key:
		"sewing_case","cleaning_case":
			# Grip the end of the open case between thumb and index finger.
			# The palm datum sits behind the hinge so the tray clears the
			# turning cuff even when crouched or inspecting it close up.
			plane.x=box.end.x-.007
			plane.y=box.position.y-.018
		"nw_compass":plane.x=box.end.x-.0035;plane.y=box.position.y+size.y*.225
		"nw_char","nw_tabs","nw_pad":
			plane.x=box.end.x-.011
			plane.y=box.position.y+size.y*.217
		"nw_pouch":plane.x=box.end.x-.038
		"nw_meter":plane.y=box.position.y+size.y*.84
		"nw_boost":plane.y=box.position.y+size.y*.283
	return plane
