extends RefCounted
# Elbow positions form a circle round the shoulder-to-wrist axis. Find
# the first outward swivel that clears both the ribs and the near sleeve.
# Keep the shoulder, wrist and both segment lengths fixed.
static func clears(mid,along,across,lead,ground):
	if mid.y<ground:return false
	# In prone the chest runs back behind the shoulders. In the two
	# upright stances test the whole forearm against the chest section.
	if ground>.0:return true
	var x=mid.dot(across)/.222
	var z=mid.dot(lead)/.188
	var dx=along.dot(across)/.222
	var dz=along.dot(lead)/.188
	var k=clampf(-(x*dx+z*dz)/maxf(dx*dx+dz*dz,.00001),.0,.69)
	x=maxf(.0,x+k*dx)
	z+=k*dz
	return x*x+z*z>=1.

static func swivel(sk,side,axis,direction,shoulder,hub,radius,goal,prone):
	var other=sk.get_bone_global_pose(sk.find_bone("upperarm_l" if side<0 else "upperarm_r")).origin
	var across=(shoulder-other).slide(Vector3.UP).normalized()
	var lead=across.cross(Vector3.UP)*side
	var middle=(other+shoulder)*.5+lead*.009
	var floor_y=.074 if prone else -10.
	if prone:middle.y=.0
	var elbow=hub+radius*direction
	if clears(elbow-middle,goal-elbow,across,lead,floor_y):return direction
	var swing=Quaternion(Vector3.BACK,axis)
	var outside=swing*Vector3(side*.98,.199 if prone else -.199,0.).normalized()
	var yaw=direction.signed_angle_to(outside,axis)
	var lo=.0
	var hi=1.
	for j in 8:
		var t=(lo+hi)*.5
		elbow=hub+radius*direction.rotated(axis,t*yaw)
		if clears(elbow-middle,goal-elbow,across,lead,floor_y):hi=t
		else:lo=t
	return direction.rotated(axis,hi*yaw)
