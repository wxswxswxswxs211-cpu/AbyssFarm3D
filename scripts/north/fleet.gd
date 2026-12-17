extends Node3D
const Body=preload("res://scripts/north/body.gd")
const NODES=["frame","wheel_left_front","wheel_right_front","wheel_left_rear","wheel_right_rear","door_left_front","door_right_front","door_left_rear","door_right_rear","hood","hatch","motor","radiator","tank","plug"]
var cars:Array=[]
var driving
var selected
var game
var specs:Dictionary
func init(g):
	game=g
	specs=g.db.cars
func populate(origin:int,save:Array=[]):
	leave(true)
	for car in cars:car.free()
	cars.clear()
	if not save.is_empty():
		for row in save:create(row.kind,row.p,row.yaw,row.missing,row.fuel)
		return
	create("utility",game.land.camp_pos(origin)+Vector3(3.7,.07,-2.),PI)
	var keys:=["bus","rv","coupe","ev","muscle","truck","utility"]
	var places:=["market","lake","clothing","station","police","rail","base"]
	for i in keys.size():
		var point:Vector3=game.settlements.point(places[i]).p
		var p:Vector3=game.land.ground(point.x+9.5,point.z-4.6)
		create(keys[i],p+Vector3.UP*.09,PI,[],48. if keys[i]=="ev" else 90.)
func create(kind:String,pos:Vector3,yaw:float,missing:Array=[],fuel:=100.):
	var data:Dictionary=specs[kind]
	var car:=Body.new()
	car.kind=kind
	car.missing=missing.duplicate()
	car.fuel=fuel
	car.rotation.y=yaw
	car.setup(pos,Vector3(data.width,data.height*.88,data.length),true)
	car.dress(game.kit.model("auto_"+kind))
	add_child(car)
	cars.append(car)
	sync_parts(car)
func records()->Array:
	var a:=[]
	for c in cars:a.append({"kind":c.kind,"p":c.position,"yaw":c.rotation.y,"missing":c.missing,"fuel":c.fuel})
	return a
func nearest():
	if driving:return driving
	var dist:=INF
	var result=null
	for c in cars:
		var loc:Vector3=c.to_local(game.hero.position)
		var d:=Vector3(maxf(0,absf(loc.x)-specs[c.kind].width*.5),loc.y,maxf(0,absf(loc.z)-specs[c.kind].length*.5)).length()
		if d<2.85 and d<dist:
			dist=d
			result=c
	return result
func sync_parts(car):
	for i in specs[car.kind].parts.size():
		var node:String="battery" if car.kind=="ev" and i==12 else NODES[i]
		var part=car.avatar.get_node_or_null(node)
		if part:part.visible=not car.missing.has(i)
func change(i:int):
	if i==0:
		game.note("车架固定")
		return
	var label:String=specs[selected.kind].parts[i]
	if i in [1,2,3,4]:label="轮胎"
	if i in [5,6,7,8]:label="车门"
	if selected.missing.has(i):
		if not game.count(label):
			game.note("缺少 "+label+"，可在公路车库寻找")
			return
		game.add(label,-1)
		selected.missing.erase(i)
	else:
		selected.missing.append(i)
		game.add(label)
	sync_parts(selected)
	AudioKit.play("repair")
func can_run(car)->bool:
	for i in car.missing:
		if i<5 or i>10:return false
	return car.fuel>0
func charge():
	var c=nearest()
	if not c or c.kind!="ev":return
	if c.position.distance_to(game.settlements.point("station").p)>20.:
		game.note("驶入充电站范围后可充电")
		return
	c.fuel=100.
	game.note("已充满电")
	AudioKit.play("radio_beep")
func enter():
	if driving:
		leave()
		return
	var car=nearest()
	if not car:
		game.note("靠近一辆车再上车")
		return
	if not can_run(car):
		game.note("车辆缺件或电量不足，按 X 检查")
		return
	driving=car
	game.housing.toggle(false)
	game.hero.collision_layer=0
	game.hero.collision_mask=0
	game.hero.visible=false
	game.hero.position=car.position
	game.hero.velocity=Vector3.ZERO
	game.yaw=car.rotation.y
	game.pitch=-.22
	game.zoom=false
	AudioKit.play("engine_start",-6.)
	AudioKit.loop("engine_loop",-16.)
func leave(force:=false):
	if not driving:return
	if not force:
		if absf(driving.speed)>2.:
			game.note("先按空格停车")
			return
		var ok:=false
		for d in [Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
			var p:Vector3=driving.position+driving.basis*d*(1.22+.5*(specs[driving.kind].width if d.x else specs[driving.kind].length))
			p=game.land.ground(p.x,p.z)+Vector3.UP*.12
			var q:=PhysicsShapeQueryParameters3D.new()
			q.shape=game.hero.get_child(0).shape
			q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.93)
			if p.y>.6 and get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
				game.hero.position=p
				ok=true
				break
		if not ok:
			game.note("车旁空间不足")
			return
	driving.speed=0.
	driving=null
	game.hero.collision_layer=1
	game.hero.collision_mask=1
	game.hero.visible=true
	AudioKit.stop_loop("engine_loop")
func tick(d:float):
	var c=driving
	var input:Vector2=Input.get_vector("ui_left","ui_right","ui_up","ui_down")+game.keys()
	var maxspeed:float={"V4":22.,"V8":27.,"V12":19.,"电机":25.}[specs[c.kind].engine]
	var target:=clampf(-input.y,-.35,1.)*maxspeed if can_run(c) else 0.
	var brake:=Input.is_physical_key_pressed(KEY_SPACE)
	c.speed=move_toward(c.speed,0. if brake else target,d*(30. if brake else 10.))
	var steering:float=-input.x*clampf(c.speed*.35,-1.,1.)*d*1.59
	c.rotate_y(steering)
	game.yaw=lerp_angle(game.yaw+steering,c.rotation.y,minf(1.,absf(c.speed)*d*.25))
	c.advance(d,-c.basis.z*c.speed)
	if c.is_on_wall():c.speed*=.65
	if c.kind=="ev":c.fuel=maxf(0,c.fuel-d*absf(c.speed)*.018)
	game.hero.position=c.position
