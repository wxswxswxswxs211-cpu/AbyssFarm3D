extends RefCounted
# Aligned to the 10 m survey grid. Two square faces are replaced by the
# portal, including the inclined fan up to the exposed top of the cliff.
const ADIT=Vector3(-6160.,65.6,-2070.)
const CLEFT=Vector3(-3650.,490.,-4950.)
const LIST=[ADIT,CLEFT]
const SPAN=[64.,70.]
const GRADE=[-.021,.066]
const RIDGE=[10.6,18.5]

static func ground(x:float,z:float,h:float)->float:
	if x< -6240. or x> -3570.:return h
	var k=0 if x< -5500. else 1
	var b:Vector3=LIST[k]
	var d=b.z-z
	var side=absf(x-b.x)
	if side>=76. or d<=-66. or d>=SPAN[k]+66.:return h
	var inside=minf(d,SPAN[k]-d) if k else d
	var relief=RIDGE[k]*smoothstep(0.,10.,inside)
	var y=b.y+d*GRADE[k]+relief
	var gap=maxf(side-14.,maxf(-d,d-SPAN[k]))
	var amount=1.-smoothstep(3.,60.,gap)
	# The uncut summit remains continuous above the passage.
	var lip=1.-smoothstep(10.,35.,inside)
	return lerpf(h,lerpf(maxf(y,h),y,lip),amount)

static func reserve(x:float,z:float)->bool:
	if x< -6190. or x> -3620.:return false
	var k=0 if x< -5500. else 1
	var b:Vector3=LIST[k]
	return absf(x-b.x)<(5. if b.z-z< -13. else 13.) and z<b.z+23. and z>b.z-SPAN[k]-14.

static func gate(x:float,z:float)->bool:
	for k in 2:
		var b:Vector3=LIST[k]
		if x<b.x-10. or x>=b.x+10.:continue
		if z==b.z-10. or (k and z==b.z-SPAN[k]):return true
	return false

static func trim(start:Vector3,indices:PackedInt32Array,width:int)->PackedInt32Array:
	var span=(width-1)*10.
	if start.x> -3630. or start.x+span< -6180.:return indices
	var area=Rect2(start.x,start.z,span,span)
	var found=false
	for k in 2:
		var b:Vector3=LIST[k]
		if area.intersects(Rect2(b.x-10.,b.z-SPAN[k],20.,SPAN[k])):
			found=true;break
	if not found:return indices
	var cut=PackedInt32Array()
	for i in range(0,indices.size(),6):
		var a=indices[i]
		if gate(start.x+10.*(a%width),start.z+10.*floorf(float(a)/width)):continue
		cut.append_array(indices.slice(i,i+6))
	return cut

static func floor_at(k,d):
	return GRADE[k]*d

static func centre(k,d):
	if k==0:return smoothstep(17.,47.,d)*3.2
	return (sin(d*.114+.7)*2.21+cos(d*.19)*1.92)*smoothstep(4.,20.,d)*(1.-smoothstep(51.,65.,d))

static func wide(k,d):
	if k==0:return 2.11+.95*smoothstep(38.,51.,d)+.14*cos(.45*d)
	return 3.28+2.647*exp(-pow((d-33.)/12.,2.))+.69*sin(d*.32+.18)

static func height(k,d):
	if k==0:return 3.56+.644*smoothstep(39.,49.,d)+.15*cos(d*.48)
	return 5.58+3.68*exp(-pow((d-32.)/13.,2.))+.79*cos(.35*d)
