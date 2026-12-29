extends RefCounted
const H=preload("res://hollow_plan.gd")
const Body=preload("res://adit_faces.gd")
var sites=[null,null]
var shell=[null,null]
var rooms=[null,null]
var inside=false
var knocks=0
var delay=5.11
var rng=RandomNumberGenerator.new()
var close_to=-1

func stream(g,p):
	close_to=-1
	for k in 2:
		var b:Vector3=H.LIST[k]
		var d=p.distance_to(Vector2(b.x,b.z-H.SPAN[k]*.5))
		if d<175.:close_to=k
		if d>1175. and sites[k]:
			sites[k].free();sites[k]=null
			shell[k]=null;rooms[k]=null
		elif d<1090. and not sites[k]:
			var site=Node3D.new()
			site.name="Shaft" if k==0 else "Echo"
			g.zone.add_child(site)
			site.position=b
			sites[k]=site
			var cut=Body.new()
			cut.begin(k,g,site)
			shell[k]=cut
			if k==0:
				rooms[k]=preload("res://pithead.gd").new()
			else:
				rooms[k]=preload("res://karst_room.gd").new()
			rooms[k].setup(g,site)
			rng.seed=910823+k
			delay=5.11

func weather(g):
	var s=g.zone.shift
	for stone in shell:
		if stone:
			var m=stone.shell.material_override
			m.set_shader_parameter("climate",Vector4(s.season,s.snow_depth,s.wetness,s.overcast))
			m.set_shader_parameter("air",s.air)

func near(p):
	if close_to<0:return false
	var b=H.LIST[close_to]
	return absf(p.x-b.x)<20. and p.z<b.z+15. and p.z>b.z-H.SPAN[close_to]-15.

func cover(p):
	if close_to<0:return false
	var k=close_to
	var local=p-H.LIST[k]
	var d=-local.z
	if d<3.93 or d>H.SPAN[k]-(3.93 if k else .0):return false
	if absf(local.x-H.centre(k,d))>H.wide(k,d)*1.11:return false
	return local.y<H.floor_at(k,d)+H.height(k,d)*1.14

func roof(bounds,p):
	inside=cover(p)
	if not inside:return
	var k=close_to
	var b=H.LIST[k]
	# The CPU checks headroom using world Y. The particle volume receives
	# a matching ribbon while the camera is in the gallery.
	for j in range(4,int(H.SPAN[k])-(4 if k else 0),2):
		var w=H.wide(k,j+1.)+.23
		bounds.append(Rect2(b.x+H.centre(k,j+1.)-w,b.z-j-2.,2.*w,2.))

func tick(g,dt):
	if close_to<0:return
	var p=g.pawn.position
	if inside!=cover(p):g.region.shelter(g,Vector2(p.x,p.z))
	var calls=g.region.fauna.calls
	if close_to==1:rooms[1].tick(g,dt,calls)
	if not inside:return
	delay-=dt
	if delay<=.0:
		var d=clampf(H.LIST[close_to].z-p.z+rng.randf_range(-12.,14.),7.,56.)
		var local=Vector3(H.centre(close_to,d)+rng.randf_range(-1.32,1.42),H.floor_at(close_to,d)+1.6,-d)
		if calls.call_at("minetimber" if not close_to else "stoneroom",H.LIST[close_to]+local,-17.,7.,true):knocks+=1
		delay=rng.randf_range(24.,68.)
