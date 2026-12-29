extends SceneTree
# Probe detail inside each former pixel block. A fixed colour per block
# or a nearest-upscaled smaller target now fails the regression. The
# high-contrast diagonal should move a single screen pixel at a time.
const Plate=preload("res://north_light.gd")
var count=0
var errors=0
var room=SubViewport.new()
var cam=Camera3D.new()

func check(ok,label):
	count+=1
	if not ok:errors+=1
	print("PASS " if ok else "FAIL ",label)

func _initialize():call_deferred("study")

func solid(col,at,shape,angle):
	var b=MeshInstance3D.new()
	b.mesh=BoxMesh.new();b.mesh.size=shape
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=col
	b.material_override=mat
	b.rotation.z=angle;b.position=at
	room.add_child(b)

func read_plate(size,pitch,studio):
	room.size=size
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	var a=room.get_texture().get_image()
	var within=0
	var across=0
	var shadow=0
	var labels={}
	for y in range(pitch,size.y-pitch,pitch):
		for x in range(pitch,size.x-pitch,pitch):
			var p=a.get_pixel(x,y)
			if p.a<.4:continue
			var q=a.get_pixel(x+pitch-1,y+pitch-1)
			var r=a.get_pixel(x+pitch,y+pitch)
			if q.a>.6 and absf(p.get_luminance()-q.get_luminance())>.035:within+=1
			if absf(p.get_luminance()-r.get_luminance())>.041:across+=1
			if p.get_luminance()<.235 and p.get_luminance()>.022:
				labels[p.to_rgba32()]=true
				shadow+=1
	var info=str(size)+" / "+str(pitch)
	print("CELL ",info," inside ",within," boundary ",across," shades ",labels.size())
	check(a.get_size()==size and across>size.y/(2*pitch) and within>across*.25,"resolved within old cells "+info)
	var steps=0
	var previous=-1
	var seen=0
	var dx=int(size.y*.206)
	var mid=size.x/2
	# The ivory stripe rests above the six darker swatches at z=.12.
	for x in range(mid-dx,mid+dx):
		var y0=roundi((.5+.21/cam.size)*size.y-(x-mid)*tan(.26))
		var line=-1
		for y in range(y0-ceili(.008*size.y),y0+ceili(.008*size.y)):
			var c=a.get_pixel(x,y)
			if c.a>.66 and c.get_luminance()>.739:
				line=y
				break
		if line>=0:
			seen+=1
			if previous==line+1:steps+=1
		previous=line
	print("LINE ",info," single pixel advances ",steps," / ",seen)
	check(seen>dx*1.92 and steps>dx*.39,"one-pixel diagonal "+info)
	check(shadow>90 and labels.size()>=3,"dark shades retained "+info)
	if studio:
		check(a.get_pixel(2,2).a<.001 and a.get_pixel(size.x>>1,size.y>>1).a>.999,"model cut-out and clear corner "+info)

func study():
	if not OS.get_environment("NORTH_QA_PROOF") or DisplayServer.get_name()=="headless":quit(2);return
	room.own_world_3d=true;room.transparent_bg=true
	room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(room);room.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=2.64
	cam.position.z=4.
	cam.environment=Environment.new()
	cam.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	cam.environment.tonemap_exposure=.94
	var frame=Plate.fit(cam)
	check(room.screen_space_aa==Viewport.SCREEN_SPACE_AA_SMAA and room.use_debanding,"native camera edge treatment")
	for n in 8:
		var tone=[Color("101924"),Color("212429"),Color("242c32"),Color("40383c"),Color("888780"),Color("cc3431"),Color("bd896e"),Color("afb2c4")][n]
		solid(tone,Vector3((n-3.5)*.192,.064*n-.22,0.),Vector3(.237,1.32,.02),-.32)
	solid(Color("eae1cd"),Vector3(0.,-.21,.12),Vector3(1.36,.017,.01),.26)
	for pair in [[Vector2i(1280,720),2],[Vector2i(1366,768),2],[Vector2i(1920,1080),3],[Vector2i(2560,1440),4],[Vector2i(3840,2160),6]]:
		await read_plate(pair[0],pair[1],false)
	frame.free()
	room.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	Plate.studio(room,cam)
	check(room.msaa_3d==Viewport.MSAA_4X,"four studio coverage samples")
	for v in [Vector2i(478,560),Vector2i(346,482)]:await read_plate(v,2,true)
	room.queue_free()
	for i in 3:await process_frame
	print("RESULT ",count," checks, ",errors," failures")
	quit(1 if errors else 0)
