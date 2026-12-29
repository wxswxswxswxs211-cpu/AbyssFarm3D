extends "res://verify_city_thread.gd"
func push(b,at):
	var arr=PackedFloat32Array()
	var bind=b.fit.book.skin
	for id in bind.get_bind_count():
		var j=bind.get_bind_bone(id)
		if j<0:j=b.sk.find_bone(bind.get_bind_name(id))
		var q=b.sk.get_bone_global_pose(j)*bind.get_bind_pose(id)
		for a in [q.basis.x,q.basis.y,q.basis.z,q.origin]:
			arr.append(a.x);arr.append(a.y);arr.append(a.z)
	at.store_buffer(arr.to_byte_array())

func arrays(a,file):
	var f=FileAccess.open(album.path_join(file+".bin"),FileAccess.WRITE)
	f.store_32(a[0].size())
	f.store_buffer(a[Mesh.ARRAY_VERTEX].to_byte_array())
	f.store_buffer(a[Mesh.ARRAY_BONES].to_byte_array())
	f.store_buffer(a[Mesh.ARRAY_WEIGHTS].to_byte_array())
	f.store_buffer(a[Mesh.ARRAY_COLOR].to_byte_array())
	f.store_buffer(a[Mesh.ARRAY_INDEX].to_byte_array())
	f.close()

func run():
	if album.is_empty() or not "--hem-test" in OS.get_cmdline_user_args() or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	mount()
	for row in [0,1,3,4,5,6]:
		var b=actor(Street.LANDMARKS.keys()[row],0 if row<2 else 1)
		var f=FileAccess.open(album.path_join("walk"+str(row)+".bin"),FileAccess.WRITE)
		t.check(b.fit.book.skin.get_bind_count()==60,"skin width "+str(row))
		for n in 3:
			b.fit.show_level(n)
			arrays(b.fit.over.mesh.surface_get_arrays(0),"panel"+str(row)+str(n))
			arrays(b.fit.frames[0].mesh.surface_get_arrays(0),"shell"+str(row)+str(n))
		for action in ["idle","chase","strike","stagger","dead"]:
			for i in 24:
				b.pose(action,float(i)/23.,1. if action=="chase" else .0,.031)
				push(b,f)
		f.close()
		clear()
	stage.free()
	await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if not t.errors else 1)
