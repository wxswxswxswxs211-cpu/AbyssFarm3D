extends "res://verify_woodland.gd"

# Compare identical cells and the same instances. These counts include
# trees behind the camera and exclude shadow passes, grass and rocks.
var costs={}
var original={"Spruce":[584,78],"Birch":[602,128],"Scrub":[90,90]}
const KEYS={"Spruce":["furrow","needles"],"Birch":["silver","silverleaf"],"Scrub":["thicket"]}

func sheets(w):
	for kind in KEYS:
		var key=KEYS[kind].back()
		var tex=w.paints[key].get_shader_parameter("mask").get_image()
		if tex.is_compressed():t.check(tex.decompress()==OK,"decode botanical plate")
		t.check(tex.get_size()==Vector2i(2048,2048),"four 1024 px sprays")
		var masks=[]
		var n=tex.get_width()/2
		var ok=tex.has_mipmaps() and tex.get_height()==2*n
		for i in 4:
			var fan=tex.get_region(Rect2i(n*(i%2),n*(i/2),n,n))
			var area=0;var bare=0
			for y in range(0,n,3):
				for x in range(0,n,3):
					var px=fan.get_pixel(x,y)
					if px.b>.345:area+=1
					if px.g>.298:bare+=1
			var total=n*n/9.
			ok=ok and bare>.013*total and bare<area and area>.144*total and area<.689*total
			var checksum=hash(fan.get_data())
			if checksum not in masks:masks.append(checksum)
		t.check(ok and masks.size()==4,"four independent seasonal stems "+kind)
		costs[kind]=[]
		for k in (1 if kind=="Scrub" else 2):
			var parts=w.near_parts if not k else w.distant_parts
			var count=0;var positions=0
			for name_ in KEYS[kind]:
				var shape=parts[name_]
				count+=shape.surface_get_array_index_len(0)/3
				positions+=shape.surface_get_array_len(0)
			costs[kind].append(count)
			print("FORM ",kind," far=",(k>0)," tris=",count," prior=",original[kind][k]," vertices=",positions)
			t.check(count>0 and count<original[kind][k] and positions<2*count,"branch budget "+kind+" "+str(k))

func collect(w):
	var now=0;var prior=0
	var n=0;var species={}
	for row in g.region.cells.values():
		if not is_instance_valid(row.trees):continue
		for name_ in KEYS:
			var m=row.trees.get_node_or_null(name_)
			if m==null:continue
			var mm=m.multimesh
			var k=0 if mm.mesh==w.near_parts[KEYS[name_].back()] else 1
			n+=mm.instance_count
			now+=costs[name_][k]*mm.instance_count
			prior+=original[name_][k]*mm.instance_count
			var id=name_+(" near" if k==0 else " far")
			species[id]=species.get(id,0)+mm.instance_count
	print("CENSUS ",n," plants ",species," tris ",prior," -> ",now)
	t.check(n>120 and species.size()>=3 and now<prior*.907,"lighter live instances")

	budgets(w,now,prior)

func budgets(w,n,prior):
	var fine=g.region.grove.crowns_layer
	var seen=0
	var total=0
	var limit=0
	var hits=0
	fine.refresh(g,true)
	for label in KEYS:
		var close=w.layers[label]
		var piece=0
		var attached=true
		var triangle=true
		for j in close.get_surface_count():
			var b=close.surface_get_arrays(j)
			var v=b[Mesh.ARRAY_VERTEX]
			var ix=b[Mesh.ARRAY_INDEX]
			var anchors=b[Mesh.ARRAY_CUSTOM0]
			if not anchors is PackedFloat32Array or anchors.size()!=3*v.size():
				attached=false
				continue
			for k in v.size():
				var joint=Vector3(anchors[3*k],anchors[3*k+1],anchors[3*k+2])
				if not joint.is_finite() or joint.distance_squared_to(v[k])>1.77:attached=false
			for k in range(0,ix.size(),3):
				var a=v[ix[k]]
				var q=v[ix[k+1]]
				var c=v[ix[k+2]]
				if (a-q).cross(a-c).length_squared()<1.e-16:triangle=false
			piece+=ix.size()/3
		t.check(attached and close.get_surface_count()==2,label+" retains contraction origins")
		t.check(triangle and piece>600,label+" connected close layer triangles")
		var growth=fine.draws[label]
		var mm=growth.multimesh
		var amount=fine.active[label]
		var cap=fine.LIMITS[label][0]
		seen+=amount
		total+=piece*amount
		limit+=piece*cap
		var detail_map=w.paints[KEYS[label].back()].get_shader_parameter("lamina")
		t.check(detail_map and detail_map.get_size()==Vector2(2048.,2048.) and detail_map.get_image().has_mipmaps(),label+" leaf relief and mip chain")
		t.check(mm.instance_count==cap and mm.visible_instance_count==amount and amount<=cap and growth.visible==(amount>0),label+" instance budget "+str(amount))
		print("LOCAL ",label," close=",piece+costs[label][0]," middle=",costs[label][0]," count=",amount," limit=",cap)
		if DisplayServer.get_name()=="headless":continue
		var world={}
		for node in g.get_tree().get_nodes_in_group(fine.GROUP):
			var data=node.get_meta(fine.GROUP)
			if data[0]!=label:continue
			for p in data[2]:
				var at=node.global_transform*p
				world[Vector3i((at.origin*100.).round())]=at
		var fresh=true
		for i in amount:
			var at=growth.global_transform*mm.get_instance_transform(i)
			var key=Vector3i((at.origin*100.).round())
			if not world.has(key) or not at.is_equal_approx(world[key]):fresh=false
			else:hits+=1
		t.check(fresh,label+" every close branch follows its live stem")
	t.check(seen>5 and limit<=64000 and total>2000,"three views retain budget")
	t.check(n+limit<prior*.907,"even a saturated cluster stays under the original field budget")
	print("BUDGET ",total," ceiling ",limit," seen ",seen," matched ",hits," local work ",fine.elapsed," us")

func trip():
	var args=OS.get_cmdline_user_args()
	if not args.has("--coast"):quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	m=g.motor;port=g.region.port
	m.release(g);g.pawn.hide();g.ui.hide();g.hand_view.hide()
	var w=g.zone.woods
	sheets(w)
	await stand(-1002.,191.)
	collect(w)
	if DisplayServer.get_name()!="headless":
		prefix="bough_"
		season_at(11,789.,0)
		var p=nearest("Spruce",-1002.,191.)
		var b=nearest("Birch",-1002.,191.)
		await spot(p.x-1.31,p.z+.965,1.28,Vector3(1.31,1.332,-.965),"spurs",74.)
		await spot(p.x-9.21,p.z-11.41,1.62,Vector3(9.21,6.1,11.41),"double",53.)
		await spot(b.x+1.07,b.z-1.82,1.12,Vector3(-1.07,2.733,1.82),"paper",63.)
		for s in [[4,"spring"],[11,"shade"],[18,"gold"],[25,"frost"]]:
			season_at(s[0],817.,0)
			await spot(b.x+8.21,b.z-13.5,1.53,Vector3(-8.21,4.48,13.5),s[1],47.)
		await spot(p.x-9.21,p.z-11.41,1.62,Vector3(9.21,6.1,11.41),"snow",53.)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
