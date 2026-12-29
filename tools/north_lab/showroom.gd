extends RefCounted
# A matched pair of glazed halls on opposite sides of the port road.
# Local +Z always leads towards the avenue. Slots are stable survey IDs.
const Hall=preload("res://showroom_shell.gd")
const Fragments=preload("res://showroom_glass.gd")
const CENTRE=Vector2(5646.,1500.)
const DECK=-15.72
const CROSSING=2.25 # m/s
const PER_HALL=10
var root:Node3D
var panes={}
var broken={}

func stream(g,p:Vector2):
	var d=CENTRE.distance_squared_to(p)
	if not is_instance_valid(root):
		if d>465.*465.:return
		root=Node3D.new()
		root.name="PortMotorTrade"
		g.zone.add_child(root)
		panes.clear()
		for n in 2:
			var hall=Hall.new()
			hall.install(g,root,self,Vector3(CENTRE.x,DECK,CENTRE.y+(-28. if n==0 else 28.)),n)
		for obj in root.find_children("*","StaticBody3D",true,false):
			obj.force_update_transform()
	elif d>524.*524.:
		panes.clear()
		root.free()
		root=null

func roofs(bounds,p:Vector2):
	if is_instance_valid(root) and p.distance_squared_to(CENTRE)<135.*135.:
		bounds.append(Rect2(5631.,1460.6,30.,20.45))
		bounds.append(Rect2(5631.,1518.95,30.,20.45))

func panel(z,parent,id:int,at:Vector3,width:float,height:float,yaw:float):
	var body=z.collide(parent,at,Vector3(width,height,.056))
	body.name="SafetyPane"+str(id)
	body.rotation.y=yaw
	body.set_meta("surface","glass")
	body.set_meta("showroom_pane",id)
	var pane=z.windows.glass(z,body,Vector3.ZERO,width,height)
	# Narrow ceramic marking on each pane, on the glass itself.
	var stripe=MeshInstance3D.new()
	var rule=BoxMesh.new()
	rule.size=Vector3(width,.042,.013)
	stripe.mesh=rule
	stripe.material_override=z.coating("d5d6c7","oil")
	stripe.position.y=1.13-at.y
	stripe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.add_child(stripe)
	panes[id]=[body,pane,null,width]
	if broken.has(id):_set_broken(id,true,false)

func _set_broken(id:int,open:bool,impact:bool):
	var row=panes[id]
	var body=row[0]
	body.collision_layer=0 if open else 1
	body.collision_mask=0 if open else 1
	row[1].visible=not open
	if is_instance_valid(row[2]):
		row[2].free()
		row[2]=null
	if open:
		var debris=Fragments.new()
		body.add_child(debris)
		debris.setup(id,row[3],body.position.y,impact)
		row[2]=debris

func strike(g,collider,speed:float)->bool:
	if not is_instance_valid(collider) or not collider.has_meta("showroom_pane"):return false
	var id=collider.get_meta("showroom_pane")
	if not panes.has(id) or panes[id][0]!=collider:return false
	if broken.has(id):return true
	if not is_finite(speed) or absf(speed)<CROSSING:return false
	broken[id]=true
	_set_broken(id,true,true)
	var at=collider.global_position-Vector3.UP*.59
	if g.encounter.active:g.encounter.breathing_room=0.
	g.encounter.noise.pulse(g.encounter,"glass",at,.90+.035*(id%6))
	return true

func record():
	var ids=broken.keys()
	ids.sort()
	return ids

func valid(data):
	if not data is Array or data.size()>2*PER_HALL:return false
	var seen={}
	for id in data:
		if not (id is int or id is float):return false
		if not is_finite(id) or id<0 or id>=2*PER_HALL or id!=floor(id) or seen.has(int(id)):return false
		seen[int(id)]=true
	return true

func restore(data):
	if not valid(data):return false
	var next={}
	for id in data:next[int(id)]=true
	for id in panes:
		if next.has(id)!=broken.has(id):_set_broken(id,next.has(id),false)
	broken=next
	return true
