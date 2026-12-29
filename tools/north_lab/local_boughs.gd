extends RefCounted
# Shared appendages for the closest untrimmed trees. Never duplicate the
# trunk, collision or gameplay data. The trunk is the positional authority.
const GROUP=&"north_boughs"
# Maximum live instances and maximum camera distance. The shader retracts
# the shoots to their parent limb before any draw is removed.
const LIMITS={"Spruce":[12,49.],"Birch":[14,47.],"Scrub":[16,34.]}
var eyes=Vector3.INF
var draws={}
var active={}
var dirty=true
var elapsed=0

func setup(g,forms):
	var layer=Node3D.new()
	layer.name="NearBoughs"
	g.zone.add_child(layer)
	for tag in LIMITS:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=forms.layers[tag]
		mm.instance_count=LIMITS[tag][0]
		mm.visible_instance_count=0
		var batch=MultiMeshInstance3D.new()
		batch.name="Growth"+tag
		batch.multimesh=mm
		batch.extra_cull_margin=2.5
		layer.add_child(batch)
		batch.set_instance_shader_parameter("bud_radius",LIMITS[tag][1])
		batch.hide()
		draws[tag]=batch
		active[tag]=0

func survey(draw,tag,poses):
	# Poses are saved on the owning render node. Freeing a streamed cell
	# releases them with no stale world-position cache and no GPU readback.
	var bounds=AABB(poses[0].origin,Vector3.ZERO)
	for p in poses:bounds=bounds.expand(p.origin)
	draw.set_meta(GROUP,[tag,bounds,poses.duplicate()])
	draw.add_to_group(GROUP)
	dirty=true

func precedes(a,b):
	if a[0]!=b[0]:return a[0]<b[0]
	return a[1].origin<b[1].origin

func refresh(g,force=false):
	if draws.is_empty():return
	var body:Vector3=g.pawn.global_position
	var observer:Vector3=g.cam.global_position if g.cam else body
	if not observer.is_finite() or observer.distance_squared_to(body)>225.:observer=body
	if not dirty and not force and eyes.distance_squared_to(observer)<4.:return
	eyes=observer
	dirty=false
	var begin=Time.get_ticks_usec()
	var gathered={"Spruce":[],"Birch":[],"Scrub":[]}
	for node in g.get_tree().get_nodes_in_group(GROUP):
		if not node.is_visible_in_tree() or node.is_queued_for_deletion():continue
		var track=node.get_meta(GROUP)
		var tag=track[0]
		# A decorated fir has a trained outline that must fit its garland.
		if tag=="Spruce" and node.get_instance_shader_parameter("trained_tree")==1.:continue
		var radius=LIMITS[tag][1]+6.
		var world=node.global_transform
		var box:AABB=world*track[1]
		if not box.grow(radius).has_point(observer):continue
		for local in track[2]:
			var pose:Transform3D=world*local
			var range_sq=pose.origin.distance_squared_to(observer)
			if range_sq<radius*radius:gathered[tag].append([range_sq,pose])
	for tag in LIMITS:
		var candidates=gathered[tag]
		var limit=LIMITS[tag][0]
		var reach=LIMITS[tag][1]
		var draw=draws[tag]
		var mm=draw.multimesh
		if candidates.size()>limit:
			candidates.sort_custom(precedes)
			# Shrink the envelope where stems are especially dense. Avoid
			# changing the silhouette abruptly as two neighbours swap rank.
			reach=minf(reach,maxf(1.,sqrt(candidates[limit][0])-2.))
		var frame=draw.global_transform.affine_inverse()
		var n=mini(candidates.size(),limit)
		for i in n:mm.set_instance_transform(i,frame*candidates[i][1])
		active[tag]=n
		mm.visible_instance_count=n
		draw.visible=n>0
		draw.set_instance_shader_parameter("bud_radius",reach)
	elapsed=Time.get_ticks_usec()-begin
