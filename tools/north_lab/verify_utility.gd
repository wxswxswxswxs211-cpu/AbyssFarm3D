extends "res://verify_field_route.gd"
const MeshLevels=preload("res://mesh_budget.gd")
const Kit=preload("res://field_kit.gd")
# F39 mesh arrays from the live prop cache. Columns are triangles, vertices
# and surfaces. These measure mesh cost, independent of how many are visible.
const OLD={
	"logpiece":Vector3i(408,1031,1),
	"pole":Vector3i(280,706,1),
	"skewer":Vector3i(270,688,1),
	"spit":Vector3i(810,2080,1),
	"supper":Vector3i(810,2080,1),
	"apple":Vector3i(196,518,1),
	"pear":Vector3i(196,516,1),
	"plum":Vector3i(172,446,1),
	"prune":Vector3i(172,444,1),
	"MedKit_Gdt":Vector3i(746,1383,1),
	"PillBottle_Gdt":Vector3i(548,1202,1),
	"gauze":Vector3i(702,1235,1),
	"venison":Vector3i(204,558,1),
	"chart":Vector3i(248,544,2),
	"flask":Vector3i(768,1688,1),
	"pet":Vector3i(1104,2544,1),
	"scissors":Vector3i(892,1464,1),
	"Flashlight":Vector3i(830,1588,1),
}

func open_edges(arr):
	var weld={}
	var pairs={}
	var xyz=arr[Mesh.ARRAY_VERTEX]
	var idx=arr[Mesh.ARRAY_INDEX]
	for tri in range(0,idx.size(),3):
		var v=[]
		for j in 3:
			var p=Vector3i((xyz[idx[tri+j]]*1000000.).round())
			if not weld.has(p):weld[p]=weld.size()
			v.append(weld[p])
		for j in 3:
			var a=v[j]
			var b=v[(j+1)%3]
			var key=Vector2i(mini(a,b),maxi(a,b))
			pairs[key]=pairs.get(key,0)+(1 if a<b else -1)
	var loose=0
	for diff in pairs.values():
		loose+=absi(diff)
	return loose

# Static cost of the rack uses tier 3. Do not count a hidden lid
# as free here. Drawing tests separately measure action, range and visibility.
const MULTI=["scissors","Flashlight","lighter","flip","opener","pet","flask","tin0","tin3","tin6","glass","soda","soda_pine","apple","pear","prune","plum","venison","logpiece","pole","skewer","spit","supper","MedKit_Gdt","PillBottle_Gdt","gauze","chart"]
func check_costs(stock,prior,unchanged,bounds):
	var before=Vector3i.ZERO
	var after=Vector3i.ZERO
	for key in stock:
		var asset=g.zone.make_asset(key)
		var size=Vector3i.ZERO
		var open=0
		for m in asset.find_children("*","MeshInstance3D",true,false):
			if not m.mesh:continue
			for i in m.mesh.get_surface_count():
				var arrays=m.mesh.surface_get_arrays(i)
				var vertices=arrays[Mesh.ARRAY_VERTEX].size()
				var count=vertices if arrays[Mesh.ARRAY_INDEX]==null else arrays[Mesh.ARRAY_INDEX].size()
				var total=Vector3i(count/3,vertices,1)
				if key in MULTI and not (m.name=="Mouth" and total.x==24):
					# Compare rack cost at a distance, and bound the new close-up
					# geometry separately. Also check the full mesh for open edges.
					var levels=MeshLevels.indices(m.mesh,i)
					t.check(levels.size()==5 and total.x<4300 and total.y<6200,"five resident levels and close budget "+key+" "+str(total))
					if levels.size()>=4:
						total=MeshLevels.cost(levels[3])
						for j in range(1,levels.size()):
							var box=MeshLevels.extent(arrays[Mesh.ARRAY_VERTEX],levels[j])
							var ratio=box.size/m.mesh.get_aabb().size
							t.check(ratio[ratio.min_axis_index()]>=.89 and levels[j].size()<levels[j-1].size()*.83,"preserved silhouette and fewer indices "+key+" "+str(j))
				size+=total
				if bounds.has(key):open+=open_edges(arrays)
		print("GEOMETRY ",key," ",prior[key]," -> ",size," edges=",open)
		if bounds.has(key):t.check(open==bounds[key],"paired edges incl. cap, hem and bevels "+key)
		t.check(size.z>0 and size.z<=prior[key].z and size.x>0 and size.y>0,"no extra materials "+key)
		if key in unchanged:t.check(prior[key]==size,"kept "+key)
		else:t.check(size.x<prior[key].x and size.y<prior[key].y,"fewer triangles and vertices "+key)
		before+=prior[key]
		after+=size
		asset.free()
	print("BUDGET ",before," -> ",after)
	return [before,after]

func run():
	await start("lite","size")
	# Only the four edges of the maker's mark remain open on the torch.
	var sums=check_costs(Kit.STOCK,OLD,[],{"pet":0,"chart":0,"MedKit_Gdt":0,"gauze":0,"PillBottle_Gdt":0,"flask":0,"scissors":0,"Flashlight":4,"supper":0,"spit":0,"pole":0,"logpiece":0,"skewer":0,"venison":0,"apple":0,"pear":0,"plum":0,"prune":0})
	t.check(sums[1].x<.81*sums[0].x and sums[1].y<.76*sums[0].y,"field kit aggregate")
	end()
