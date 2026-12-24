extends RefCounted

# Each entry identifies exposed UV islands on one export. The seeds are
# surface-local vertex IDs, not bone IDs. Never join the two sides of a UV
# seam by position: a cuff and a palm can occupy the same point. Unknown
# mesh revisions default to no complexion tint.
const ISLANDS={
	2:[1300,[190,299,413,415,421,422,504,513]],
	5:[768,[353,354,356,365,441,457,583]],
	6:[617,[41,58,79,80,227]],
	7:[759,[69,73,99,100,102,113,179,215,216,228,301]],
	9:[562,[8,13,26,27,182,183,186,188,215,274]],
	11:[400,[0,1,2,293,295,297]],
	14:[1496,[8,10,237,240,268,269,272,283,291,293,295,464,465,745,746,954,958,985,986,990,1001,1007,1010,1012,27,44]],
	15:[1282,[27,45,237,241,268,269,272,284,291,293,296,902,905,934,935,939,949,956,958,960]],
	16:[1350,[27,44,237,242,269,270,273,284,292,294,296,938,939,969,970,974,984,991,993,995]],
	17:[1333,[27,43,236,241,268,269,273,283,291,293,295,583,585,902,907,934,935,938,949,957,959,960,1219,1220]],
	18:[1512,[34,53,95,106,248,250,280,281,285,298,305,308,310,836,846,990,991,1021,1022,1025,1038,1045,1047,1049]],
	19:[1339,[237,239,268,269,272,284,291,293,295,464,465,932,936,964,965,969,979,986,988,990,27,43]],
	20:[1344,[268,269,272,283,292,294,295,463,465,972,973,976,987,994,996,999,26,45]],
	21:[1341,[26,45,87,102,244,249,276,277,281,291,299,301,303,586,587,768,781,926,928,957,958,961,972,979,982,983,1239,1240]],
	22:[1329,[26,45,98,112,257,258,288,289,293,304,312,314,316,597,599,773,788,932,934,963,964,968,978,985,988,989,1245,1246]],
	23:[1359,[8,11,234,236,265,266,270,280,288,290,292,461,462,727,729,933,934,964,965,968,979,986,989,990,26,45]],
	24:[1343,[27,45,272,273,276,288,295,298,299,587,588,942,943,946,958,964,966,969,1226,1227,574,581]],
	25:[1340,[8,11,27,45,83,92,237,238,268,269,273,284,291,293,295,730,731,784,794,938,939,969,970,973,984,991,993,995]],
	26:[1292,[29,34,43,49,206,208,214,218,246,248,249,254,380,382,481,487,490,491,853,855,861,866,894,895,897,900,1019,1020,1092,1098,1100,1103]],
	27:[1360,[29,32,240,241,243,247,371,372,472,477,479,482,923,924,927,930,1047,1048,1119,1125,1127,1129]],
	28:[1334,[29,33,41,47,213,217,245,247,250,251,378,380,470,476,478,480,884,888,916,918,921,922,1041,1043,1109,1115,1117,1119]],
	29:[1350,[30,34,101,103,207,209,216,219,247,248,251,255,381,383,483,488,491,492,780,781,885,887,894,898,925,927,929,931,1051,1053,1125,1130,1133,1134]],
	30:[1336,[30,34,239,241,243,245,373,375,474,480,482,484,912,913,916,917,1037,1039,1110,1116,1118,1120]],
	31:[1524,[29,35,207,211,239,240,244,246,378,380,481,488,490,492,933,937,965,967,970,971,1093,1094,1168,1174,1176,1178]],
	32:[1336,[30,34,207,212,239,241,244,247,373,374,474,480,483,485,879,883,911,912,916,919,1037,1038,1111,1117,1119,1121]],
	33:[1376,[29,34,101,102,199,201,207,212,240,241,244,247,374,375,475,480,482,484,792,793,891,893,900,903,932,933,936,939,1057,1059,1130,1136,1139,1140]],
	34:[1356,[30,34,101,102,199,201,207,212,239,241,243,247,373,375,474,480,482,484,783,784,881,883,889,893,921,923,926,929,1047,1049,1120,1126,1128,1130]],
	35:[1336,[12,14,20,30,34,199,201,208,212,239,241,244,247,373,375,474,480,483,484,709,710,714,871,873,879,884,911,913,915,917,1037,1038,1111,1117,1118,1121]],
	36:[1334,[13,14,21,30,34,100,101,198,200,206,210,238,240,243,246,372,374,474,480,482,484,708,709,714,771,772,869,871,878,881,909,910,912,917,1036,1037,1109,1115,1117,1119]],
	37:[1336,[30,33,239,241,243,245,373,375,475,480,482,484,911,913,914,917,1038,1039,1111,1117,1118,1121]],
}
const HEAD_ALT=[302,[10]]
# A few islands include both skin and a printed collar, sleeve or strap.
# Green identifies only those mixed islands for a finer per-texel cutout.
const MIXED={
	2:[114],5:[19,582,585],15:[1,8,10,694,696],
	24:[1,5],32:[0,2,199,201,871,873]
}

static func channels(id:int,surface:int,m:BaseMaterial3D):
	if id==3 and m.resource_name=="SKIN":return true
	if id==12 and surface in [19,20,21]:return true
	return false

# Keep masks local to the equipped mesh. Its copy in the creator and the
# hat variant inherit these flags, while the neutral asset remains pristine.
static func install(id:int,instance:MeshInstance3D):
	if not ISLANDS.has(id):return
	var src=instance.mesh
	var copy=ArrayMesh.new()
	copy.blend_shape_mode=src.blend_shape_mode
	for k in src.get_blend_shape_count():copy.add_blend_shape(src.get_blend_shape_name(k))
	for j in src.get_surface_count():
		var a=src.surface_get_arrays(j)
		var row=HEAD_ALT if id==9 and j==1 else ISLANDS[id]
		var uv=a[Mesh.ARRAY_TEX_UV]
		var indices=a[Mesh.ARRAY_INDEX]
		if uv!=null and indices!=null and uv.size()==row[0]:
			a[Mesh.ARRAY_COLOR]=mask(uv,indices,row[1],MIXED.get(id,[]))
		else:
			var flags=PackedColorArray()
			flags.resize(a[Mesh.ARRAY_VERTEX].size())
			flags.fill(Color.BLACK)
			a[Mesh.ARRAY_COLOR]=flags
		copy.add_surface_from_arrays(src.surface_get_primitive_type(j),a,src.surface_get_blend_shape_arrays(j))
		copy.surface_set_material(j,src.surface_get_material(j))
	instance.mesh=copy

static func mask(uv:PackedVector2Array,indices:PackedInt32Array,seeds:Array,mixed:Array):
	var edges=[]
	var seams={}
	var flags=PackedColorArray()
	flags.resize(uv.size())
	flags.fill(Color.BLACK)
	for i in uv.size():
		edges.append([])
		var key=uv[i].snapped(Vector2(.00001,.00001))
		if seams.has(key):
			edges[i].append(seams[key])
			edges[seams[key]].append(i)
		else:seams[key]=i
	for i in range(0,indices.size(),3):
		for k in 3:edges[indices[i+k]].append(indices[i+(k+1)%3])
	for channel in 2:
		var todo=seeds.duplicate() if channel==0 else mixed.duplicate()
		while not todo.is_empty():
			var vertex=todo.pop_back()
			if flags[vertex]!=Color.BLACK:continue
			flags[vertex]=Color.RED if channel==0 else Color.GREEN
			for next in edges[vertex]:
				if flags[next]==Color.BLACK:todo.append(next)
	return flags
