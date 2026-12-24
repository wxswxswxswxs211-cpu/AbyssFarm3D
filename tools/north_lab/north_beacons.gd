extends RefCounted
# The small lenses sit on the road's existing marker posts. The cabinet
# feeds those lamps only. Losing this circuit never cuts regular lighting.
const BOX=preload("res://switch_post.gd")
const CHART=preload("res://housing_chart.gd")
const SITE=Vector2(BOX.HANDLE.x,BOX.HANDLE.z)
var powered=false
var post
var lens:StandardMaterial3D
var lights=[]
var marks=[]
var strength=0.

func add_marker(line,at,axis):
	if not lens:
		lens=line.z.surf("af6026","steel").duplicate()
		lens.emission_enabled=true
		lens.emission=Color("ff962c")
		lens.emission_energy_multiplier=0.
	var p=at+Vector3.UP*1.106
	line.piece(p,Vector3(.173,.21,.166),line.dark,axis)
	line.piece(p-Vector3.UP*.127,Vector3(.12,.066,.12),line.iron,axis)
	line.piece(p,Vector3(.151,.156,.183),lens,axis)
	line.piece(p+Vector3.UP*.117,Vector3(.211,.041,.209),line.iron)
	line.piece(p+Vector3.UP*.147,Vector3(.201,.023,.203),line.frost)
	marks.append(Vector2(at.x,at.z))
	add_glow(line,p+Vector3.RIGHT.rotated(Vector3.UP,axis)*.26)

func add_glow(line,p):
	var lamp=line.z.light(p,0.,4.25,"ffa54d")
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=28.
	lamp.distance_fade_length=12.
	lights.append(lamp)

func build(line):
	post=BOX.build(line)
	# Bridge both ends of the southbound run. Immediately after turning,
	# the regular posts are beyond the fog bank, even at street level.
	for p in [Vector3(CHART.BEND.x-4.51,0.,CHART.BEND.y+8.6),Vector3(4.46,0,-6.86)]:
		if p.z< -100.:
			line.piece(p+Vector3.UP*.49,Vector3(.112,.977,.12),line.z.surf("d0cab4","concrete"))
			line.piece(p+Vector3.UP*.773,Vector3(.123,.21,.13),line.dark)
		else:
			p.z-=.161
			line.piece(p+Vector3(0,1.106,.12),Vector3(.08,.086,.16),line.iron)
		add_marker(line,p,0.)
	# Mount a low repeater beneath the existing shop sign. Leave its lettering
	# and the long sightline to it clear. From the west, +Z is to the right.
	var at=Vector3(11.49,1.22,CHART.BEND.y)
	line.piece(at,Vector3(.093,.773,2.68),line.iron)
	line.piece(at-Vector3.RIGHT*.05,Vector3(.045,.691,2.58),line.dark)
	line.piece(at+Vector3.UP*.41,Vector3(.185,.071,2.71),line.frost)
	for i in [-1,0,1]:
		var tip=at+Vector3(-.129,0,.17+i*.76)
		for side in [-1,1]:
			line.rod(tip,tip+Vector3(0,.25*side,-.34),.102,lens)
	add_glow(line,at-Vector3.RIGHT*.57)
	line.finish()
	paint(line.z.shift)

func paint(s):
	if not post:return
	strength=maxf(1.-smoothstep(.17,.81,s.daylight),smoothstep(.12,.88,s.fog)) if powered else 0.
	lens.emission_energy_multiplier=strength*5.6
	for light in lights:light.light_energy=strength*1.52

func targeted(g,score:=0.):
	var eye=g.eye()
	if eye.z>BOX.HANDLE.z-.1 or eye.distance_squared_to(BOX.HANDLE)>4.84:return false
	return -g.cam.global_basis.z.dot(g.cam.position.direction_to(BOX.HANDLE))>maxf(.85 if g.first else .955,score) and g.cast(eye,BOX.HANDLE).is_empty()

func set_power(on:bool,s,animate:=false):
	powered=on
	if post:post.set_power(on,animate)
	paint(s)

func use(g):
	if not targeted(g):return
	set_power(not powered,g.zone.shift,true)
	var heard=g.encounter.switch_noise()
	if not powered:g.notify("北路雾灯已断电")
	elif heard:g.notify("有人靠近电箱    退到对面，向东沿灯撤离",5.)
	elif strength<.05:g.notify("已合闸    入夜或起雾时自动亮灯")
	else:g.notify("沿琥珀灯向东    箭头处右转回商店",4.)

# A pre-cabinet save may contain an arrival, dropped gear or a fireplace
# in the footprint. Move only the parsed rows. Never write the source file.
static func clear_pad(row,margin):
	if not row is Array or row.size()!=3:return
	for x in row:
		if typeof(x) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(x):return
	if absf(row[0]-BOX.BASE.x)<.6+margin and absf(row[2]-BOX.BASE.z)<.34+margin and row[1]<2.4:
		row[2]=BOX.BASE.z-.41-margin

func adapt(d):
	var state=d.get("street",{})
	if state.has("guide_power"):return state.guide_power is bool
	clear_pad(d.get("p"),.48)
	for data in [state.get("dropped"),d.scene.get("drops") if d.get("scene") is Dictionary else null]:
		if data is Dictionary:
			for row in data.values():clear_pad(row,.34)
	if d.get("wild") is Dictionary:clear_pad(d.wild.get("xyz"),.77)
	return true
