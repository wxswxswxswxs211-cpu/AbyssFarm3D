extends RefCounted

# Local world-space atlas. Even the banks sample the same surface, so no
# floating quads or extra scene nodes. X = compression, Y = displaced rim.
const RES=640
const DENSITY=40.
const LIMIT=64
const DEPTH=.024
var marks=[]
var mask:Image
var ink:ImageTexture
var material:ShaderMaterial
var center=Vector2.ZERO
var age=0.
var repaint=0.
var dirty=false
var foot=1.
var distance=0.
var prompt=""
var skating=0.

func setup(ground):
	material=ground
	mask=Image.create(RES,RES,false,Image.FORMAT_RG8)
	mask.fill(Color.BLACK)
	ink=ImageTexture.create_from_image(mask)
	material.set_shader_parameter("sole_map",ink)
	material.set_shader_parameter("sole_area",Vector3(0.,0.,DENSITY/RES))

func clear():
	marks.clear()
	foot=1.;distance=0.;skating=0.;prompt=""
	age=0.;repaint=0.;dirty=false
	if material:material.set_shader_parameter("imprints",false)

func stride(g,from:Vector3,walking:bool,landed:bool,dt:float):
	prompt=""
	skating=maxf(0.,skating-dt)
	var p=g.pawn.position
	var v=Vector2(p.x-from.x,p.z-from.z)
	var step=v.length()
	if not g.pawn.is_on_floor() or g.jumped or g.lock=="climb" or p.y>.13 or p.y<-.16 or step>.65:
		distance=0.
		return
	var s=g.zone.shift
	if s.ice>=.15 and g.terrain.road(p):
		if not walking and step>.48*dt:skating=.4
		if skating>0.:prompt="打滑   ·   Ctrl 慢行"
		elif step>.16*dt:prompt="冰面   ·   Ctrl 慢行" if not g.play.slow else "冰面   ·   慢行中"
		distance=0.
		return
	if s.snow_depth<DEPTH or g.play.stance==2 or g.kit.covered_pixel(p) or g.terrain.road(p):
		distance=0.
		return
	if s.snow_depth*g.terrain.drift(p)>.103 and step>.16*dt:prompt="厚雪   ·   移动受阻"
	if not landed and (not walking or step<.1*dt):return
	var pitch=.42 if g.play.stance else 1.18 if g.run else .57 if g.play.slow else .78
	distance+=step
	if distance<pitch and not landed:return
	distance=0. if landed else distance-pitch
	var front=Vector2(-sin(g.yaw),-cos(g.yaw))
	# Backpedalling and sidestepping should not invert the boots.
	if step>.001 and front.dot(v)>0.:front=front.lerp(v/step,.52).normalized()
	var origin=Vector2(p.x,p.z)
	stamp(origin,front,foot)
	foot=-foot
	if landed:stamp(origin,front,foot)

func stamp(origin:Vector2,front:Vector2,side:float,shuffling:=false,limp:=false):
	var right=Vector2(-front.y,front.x)
	var pos=origin+right*(.148 if shuffling else .108)*side
	var dir=front.rotated((.32 if shuffling else .1)*side)
	if marks.size()>=LIMIT:marks.pop_front()
	marks.append([pos,dir,side,age,shuffling,limp])
	dirty=true

func tick(g,dt):
	if marks.is_empty():return
	if g.zone.shift.snow_depth<DEPTH:
		clear()
		return
	# Weight the clock by accumulation. A storm buries tracks even while
	# their owner shelters indoors. Menus suspend this with the world.
	age+=dt*(4. if g.kit.snowing() else 6. if g.kit.raining else 1.)
	while not marks.is_empty() and age-marks[0][3]>=96.:
		marks.pop_front()
		dirty=true
	if marks.is_empty():
		clear()
		return
	var p=g.pawn.position
	var here=Vector2(p.x,p.z)
	if center.distance_squared_to(here)>9.:
		center=(here*DENSITY).round()/DENSITY
		dirty=true
	if not dirty and (age-marks[0][3]<35. or age<repaint):return
	repaint=age+1.5
	dirty=false
	mask.fill(Color.BLACK)
	for row in marks:
		var at=Vector2(RES*.5,RES*.5)+(row[0]-center)*DENSITY
		if at.x<9. or at.x>=RES-9 or at.y<9. or at.y>=RES-9:continue
		_draw(at,row[1],row[2],1.-smoothstep(35.,96.,age-row[3]),row[4],row[5])
	ink.update(mask)
	material.set_shader_parameter("sole_area",Vector3(center.x,center.y,DENSITY/RES))
	material.set_shader_parameter("imprints",true)

func _draw(at:Vector2,dir:Vector2,side:float,opacity:float,shuffling:bool,limp:bool):
	var across=Vector2(-dir.y,dir.x)*side
	var c=Vector2i(at)
	for y in range(c.y-8,c.y+9):
		for x in range(c.x-8,c.x+9):
			var rel=Vector2(x+.5,y+.5)-at
			var v=rel.dot(dir)
			var u=rel.dot(across)
			if limp and side<0.:v*=.67
			var w=2.42 if v>-.6 else 2.1
			var edge=Vector2(u,v-clampf(v,-4.,4.1)).length()-w
			if edge>1.3:continue
			# Curved arch between a lugged toe and the square heel.
			var tread=.52 if absf(v+1.66)<.77 and u<.81 else .68 if fposmod(v+.41*absf(u),2.24)<.74 else 1.
			if shuffling:tread=.65+.28*sin(v*.69+u*.27)
			var pressed=(1.-smoothstep(-.64,.36,edge))*tread
			var rim=1.-smoothstep(.05,.87,absf(edge-.44))
			mask.set_pixel(x,y,Color(pressed*opacity,rim*opacity,0.))
