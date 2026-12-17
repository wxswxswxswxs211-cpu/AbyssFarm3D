extends Node3D
const Field=preload("res://scripts/world/world_scenes.gd")
var recipes:Dictionary
var pieces:Array=[]
var forms:Array=[]
var ghost:Node3D
var valid:=false
var turn:=0
var index:=0
var candidate:Vector3
var game
var reason:=""
var active:=false
func init(g):
	game=g
	recipes={"护林小屋":[18,10]}
	recipes.merge(g.db.build)
func title()->String:return recipes.keys()[index]
func toggle(on:bool):
	active=on
	if ghost:
		ghost.free()
		ghost=null
	if on:
		turn=posmod(roundi(game.yaw/(PI*.5)),4)
		preview(0)
func preview(dir:int):
	if ghost:ghost.free()
	index=posmod(index+dir,recipes.size())
	ghost=make(title(),false)
	add_child(ghost)
	for m in ghost.find_children("*","MeshInstance3D",true,false):
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material_override=mat
	refresh()

func make(id:String,solid:bool)->Node3D:
	var n:=Node3D.new()
	var b:=Field.new(n)
	if id=="护林小屋":
		b.house("home",Vector3.ZERO,4.8,4.8,2.76,{"wall":"wood_old","roof":"gable","roof_mat":"snow","enterable":true,"door":"s","chimney":true})
		b.box("home","wood_dark",Vector3(0,-.32,0),Vector3(4.8,.64,4.8))
	elif id in ["地板","地基","屋顶"]:
		var p:=Vector3(0,2.73 if id=="屋顶" else -.07,0)
		b.box("slab","snow" if id=="屋顶" else "wood_old",p,Vector3(3.6,.18,3.6))
		if id=="地基": b.box("slab","concrete_dark",p-Vector3.UP*.37,Vector3(3.59,.64,3.59))
		if solid:b.collider("slab",p,Vector3(3.6,.18,3.6))
	elif id=="楼梯":
		for i in 12:
			b.box("stair","wood_old",Vector3(0,.12+i*.22,1.65-.3*i),Vector3(1.66,.21,.32))
		if solid:b.collider_b("stair",Transform3D(Basis(Vector3.RIGHT,.63),Vector3(0,1.28,0)),Vector3(1.67,.15,4.42))
	elif id=="栅栏":
		b.fence_run("fence",Vector3(-1.8,0,0),Vector3(1.8,0,0),0.)
		if solid:b.collider("fence",Vector3(0,.55,0),Vector3(3.6,1.1,.13))
	else:
		var ops:Array=[]
		if id=="窗墙":ops=[{"t":1.8,"w":1.48,"y0":1.,"y1":2.15,"kind":"window"}]
		if id in ["门框","木门"]:ops=[{"t":1.8,"w":1.35,"y0":0.,"y1":2.25,"kind":"door","closed":false}]
		b.wall("panel","wood_old",Vector3(-1.8,0,0),Vector3(1.8,0,0),2.7,.16,ops,solid,Vector3.BACK)
		if id=="木门":
			b.box("leaf","wood_dark",Vector3(0,1.1,0),Vector3(1.3,2.2,.14))
			b.box("leaf","metal",Vector3(.52,1.,.06),Vector3(.08,.08,.28))
			if solid:b.collider("leaf",Vector3(0,1.1,0),Vector3(1.3,2.2,.14))
	b.commit()
	if not solid:
		for body in n.find_children("*","StaticBody3D",true,false):body.free()
	return n
func refresh():
	if not active:return
	var id:=title()
	var base:Vector3=game.hero.position
	var front:Vector3=Basis(Vector3.UP,game.yaw)*Vector3.FORWARD
	var p:=base+front*(5.3 if id=="护林小屋" else 3.4)
	p.x=snappedf(p.x,3.6)
	p.z=snappedf(p.z,3.6)
	p.y=game.land.height(p.x,p.z)+.05
	var wall:=id in ["木墙","窗墙","门框","木门","栅栏"]
	var rot:=turn*PI*.5
	if wall:p+=Basis(Vector3.UP,rot)*Vector3.BACK*1.8
	candidate=p
	ghost.position=p
	ghost.rotation.y=rot
	var size:=Vector3(4.9,2.59,4.9) if id=="护林小屋" else Vector3(3.34,2.42,.12 if wall else 3.34)
	var reason_now:=""
	var cost:Array=recipes[id]
	if game.count("木料")<cost[0] or game.count("铁钉")<cost[1]:reason_now="材料不足"
	if p.y<.6 or p.distance_to(base)>8.: reason_now="超出施工范围"
	for x in [-.5,.5]:
		for z in [-.5,.5]:
			var corner:=p+ghost.basis*Vector3(x*size.x,0,z*size.z)
			if absf(game.land.height(corner.x,corner.z)-p.y)>.48:reason_now="地面过陡"
	var query:=PhysicsShapeQueryParameters3D.new()
	var bounds:=BoxShape3D.new()
	bounds.size=size
	query.shape=bounds
	query.transform=Transform3D(ghost.basis,p+Vector3.UP*1.46)
	if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():reason_now="位置被占用"
	for entry in pieces:
		if entry.p.distance_to(p)<.55 and (entry.id==id or wall or id=="护林小屋"):reason_now="已有构件"
	for fire in game.settlements.fires:
		if fire.distance_to(p)<3.:reason_now="离篝火过近"
	reason=reason_now
	valid=reason==""
	if not ghost.has_meta("ok") or ghost.get_meta("ok")!=valid:
		ghost.set_meta("ok",valid)
		for m in ghost.find_children("*","MeshInstance3D",true,false):
			m.material_override.albedo_color=Color(.46,.94,.72,.28) if valid else Color(1.,.37,.24,.3)
func place():
	refresh()
	if not valid:
		game.note(reason)
		return
	var cost:Array=recipes[title()]
	game.add("木料",-cost[0])
	game.add("铁钉",-cost[1])
	put({"id":title(),"p":candidate,"turn":turn,"open":false})
	AudioKit.play("build_place")
	game.note(title()+" 已建成")
	toggle(false)
func put(entry:Dictionary):
	var form:=make(entry.id,true)
	add_child(form)
	form.position=entry.p
	form.rotation.y=entry.turn*PI*.5
	pieces.append(entry)
	forms.append(form)
	if entry.open:update_door(forms.size()-1)
func update_door(i:int):
	var leaf:=forms[i].get_node("leaf") as Node3D
	leaf.visible=not pieces[i].open
	for cs in leaf.find_children("*","CollisionShape3D",true,false):cs.set_deferred("disabled",pieces[i].open)
func close_to(p:Vector3,id:String,d:float)->int:
	for i in pieces.size():
		if pieces[i].id==id and p.distance_to(pieces[i].p)<d:return i
	return -1
func reset(arr:Array):
	toggle(false)
	for n in forms:n.free()
	forms.clear()
	pieces.clear()
	for e in arr:put(e)
