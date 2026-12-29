extends RefCounted
# A physical loadout, not an HP multiplier. All coefficients are tuning
# values for the fictional response classes in shot_response.gd.
const Gear=preload("res://issued_kit.gd")
const W=Gear.W
const VEST=0
const HELMET=1
var wear={}

static func initial(job:int):
	return [100,100] if job==W.SOLDIER else [100,0] if job==W.PATROL else [0,0]

func pair(id:String,job:int):
	return wear[id] if wear.has(id) else initial(job)

# Return an animated hit to garment space. The actor's yaw, sex, body size,
# stagger and even a legless crawl move the protected regions with the bones.
static func local_impact(m,bone:String,world:Vector3):
	var b=m.gait.bones[bone]
	var inverse=m.sk.get_bone_global_pose(b).affine_inverse()
	return m.gait.rest[bone]*(inverse*m.sk.to_local(world))

static func covers(m,zone:String,point:Vector3):
	var duty=m.occupation
	if zone=="head":
		if duty!=W.SOLDIER or not m.fit.gear.has_equipment(Gear.HEAD):return -1
		if not point.is_finite():return HELMET
		var head=local_impact(m,"head",point)
		# Lower rim and side cutouts are below the brow. The opening leaves
		# the mouth, nose, cheeks and eyes visible to a frontal shot.
		var lip=1.607+.071*smoothstep(-.036,.032,head.z)
		return HELMET if head.y>=lip else -1
	if zone!="torso" or duty not in [W.PATROL,W.SOLDIER] or not m.fit.gear.has_equipment(Gear.PLATE):return -1
	if not point.is_finite():return VEST
	var chest=local_impact(m,"spine_02",point)
	var bottom=1.061 if duty==W.SOLDIER else 1.036
	var top=1.391 if duty==W.SOLDIER else 1.403
	var width=(.174 if m.fit.female else .191)*(1.074-.359*smoothstep(1.282,top,chest.y))
	return VEST if chest.y>=bottom and chest.y<=top and absf(chest.x)<=width else -1

static func title(job:int,slot:int):
	if slot==HELMET:return "军用头盔"
	return "军用防弹衣" if job==W.SOLDIER else "警用防弹衣"

static func resistance(job:int,slot:int,durability:int,power:int,bullet:bool,family:String):
	var helmet=slot==HELMET
	var soldier=job==W.SOLDIER
	var shell=.769 if helmet else .814 if soldier else .575
	var stress=.93 if helmet else .626 if soldier else .834
	var punch=.0
	if bullet:
		match family:
			"rim","signal","bird","buck":punch=.0
			"side","wheel","short":punch=.041
			"arrow":punch=.092
			"heavy","slug":punch=.265
			"rifle":punch=.384 if helmet else .209
			"long":punch=.58 if helmet else .405
			"scope":punch=.823 if helmet else .638
			"heavy_scope":punch=.952
			_:punch=smoothstep(26.,110.,power)*.857
		# A round that has already passed through scenery or another body
		# carries less energy than the original shot.
		punch*=smoothstep(8.,53.,power)
	else:
		shell*=.746
		stress*=.448
	var spent=maxi(2,roundi(power*stress*(1.+punch*.79)))
	var left=maxi(0,durability-spent)
	var preserve=.47+.53*smoothstep(.0,86.,float(durability))
	var caught=shell*preserve*(1.-punch)
	var damage=maxi(1,roundi(float(power)*(1.-caught)))
	var through=bullet and (punch>.47 or (left==0 and punch>.09) or (not soldier and punch>.158))
	return {"slot":slot,"label":title(job,slot),"left":left,"harm":damage,"blocked":not through,
		"carry":clampf(1.-caught*1.18,.21,.95) if through else .0}

func show(id:String,m):
	if m.occupation not in [W.PATROL,W.SOLDIER]:return
	var values=pair(id,m.occupation)
	for slot in [VEST,HELMET]:
		var bit=Gear.PLATE if slot==VEST else Gear.HEAD
		if m.fit.gear.has_equipment(bit) and (slot==VEST or m.occupation==W.SOLDIER):
			m.fit.gear.mats[bit].set_shader_parameter("integrity",float(values[slot])*.01)

func strike(z,zone:String,power:int,bullet:bool,point:Vector3,family:String):
	var m=z.model
	var id=z.resident_id
	if id=="" or z.arena.practice or m.occupation not in [W.PATROL,W.SOLDIER]:return {}
	var slot=covers(m,zone,point)
	if slot<0:return {}
	var values=pair(id,m.occupation)
	if values[slot]<=0:return {}
	var result=resistance(m.occupation,slot,values[slot],power,bullet,family)
	values[slot]=result.left
	wear[id]=values
	show(id,m)
	return result

func valid(data,places,outfits):
	var saved=data.get("protection",{})
	if not saved is Dictionary or saved.size()>places.size():return false
	for key in saved:
		if not key is String or not key in places or not key in data.get("roam",{}):return false
		var duty=Gear.Duty.job(key,outfits.get(key,W.STREET))
		if duty not in [W.SOLDIER,W.PATROL]:return false
		var row=saved[key]
		if not row is Array or row.size()!=2:return false
		var limits=initial(duty)
		var changed=false
		for i in 2:
			var n=row[i]
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or floor(n)!=n or n<0 or n>limits[i]:return false
			if n<limits[i]:changed=true
		if not changed:return false
	return true

func restore(data):
	wear.clear()
	for key in data.get("protection",{}):
		var row=data.protection[key]
		wear[key]=[int(row[VEST]),int(row[HELMET])]

func save_into(data):
	if not wear.is_empty():data.protection=wear.duplicate(true)
