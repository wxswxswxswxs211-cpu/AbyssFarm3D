extends RefCounted
# Display only the lower garments and feet of the live pose. The full body
# stays in the sun's shadow pass. Do not clone the head, weapon or backpack.
var host:Node3D
var copy:MeshInstance3D
var pieces=[]
var parts=[]
var rig_id=0
var dress_id=0
var signal_owner:Skeleton3D
var feed:Callable

func reset():
	if is_instance_valid(signal_owner) and signal_owner.skeleton_updated.is_connected(feed):signal_owner.skeleton_updated.disconnect(feed)
	signal_owner=null
	if is_instance_valid(host):host.free()
	host=null
	copy=null
	pieces.clear()
	parts.clear()
	rig_id=0
	dress_id=0

# Stay on the pickup and placement axis until the toes enter view. Test against the same
# cover as the shoulder and the muzzle, including the camera near plane.
func eyes(g,origin):
	if not g.first or g.portrait or g.play.stance==2 or g.cam.rotation.x>-1.12:return origin
	var amount=(.30 if g.play.stance==1 else .258)*g.identity.factor()*smoothstep(1.12,1.47,-g.cam.rotation.x)
	var dir=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var hit=g.cast(origin,origin+dir*(amount+.105))
	if hit:amount=clampf(origin.distance_to(hit.position)-.105,0.,amount)
	return origin+dir*amount

func quiet():
	if is_instance_valid(host):host.hide()

func build(g):
	reset()
	host=Node3D.new()
	host.name="LowerBodyInView"
	g.pawn.add_child(host)
	rig_id=g.rig.get_instance_id()
	dress_id=g.skin.mesh.get_instance_id()
	var source=g.skin.mesh
	var mesh=ArrayMesh.new()
	mesh.blend_shape_mode=source.blend_shape_mode
	for i in source.get_blend_shape_count():mesh.add_blend_shape(source.get_blend_shape_name(i))
	for i in source.get_surface_count():
		var material=source.surface_get_material(i)
		if material.resource_name not in ["Shorts","Shin","Shoes","Shirt"]:continue
		var arrays=source.surface_get_arrays(i)
		var shapes=source.surface_get_blend_shape_arrays(i)
		if material.resource_name=="Shirt":
			var order=arrays[Mesh.ARRAY_INDEX]
			var points=arrays[Mesh.ARRAY_VERTEX]
			var visible=PackedInt32Array()
			for k in range(0,order.size(),3):
				var a=points[order[k]];var b=points[order[k+1]];var c=points[order[k+2]]
				# The field coat now has sleeves as far down as the hem.
				# Keep the waist visible but avoid a second pair of arms.
				if maxf(a.y,maxf(b.y,c.y))<1.35 and absf(a.x+b.x+c.x)<.786:visible.append_array(order.slice(k,k+3))
			arrays[Mesh.ARRAY_INDEX]=visible
		for attr in [arrays]+(shapes if mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else []):
			var verts=attr[Mesh.ARRAY_VERTEX]
			for j in verts.size():
				# Shift the close hips back over the heels so the sightline
				# clears the waistband. Leave anchors below the ankle alone.
				var offset=.197*smoothstep(.28,.95,verts[j].y)
				verts[j].z-=offset
			attr[Mesh.ARRAY_VERTEX]=verts
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays,shapes)
		mesh.surface_set_material(parts.size(),material)
		parts.append(i)
	copy=MeshInstance3D.new()
	copy.name="Legs"
	copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.mesh=mesh
	copy.skin=g.skin.skin
	host.add_child(copy)
	copy.skeleton=copy.get_path_to(g.rig)
	copy.global_transform=g.skin.global_transform
	for key in g.kit.soles_on_rig:
		for root in g.kit.soles_on_rig[key]:
			var piece=MeshInstance3D.new()
			var body=root.get_node("Body")
			piece.mesh=body.mesh
			piece.material_override=body.material_override
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			host.add_child(piece)
			var foot=root.get_parent()
			pieces.append([root,body,piece,g.rig.find_bone(foot.bone_name)])

func follow(g):
	if not is_instance_valid(host) or not host.visible:return
	for pair in pieces:
		pair[2].visible=pair[0].visible
		if pair[2].visible:
			pair[2].global_transform=g.rig.global_transform*g.rig.get_bone_global_pose(pair[3])*pair[0].transform*pair[1].transform

func sync(g):
	if not g.first or g.portrait or g.play.stance==2 or g.studio_active() or g.cam.rotation.x>-.39 or g.motor.seat>=0 or g.rest_seat.sitting:
		quiet()
		return
	if not is_instance_valid(host) or rig_id!=g.rig.get_instance_id() or dress_id!=g.skin.mesh.get_instance_id():
		build(g)
		feed=follow.bind(g)
		signal_owner=g.rig
		signal_owner.skeleton_updated.connect(feed)
	host.show()
	copy.global_transform=g.skin.global_transform
	for i in parts.size():
		var mat=g.skin.get_surface_override_material(parts[i])
		if copy.get_surface_override_material(i)!=mat:copy.set_surface_override_material(i,mat)
	for i in copy.mesh.get_blend_shape_count():
		var value=g.skin.get_blend_shape_value(i)
		if not is_equal_approx(value,copy.get_blend_shape_value(i)):copy.set_blend_shape_value(i,value)
	follow(g)
