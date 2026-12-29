extends "res://verify_utility.gd"
const Pantry=preload("res://pantry.gd")
const FILE="user://preserves.json"
const COST={
	"tin0":Vector3i(4136,10183,4),"tin3":Vector3i(4972,12568,4),"tin6":Vector3i(3776,9320,4),
	"lighter":Vector3i(848,1679,1),"flip":Vector3i(1178,2325,1),"opener":Vector3i(2240,4738,1),
	"glass":Vector3i(1600,4290,2),"soda":Vector3i(1400,3656,4),"soda_pine":Vector3i(1400,3656,4)
}

func states(prop,seal,food):
	if not is_instance_valid(prop):return false
	var a=prop.find_child("Seal",true,false)
	var b=prop.find_child("Contents",true,false)
	return a and b and a.visible==seal and b.visible==food

func count_drawn(prop,lod=0):
	var total=0
	for piece in prop.find_children("*","MeshInstance3D",true,false):
		if piece.visible:
			var levels=MeshLevels.indices(piece.mesh)
			total+=levels[mini(lod,levels.size()-1)].size()/3
	return total

func measure_rations():
	var sums=check_costs(COST.keys(),COST,[],{})
	t.check(sums[1].x<sums[0].x*.51 and sums[1].y<sums[0].y*.46,"sealed goods aggregate")
	for key in ["tin0","tin3","tin6","glass","soda","soda_pine"]:
		var n=g.zone.make_asset(key)
		var body=n.get_node("Body")
		if key.begins_with("tin"):
			t.check(states(n,true,false) and count_drawn(n,3)<1000 and count_drawn(n)<3600,"contents excluded at rest "+key)
			t.check(open_edges(n.get_node("Seal").mesh.surface_get_arrays(0))==0,"rolled lid "+key)
			t.check(open_edges(body.mesh.surface_get_arrays(0))==0,"rolled shell "+key)
			Pantry.state(n,false,true)
			t.check(states(n,true,true) and count_drawn(n,3)<2000 and count_drawn(n)<5200,"cutting "+key)
			Pantry.state(n,true)
			t.check(states(n,false,true),"lid removed "+key)
			t.check(n.get_node("Contents").mesh.get_aabb().end.y<.089,"under closed lid "+key)
			Pantry.state(n,false)
			t.check(states(n,true,false),"reset "+key)
		elif key=="glass":t.check(open_edges(body.mesh.surface_get_arrays(0))==0,"rolled lip and throat")
		else:
			var opening=n.get_node("Mouth")
			t.check(not opening.visible and opening.mesh.surface_get_array_index_len(0)==72 and opening.mesh.get_aabb().size.z>.019,"stamped aperture "+key)
		print("DRAW ",key," sealed=",count_drawn(n))
		n.free()

func hands(id,flag,stage):
	var ok=g.opened[id]==flag and states(g.drops[id],not flag,flag)
	for item in [g.hand_prop,g.pov_prop]:
		ok=ok and states(item,not flag,flag)
	t.check(ok,id+" "+stage)

func hinge(id,side):
	g.left_hand=side
	g.slots[id]="p1"
	g.active=id;g.refresh()
	hands(id,false,"intact")
	g.eat(id)
	t.check(g.lock=="open_can" and states(g.held,true,true) and states(g.view_item,true,true),id+" opener")
	g.timeline(1.58);g.pose(.02)
	t.check(g.lid.rotation.x<-.68 and is_equal_approx(g.view_lid.rotation.x,g.lid.rotation.x),id+" matched pivot")
	g.cancel()
	hands(id,false,"cancelled cut")
	g.eat(id)
	g.timeline(1.745);g.pose(.03)
	hands(id,true,"committed")
	g.timeline(.833)
	if g.lock:g.cancel(true)
	hands(id,true,"after animation")
	g.preview(id)
	t.check(g.lock=="present" and states(g.held,false,true) and states(g.view_item,false,true),id+" presentation")
	g.cancel()
	g.eat(id)
	t.check(g.lock=="eat" and states(g.held,false,true) and states(g.view_item,false,true),id+" food in both views")
	g.cancel()
	hands(id,true,"cancelled bite")
	var dropped=g.street.drop_active()
	t.check(dropped and g.slots[id]=="world" and g.drops[id].visible and states(g.drops[id],false,true),id+" drop open")
	if not dropped:return
	if id=="can_a":
		t.check(g.store_game(FILE),"world write")
		var bytes=FileAccess.get_file_as_bytes(FILE)
		g.opened[id]=false
		g.refresh()
		t.check(states(g.drops[id],true,false),"loading sealed without leftover food")
		g.restore(FILE)
		t.check(bytes==FileAccess.get_file_as_bytes(FILE) and g.opened[id] and states(g.drops[id],false,true),"open while on floor after load")
	if photos:
		var p=g.drops[id].position+Vector3.UP*.057
		await show_at("floor_"+id,p+Vector3(.099,.171,.194),p,38.)
	t.check(g.move_item(id,"grip") and g.active==id,id+" pick up again")
	hands(id,true,"picked up")
	if id=="can_b":
		t.check(g.store_game(FILE),"hand write")
		g.opened[id]=false;g.refresh()
		g.restore(FILE)
		hands(id,true,"restored hands")
	g.eat(id)
	g.timeline(1.26)
	t.check(g.slots[id]=="used" and not g.drops[id].visible and g.active!=id,id+" eat once")
	g.cancel()
	g.eat(id)
	t.check(g.lock=="",id+" no extra portion")

func run():
	if FileAccess.file_exists(FILE):quit(2);return
	await start("ration","seal")
	g.running_tests=true;g.pawn.show()
	await calendar(11,834)
	air.set_weather(g,0,true)
	await warp(g.START)
	g.yaw=.0;g.pitch=-.17
	g.slots.opener="p2"
	measure_rations()
	for id in ["can_a","can_b","can_c"]:await hinge(id,id=="can_b")
	end()
