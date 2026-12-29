extends RefCounted
# The irrigated valley between the stone bridge and the pasture service stop.
const CENTRE=Vector3(-4120.,16.,4020.)
const FARM=Rect2(-4284.,3885.,328.,270.)
const RICE=Rect2(12.,-105.,108.,84.)
const ORCHARD=Rect2(-115.,15.,107.,88.)
const FLOWER=Rect2(21.,14.,107.,79.)
const ROWS=9
const COLS=12
const CROP={
	"fruit0_orchard":["fruit00",CENTRE+Vector3(-13.27,1.42,20.91)],
	"fruit1_orchard":["fruit10",CENTRE+Vector3(-21.62,1.44,20.91)],
	"fruit2_orchard":["fruit20",CENTRE+Vector3(-29.97,1.46,20.91)],
	"fruit3_orchard":["fruit30",CENTRE+Vector3(-38.32,1.48,20.91)],
	"fruit1_mill":["fruit10",CENTRE+Vector3(-13.27,1.42,58.11)],
	"fruit2_mill":["fruit20",CENTRE+Vector3(-21.62,1.44,58.11)],
	"fruit3_mill":["fruit30",CENTRE+Vector3(-29.97,1.46,58.11)],
	"fruit0_mill":["fruit00",CENTRE+Vector3(-38.32,1.48,58.11)]
}
static func spot(col,row):
	var pos=Vector3(-13.68-col*8.35,0.,21.48+row*9.3)
	if row in [0,4] and col<4:return pos
	return pos+Vector3(.439*sin(col*2.49+row*.65),0.,.7*cos(col*1.8+row*2.3))

static func hanging(g,key):
	return g.slots.get(key)=="world" and g.drops[key].position.distance_squared_to(CROP[key][1])<.0025 and not g.placing.placed.poses.has(key)

static func season(g):
	var ripe=g.zone.shift.season in [1,2]
	for key in CROP:
		# Fruit still on a tree has no pantry age. When stored, placed or
		# dropped by the player, use the same clock as other fruit.
		if hanging(g,key):
			if not ripe:
				g.slots[key]="used"
				g.drops[key].hide()
				g.wild.clocks[key]=155.
			elif g.wild.ages.get(key,.0)>.0:
				g.wild.ages[key]=.0;g.wild.color_fruit(key)

static func native_age(g,key):
	if key not in CROP:return false
	if g.slots[key]=="used":return g.zone.shift.season not in [1,2]
	return hanging(g,key)
