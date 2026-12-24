extends RefCounted
# The exported cast meshes already share Ilya's armature. Two source poses
# were not symmetrical A-poses. Rigid sleeve panels, belt and skirt were
# assigned to each other's joints by the original nearest-bone pass.
# Refit those panels by their welded loops only on the measured exports.
# All coordinates below are millimetres in skeleton rest space.
var edit={}
var rig

static func fit(index,body,sk):
	if index>=14:
		preload("res://extra_rig.gd").fit(index,body,sk)
		return
	if index not in [4,11,12] or not body.mesh is ArrayMesh or not body.skin:return
	var pass_=new()
	pass_.rig=sk
	pass_.repair(index,body)

func set_band(ids,points,first,second="",weight=0.):
	for n in ids.size():
		var p=points[n]
		edit[ids[n]]=[Vector3(p[0],p[1],p[2])*.001,first,second,weight]

# The two hands are separate shells sharing UV seams. Order each loop from
# the inner-front seam. Duplicate vertices at seams receive identical fits.
func paired(r,l,points,first,second="",weight=0.):
	for s in [-1,1]:
		var suffix="_r" if s<0 else "_l"
		var coords=[]
		for p in points:coords.append([p[0]*s,p[1],p[2]])
		set_band(r if s<0 else l,coords,first+suffix,second+suffix if second else "",weight)

func glove(side,ids,coords,link=1.):
	var suffix="_r" if side<0 else "_l"
	var wrist=rig.get_bone_global_rest(rig.find_bone("hand"+suffix)).origin
	var ring=rig.get_bone_global_rest(rig.find_bone("ring_01"+suffix)).origin
	var pinky=rig.get_bone_global_rest(rig.find_bone("pinky_01"+suffix)).origin
	var forward=wrist.direction_to((ring+pinky)*.5)
	var wide=(pinky-ring).slide(forward).normalized()
	var normal=forward.cross(wide)*-side
	for i in ids.size():
		var c=coords[i]
		var v=wrist+(forward*c[0]+wide*c[1]+normal*c[2])*.001
		edit[ids[i]]=[v,"lowerarm"+suffix,"hand"+suffix,link]

func hood():
	# Four outlying cloth vertices on the torso were following a hand.
	set_band([28,139],[[-176,875,-10],[-142,946,48]],"pelvis")
	set_band([72,82],[[-148,1214,-74],[-146,1136,-65]],"spine_01","spine_02",.35)
	paired([75,67,73,96,76],[77,69,65,95,79],
		[[167,1354,-57],[177,1432,-50],[175,1473,-132],[171,1435,-205],[164,1342,-167]],"clavicle","upperarm",.08)
	paired([114,118,121,119,116],[160,163,166,165,161],
		[[212,1348,-70],[269,1431,-61],[269,1487,-128],[265,1431,-197],[207,1344,-181]],"clavicle","upperarm",.63)
	paired([115,117,123,120,122],[159,162,168,164,167],
		[[264,1291,-82],[325,1342,-60],[345,1390,-128],[323,1346,-195],[263,1294,-174]],"upperarm")
	paired([112,113,109,110,111],[157,158,154,155,156],
		[[337,1215,-79],[397,1273,-57],[428,1302,-121],[389,1266,-202],[334,1213,-164]],"upperarm","lowerarm",.55)
	paired([104,105,108,107,106],[149,150,153,152,151],
		[[409,1161,-44],[464,1204,-29],[500,1234,-97],[463,1200,-153],[402,1156,-136]],"lowerarm")
	# The two long tattered strips belong to the cuffs, not the calves.
	paired([132,133,134],[170,169,171],[[449,1001,-134],[496,1048,-91],[401,1127,-206]],"lowerarm")
	for s in [-1,1]:
		glove(s,[18,103,14,16] if s<0 else [146,148,141,144],
			[[0,34,-23],[0,34,23],[0,-34,23],[0,-34,-23]],.47)
		glove(s,[17,88,13,15] if s<0 else [145,147,142,143],
			[[96,34,-23],[98,36,30],[101,-32,31],[96,-35,-24]])

func scout():
	# The original mesh was turned in three-quarter view. Keep the neck and
	# torso facing as authored, then ease out to the rig's shoulder sockets.
	set_band([164],[[166,1130,-98]],"spine_01")
	set_band([213],[[163,1296,-105]],"spine_02")
	set_band([215,223],[[173,1357,-83],[173,1353,-169]],"spine_02","spine_03",.44)
	set_band([256,255,260,257,262,259],[[-10,1471,-98],[-115,1494,-43],[-166,1496,-79],[-177,1479,-135],[-107,1506,-153],[-16,1480,-159]],"spine_03","clavicle_r",.42)
	set_band([252,248,249,258,261,253],[[104,1478,-157],[159,1491,-131],[196,1485,-159],[211,1479,-200],[167,1514,-211],[115,1493,-237]],"spine_03","clavicle_l",.51)
	set_band([245,254],[[-24,1406,-67],[-37,1438,-151]],"spine_03","clavicle_r",.44)
	set_band([246,250,244],[[-163,1463,-55],[-225,1465,-94],[-208,1459,-156]],"clavicle_r","upperarm_r",.27)
	set_band([242,241,243,240,251,247],[[131,1418,-131],[209,1440,-111],[251,1455,-133],[255,1456,-201],[230,1472,-224],[153,1438,-227]],"clavicle_l","upperarm_l",.31)
	set_band([236,239],[[-48,1360,-81],[-68,1356,-160]],"spine_03","clavicle_r",.68)
	set_band([235,238],[[-221,1401,-72],[-264,1425,-106]],"clavicle_r","upperarm_r",.66)
	set_band([237,233,234],[[155,1371,-154],[246,1391,-94],[277,1414,-143]],"clavicle_l","upperarm_l",.66)
	paired([226,225,227,230],[228,229,231,232],[[228,1340,-89],[305,1373,-89],[309,1381,-172],[226,1328,-170]],"upperarm")
	paired([187,188,194,191],[195,196,197,198],[[311,1269,-95],[360,1314,-91],[365,1317,-166],[309,1268,-167]],"upperarm","lowerarm",.21)
	paired([183,185,186,184],[192,189,190,193],[[360,1217,-84],[408,1257,-76],[420,1261,-152],[373,1215,-152]],"upperarm","lowerarm",.79)
	for s in [-1,1]:
		glove(s,[80,81,82,83] if s<0 else [95,94,91,92],
			[[-17,32,-24],[-14,33,24],[-13,-32,26],[-17,-33,-24]],.12)
		glove(s,[76,77,78,79] if s<0 else [93,90,88,89],
			[[9,33,-20],[10,35,21],[11,-31,23],[10,-34,-22]],.62)
		glove(s,[75,73,72,74] if s<0 else [85,87,86,84],
			[[72,37,-21],[76,38,10],[76,-32,10],[73,-35,-23]])
		glove(s,[152,148,149,153] if s<0 else [162,159,156,158],
			[[73,35,-8],[91,34,16],[91,-31,18],[70,-32,-10]])
		glove(s,[150,151,147,146,145,144] if s<0 else [161,163,155,154,160,157],
			[[96,34,-6],[95,-32,-8],[111,30,-4],[110,-26,-5],[106,30,21],[106,-27,23]])

func hunter():
	# This source leaned forward in its bind pose. Centre the elbow rings
	# on the actual arm chain and use matching weights across both UV seams.
	# The right arm has an extra ring above the elbow.
	set_band([63,65],[[-395,1340,-141],[-366,1305,-187]],"upperarm_r","lowerarm_r",.29)
	paired([49,52],[1,3],[[244,1468,-82],[226,1467,-218]],"clavicle","upperarm",.39)
	paired([51],[5],[[258,1481,-194]],"clavicle","upperarm",.55)
	paired([56,55,53,57,76],[6,8,7,30,27],
		[[268,1441,-64],[275,1430,-205],[301,1466,-135],[224,1343,-86],[233,1339,-207]],"clavicle","upperarm",.75)
	paired([58,77,54,59,75],[9,12,10,25,26],
		[[310,1393,-62],[314,1384,-204],[346,1422,-135],[252,1308,-96],[261,1303,-197]],"upperarm")
	paired([60,62,61,74,66],[11,15,13,24,16],
		[[345,1359,-69],[347,1350,-192],[380,1385,-136],[281,1289,-101],[288,1282,-179]],"upperarm","lowerarm",.075)
	paired([64,67,73,69,71],[14,17,23,19,21],
		[[425,1305,-143],[394,1270,-181],[404,1283,-83],[336,1224,-160],[341,1228,-102]],"upperarm","lowerarm",.54)
	paired([68,70,72,203,204],[18,20,22,227,228],
		[[458,1260,-156],[390,1191,-153],[391,1190,-86],[449,1253,-57],[468,1273,-111]],"upperarm","lowerarm",.87)
	paired([205,206,207,222],[229,230,231,246],
		[[496,1205,-37],[454,1147,-48],[515,1202,-106],[470,1148,-121]],"lowerarm")
	paired([208,209,210,211,216,217,219,221],[232,233,234,235,240,241,243,245],
		[[556,1144,-19],[519,1117,0],[534,1109,-7],[499,1095,-18],[516,1088,-30],[530,1090,-31],[534,1098,-86],[569,1135,-71]],"lowerarm","hand",.52)
	paired([212,213,214,215,218,220,223,224,225,226],[236,237,238,239,242,244,247,248,249,250],
		[[545,1064,39],[524,1051,32],[551,1056,22],[532,1044,17],[550,1079,-15],[603,1012,-24],[627,1033,-24],[579,1117,9],[610,1041,48],[587,1024,43]],"hand")

func repair(index,body):
	var src=body.mesh
	if src.get_surface_count()!={4:1,11:2,12:24}[index]:return
	var weld={}
	var ids=[]
	var rest=PackedVector3Array()
	var data=[]
	for j in src.get_surface_count():
		var arrays=src.surface_get_arrays(j)
		var keys=PackedInt32Array()
		if arrays[Mesh.ARRAY_BONES].size()!=4*arrays[Mesh.ARRAY_VERTEX].size():return
		for v in arrays[Mesh.ARRAY_VERTEX]:
			var k=Vector3i((v*10000.).round())
			if not weld.has(k):
				weld[k]=rest.size()
				rest.append(v)
			keys.append(weld[k])
		ids.append(keys)
		data.append(arrays)
	# Refuse unknown revisions rather than applying an invalid topology map.
	if index==4:
		if rest.size()!=210 or rest[13].distance_to(Vector3(-.387,1.355,.251))>.002:return
		hood()
	elif index==11:
		if rest.size()!=633 or rest[227].distance_to(Vector3(.488,1.281,-.115))>.002:return
		hunter()
	else:
		if rest.size()!=340 or rest[72].distance_to(Vector3(-.088,.959,.052))>.002:return
		scout()
	var bind={}
	for i in body.skin.get_bind_count():
		var label=String(body.skin.get_bind_name(i))
		if not label and body.skin.get_bind_bone(i)>=0:label=rig.get_bone_name(body.skin.get_bind_bone(i))
		bind[label]=i
	for entry in edit.values():
		if not bind.has(entry[1]) or (entry[2] and not bind.has(entry[2])):return
	var copy=ArrayMesh.new()
	copy.blend_shape_mode=src.blend_shape_mode
	for j in src.get_blend_shape_count():copy.add_blend_shape(src.get_blend_shape_name(j))
	for j in src.get_surface_count():
		var a=data[j]
		var shapes=src.surface_get_blend_shape_arrays(j)
		var vtx=a[Mesh.ARRAY_VERTEX]
		var joints=a[Mesh.ARRAY_BONES]
		var weights=a[Mesh.ARRAY_WEIGHTS]
		var affected=PackedInt32Array()
		for i in vtx.size():
			if index==11 and not edit.has(ids[j][i]):
				# The boots were about 28 cm behind the ankles. Realign the
				# lower body progressively, retaining the original fur silhouette.
				var v:Vector3=vtx[i]
				var correction=.284*(1.-clampf((v.y-.22)/1.25,0.,1.))
				v.z+=correction
				v.x-=signf(v.x)*.031*(1.-smoothstep(.26,.90,v.y))
				vtx[i]=v
				continue
			if not edit.has(ids[j][i]):continue
			affected.append(i)
			var e=edit[ids[j][i]]
			vtx[i]=e[0]
			joints[4*i]=bind[e[1]]
			joints[4*i+1]=bind.get(e[2],0)
			weights[4*i]=1.-e[3]
			weights[4*i+1]=e[3]
			weights[4*i+2]=0.
			weights[4*i+3]=0.
		a[Mesh.ARRAY_VERTEX]=vtx
		a[Mesh.ARRAY_BONES]=joints
		a[Mesh.ARRAY_WEIGHTS]=weights
		for shape in shapes:
			var target=shape[Mesh.ARRAY_VERTEX]
			if index==11 and src.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
				var original=src.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]
				for i in vtx.size():target[i]+=vtx[i]-original[i]
			for i in affected:target[i]=vtx[i] if src.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else Vector3.ZERO
			shape[Mesh.ARRAY_VERTEX]=target
		copy.add_surface_from_arrays(src.surface_get_primitive_type(j),a,shapes)
		copy.surface_set_material(j,src.surface_get_material(j))
	body.mesh=copy
