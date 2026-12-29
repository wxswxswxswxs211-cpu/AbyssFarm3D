extends RefCounted
# Job is a property of a permanent home post. A chase across a district
# boundary must never sell a different uniform or reroll the possessions.
enum Work {STREET,CLINICAL,PATROL,RESCUE,SHOP,APRON,TRANSPORT,WARD,SOLDIER,TOURIST,CHEF}
const LABEL=["居民","医护人员","巡警","消防员","检修工","餐饮职员","救护员","住院病人","驻防军人","游客","厨师"]
const HIKERS=["watch_queue","watch_curbs","watch_trolley","watch_meter","watch_bus","watch_taxi","port_bus","port_market","port_crossing","port_court","west_bench","west_street","platform","crossing"]
const JACKETS=["79513b","8c693e","4e635a","596a78","824446","7a704b","62756e"]

static func garrison(id:String):
	return id.begins_with("camp_") or id.begins_with("guard_")

static func job(id:String,base:int):
	if id.begins_with("camp_"):return Work.SOLDIER
	if id.begins_with("guard_"):return Work.PATROL
	if id in ["watch_tea","dock_hall"]:return Work.CHEF
	if id in HIKERS:return Work.TOURIST
	if (id.begins_with("west_avenue_") or id.begins_with("west_lane_")) and hash("holiday/"+id)%5==1:return Work.TOURIST
	return base
