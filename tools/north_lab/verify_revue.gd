extends "res://verify_fever_fits.gd"
const Cast=Fight.Mirth

func run():
	if not OS.get_cmdline_user_args().has("--revue") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	prefix="stage_";mount()
	var couple=[]
	for j in 2:
		var b=actor(["mirth_bandstand","mirth_balcony"][j],j,Vector3((j-.5)*.86,0,0))
		b.fit.show_level(0)
		b.rotation.y=(j-.5)*.47
		couple.append(b)
	await view("hosts",Vector3(.0,.934,.0),Vector3(0,1.06,-3.51),31.5)
	for p in [.08,.232,.44,.80]:
		for b in couple:b.pose("howl",p,.0,.03)
		await view("call"+str(roundi(100*p)),Vector3(0,1.285,.04),Vector3(0,1.37,-2.98),22.)
	clear()
	for id in Cast.COSTUMES:
		var k=Cast.COSTUMES[id]-Cast.BANDLEADER
		var b=actor(id,k)
		t.check(b.combat.laughing(),id+" call")
		t.check(b.fit.female==bool(k) and b.fit.avenue==Cast.COSTUMES[id] and b.fit.materials[0].get_shader_parameter("avenue")==b.fit.avenue,id+" body and material")
		var index=b.fit.mandible
		var counts=[]
		for tier in [0,1,2,0]:
			b.fit.show_level(tier)
			var lo=90.;var hi=0.
			var faces=0
			for part in b.fit.frames+[b.fit.over]:
				if is_instance_valid(part) and part.visible and part.mesh!=null:
					faces+=part.mesh.surface_get_array_index_len(0)/3
			counts.append(faces)
			for frame in 121:
				b.pose("howl",frame/120.,.0,Cast.DURATION[k]/120.)
				var angle=rad_to_deg(b.fit.jaw_rest.angle_to(b.sk.get_bone_pose_rotation(index)))
				lo=minf(lo,angle);hi=maxf(hi,angle)
			t.check(lo<3. and hi>21. and hi<29.,id+" jaw range at "+str(tier)+" = %.1f / %.1f"%[lo,hi])
		t.check(counts[0]>counts[1] and counts[1]>counts[2] and counts[0]==counts[3],id+" stable LOD faces "+str(counts))
		b.free()
	clear();stage.free();await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
