extends "res://verify_hinterlight.gd"
# Shared real views. Positions and directions in the basis of each district.
const PLACES={
	30:[
		["cove",14,44,1.63,0.64,0.04,0.91,13.12,0,11,59],
		["dock",-75,-53,1.63,-0.619,0.083,-0.72,13.12,0,17,57]],
	27:[
		["field",16,-56,1.61,0.654,-0.01,-0.74,11.75,0,10,62],
		["pen",56,-41,1.68,0.773,0.031,0.554,10.71,1,10,55],
		["well",67,-51,1.68,-0.291,0.062,0.963,16,0,15,58],
		["river",23,63,16,-0.612,-0.511,-1,15.5,0,13,54]],
	23:[
		["bread",115,129,1.66,1,0.083,-0.04,12,0,10,57],
		["wood",135,136,26,-1,-0.43,-0.91,15.01,0,16,58],
		["turn",120,70,1.63,0.733,0.027,0.82,14,0,10,55]],
	21:[
		["south",-130,178,1.66,-0.141,-0.036,1,12.34,0,11,58],
		["spring",-130,178,1.66,-0.141,-0.036,1,12.34,0,4,58],
		["turning",-130,178,1.66,-0.141,-0.036,1,12.34,0,17,58],
		["frost",-130,178,1.66,-0.141,-0.036,1,12.34,1,24,58],
		["grey",-130,178,1.66,-0.141,-0.036,1,12.34,3,18,58],
		["lawn",-187,200,21,0.62,-0.29,0.963,13,0,11,54],
		["bell",101,176.6,1.61,-0.68,0.02,0.66,15.02,0,17,55],
		["dusk",101,209,1.7,-0.854,0.094,-0.633,15.8,0,17,60],
		["strip",-277,-181.9,1.65,0.376,0.036,-0.86,12.4,0,10,62],
		["square",27.4,-14,1.58,0.269,0.09,-1,14,0,11,54],
		["east",344,-89.71,1.637,0.69,0.042,0.74,13.171,0,10,55],
		["rail",-155,203.49,1.6,0.988,0.014,0.014,8.134,2,16,49],
		["wild",-204,221,1.45,-0.96,0.034,0.586,16.4,0,10,51]],
	20:[
		["wharf",329,155,1.67,0.966,0.048,0.56,13.015,0,9,58],
		["bank",323.4,255.27,1.663,0.892,0.034,0.168,16.1,1,17,59],
		["tides",322,195,18,0.16,-0.46,-0.953,11.3,1,18,59],
		["block",-209,-192,1.66,-1,-0.02,0.19,12.1,1,10,59],
		["chapel",-158,207,1.58,0.86,0.19,0.7,13.5,0,11,62]]
}

func compare():
	var flags=OS.get_cmdline_user_args()
	stamp="edgeA_" if flags.has("--before") else "edgeB_"
	if flags.has("--hd"):
		stamp="hd_"+stamp
		root.size=Vector2i(1920,1080)
		await t.wait_frames(6)
	for n in PLACES:
		var v=g.region.boroughs.plan_for(n)
		for a in PLACES[n]:
			var p=v.spot(Vector2(a[1],a[2]))
			if g.pawn.position.distance_to(p)>14.:await stage(p.x,p.z)
			if not flags.has("--before"):
				var scene=g.region.boroughs.places[n]
				var mat=g.region.cells[SurveyPlan.cell_at(p.x,p.z)].paint
				t.check(scene.beds.site==n and scene.copses.size()>0 and mat.get_shader_parameter("root_field")!=null,"loaded margin "+a[0])
			await frame(a[0],p,Vector3.UP*a[3],v.basis*Vector3(a[4],a[5],a[6]),a[7],a[8],a[9],a[10])
