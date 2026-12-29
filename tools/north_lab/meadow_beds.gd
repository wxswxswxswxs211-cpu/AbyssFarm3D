extends RefCounted
# Cut and uncultivated strips below the tall meadow. Coordinates match
# the laying-out drawings in port_blocks, port_street and valley. A worker
# receives immutable byte masks, never nodes, textures or the active player.
const Farm=preload("res://valley_plan.gd")
const Port=preload("res://port_layout.gd")
const Estate=Rect2(-215.,-145.,605.,290.)
const YARD=1
const TREES=2
const OPEN=3
const WIDTH=20.
const STEPS=35

static func planting_plan(mask:Image,lots:Array,area:Rect2):
	assert(area==Estate and mask.get_size()==Vector2i(area.size*2.))
	var occupied=mask.duplicate()
	# Continue lawns up to the pavement only where the avenue has trees.
	# Leave out the market, memorial, car bay and public service frontages.
	var grounds=lots.duplicate()
	for strip in [Rect2(-215.,-20.,94.,11.41),Rect2(-215.,8.59,94.,11.41),
			Rect2(-99.,-20.,66.,11.41),Rect2(176.,-20.,154.,11.41),Rect2(176.,8.59,154.,11.41)]:
		grounds.append(strip)
	occupied.fill_rect(Rect2i(Vector2i((Vector2(-141.7,8.5)-area.position)*2.),Vector2i(16,8)),Color.WHITE)
	# A byte for each half-metre. The same coordinates and orientation as
	# the material underfoot, including the entrance around the parked car.
	var clipped=Image.create_empty(mask.get_width(),mask.get_height(),false,Image.FORMAT_R8)
	for patch in grounds:
		clipped.fill_rect(Rect2i(Vector2i((patch.position-area.position)*2.),Vector2i(patch.size*2.)),Color.WHITE)
	var heights=clipped.get_data()
	var cut=occupied.get_data()
	for i in heights.size():
		if cut[i]>0:heights[i]=0
	return heights

static func lawn(p:Vector2,mask:PackedByteArray)->bool:
	var sample=Vector2i(((p-Estate.position)*2.).floor())
	var w=int(Estate.size.x*2.)
	var h=int(Estate.size.y*2.)
	if sample.x<1 or sample.x>=w-1 or sample.y<1 or sample.y>=h-1 or not mask.size():return false
	var index=sample.x+w*sample.y
	# Reserve half a metre for wind, taller ears and the width of a heel.
	if not mask[index] or not mask[index-1] or not mask[index+1] or not mask[index+w] or not mask[index-w]:return false
	return mask[index-w-1] and mask[index-w+1] and mask[index+w-1] and mask[index+w+1]

static func axle(p:Vector2):
	var from_row=fposmod(p.y-Farm.ORCHARD.position.y-6.48+.193*sin((p.x-Farm.ORCHARD.get_center().x)*.156),9.3)
	return absf(4.65-absf(from_row-4.65)-3.949)

static func field(p:Vector2):
	# With the red post on the left, crates and the gate remain reachable.
	return Farm.ORCHARD.grow(-.6).has_point(p) and not Rect2(-60.1,15.,15.3,3.44).has_point(p) and axle(p)>.325

static func sector(key:Vector2i):
	var r=Rect2(Vector2(key)*WIDTH,Vector2.ONE*WIDTH)
	if r.intersects(Rect2(Port.CENTER+Estate.position,Estate.size)):return YARD
	if r.intersects(Farm.FARM):return TREES
	return OPEN

static func plant(task,mask:PackedByteArray):
	var floor_plan=sector(task.key)
	var origin=Vector2(task.key)*WIDTH
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(task.key.x,task.key.y,971641))
	var rows=[]
	var farm=Vector2(Farm.CENTRE.x,Farm.CENTRE.z)
	if floor_plan==TREES and not Rect2(origin,Vector2.ONE*WIDTH).intersects(Rect2(farm+Farm.ORCHARD.position,Farm.ORCHARD.size)):return rows
	if floor_plan==YARD and not mask.size():return rows
	if floor_plan==OPEN:
		# All other settled areas keep the original full metre clearance.
		if origin.x>=-305. and origin.x+WIDTH<134. and origin.y>=-353. and origin.y+WIDTH<299.:return rows
		if not task.district and task.sheltered(origin+Vector2(10.,10.),WIDTH*.71):return rows
	for j in STEPS:
		for i in STEPS:
			var offset=(Vector2(i,j)+Vector2(rng.randf(),rng.randf()))*(WIDTH/STEPS)
			var pos=origin+offset
			var m=task.shade.get_noise_2dv(pos+Vector2(-101.,54.))
			var b=task.shade.get_noise_2dv(pos*.29)
			var band=clampf(.562+m*.787+b*.617,.0,1.)
			var roll=rng.randf()
			var tint=rng.randf()
			var turn=rng.randf()*TAU
			var length=.0
			var level=.0
			var habitat=.0
			var up=Vector3.UP
			if floor_plan==YARD:
				var p=pos-Port.CENTER
				if roll>.362+band*.625 or not lawn(p,mask):continue
				level=Port.ORIGIN.y+(.009 if absf(p.y)>20. else 0.)
				var edge=smoothstep(8.91,11.96,absf(p.y))
				length=(.213+.384*band)*(.549+edge*.479)
			elif floor_plan==TREES:
				var p=pos-farm
				if roll>.483+.527*band or not field(p):continue
				length=(.246+.312*band)*(.327+.673*smoothstep(.327,1.317,axle(p)))
				level=Farm.CENTRE.y+.009
			else:
				if roll>.28+.711*band:continue
				var cut=task.district.cut(pos) if task.district else 0
				if not cut and task.excluded(pos):continue
				level=task.ground_at(pos.x,pos.y)
				if level<task.Land.SEA+.34 or level>370.:continue
				if level<task.Land.SEA+1.72:habitat=1.
				elif m>.251 and b<.02 or level>210.:habitat=2./3.
				if level>210. and tint<smoothstep(210.,370.,level):continue
				var a=task.ground_at(pos.x+.32,pos.y)
				var c=task.ground_at(pos.x,pos.y+.32)
				if maxf(absf(a-level),absf(c-level))>.207:continue
				up=Vector3(level-a,.32,level-c).normalized()
				length=(.316+.44*band)*(.77+.47*tint)
				if cut==1:length*=.452
				elif cut==2:length*=.812
			var scale_=.852+.273*roll+.228*tint
			var frame=Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,turn)
			var basis=frame.scaled_local(Vector3(scale_,length,scale_*.92))
			var hue=Color(.187+band*.51,tint,rng.randf(),habitat)
			rows.append([Transform3D(basis,Vector3(offset.x,level-.009,offset.y)),hue])
	return rows
