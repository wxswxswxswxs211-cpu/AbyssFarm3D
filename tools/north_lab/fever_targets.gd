extends RefCounted
# Save an inverse rotation alongside the existing aim point and cut mask.
# Only hit queries for a nearby target build the oriented volumes; off-screen
# animation and physics do not allocate extra collision nodes.
static func segment(z,out:Array,zone:String,a:Vector3,b:Vector3,radius:float,bit:int):
	var v=z.global_basis.transposed()*(b-a)
	var length=v.length()
	if length<.001:return
	var dir=v/length
	var hint=Vector3.RIGHT if absf(dir.y)>.89 else Vector3.UP
	var x=hint.cross(dir).normalized()
	var r=radius*z.scale_factor
	out.append([zone,a.lerp(b,.5),Vector3(r,r,length*.5+r*.57),bit,Basis(x,dir.cross(x),dir).transposed()])

static func volumes(z):
	var m=z.model
	var scale=z.scale_factor
	var out=[["head",m.head_point(),Vector3(.119,.138,.125)*scale,0]]
	var broad=z.combat.anvil()
	segment(z,out,"torso",m.joint("pelvis"),m.joint("neck_01"),.21 if broad else .171,0)
	for n in 2:
		var s="_r" if n==0 else "_l"
		var bit=1<<n
		if not (z.cuts&bit):
			var elbow=m.joint("lowerarm"+s)
			var wrist=m.joint("hand"+s)
			var left=broad and bit==2
			var shoulder=m.joint("upperarm"+s)
			if left:out.append(["arm",shoulder.lerp(elbow,.24),Vector3(.144,.137,.14)*scale,bit])
			segment(z,out,"arm",shoulder,elbow,.147 if left else .084,bit)
			segment(z,out,"arm",elbow,wrist,.115 if left else .075,bit)
			out.append(["arm",wrist,Vector3(.081,.066,.084)*scale*(1.28 if left else 1.),bit])
		bit<<=2
		if not (z.cuts&bit):
			var knee=m.joint("calf"+s)
			var ankle=m.joint("foot"+s)
			segment(z,out,"leg",m.joint("thigh"+s),knee,.102,bit)
			segment(z,out,"leg",knee,ankle,.084,bit)
			segment(z,out,"leg",ankle,ankle.lerp(m.joint("ball"+s),1.29),.069,bit)
	return out
