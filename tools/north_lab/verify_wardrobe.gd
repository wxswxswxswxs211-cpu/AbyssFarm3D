extends "res://verify_groom_cards.gd"
# Read back coverage on the actual skinned duplicate. A diagnostic
# override marks the buried part of the neck in red and the crown
# in blue. No depth bias, alternate animation or surrogate body.
const Index=preload("res://skin_checks.gd")
const MARK="""
shader_type spatial;
render_mode unshaded, fog_disabled;
// The upper placket has edge loops near 1.36 and 1.39 m. Use
// the lower pair to bound the entire V through torso flexion. Only
// skin attached to the visible neck within this aperture is allowed.
uniform bool open_v=false;
uniform float placket=1.405;
void fragment(){
	// UV2.x follows skin, not the jacket. On an oblique sprint
	// the sliver visible at the V tip can originate 63 mm off axis.
	// Measure the actual width of that visible opening in screen space.
	float floor_y=open_v?placket:1.405;
	ALBEDO=UV2.y<floor_y?vec3(1.,0.,0.):(UV2.y<1.448?vec3(1.,0.,UV2.y<1.405?.61:1.):vec3(0.,0.,1.));
}
"""
const WAIST="""
shader_type spatial;
render_mode unshaded, fog_disabled;
varying float y;
void vertex(){ y=UV2.y; }
void fragment(){ ALBEDO=y>.966?vec3(0.,1.,0.):vec3(.2); }
"""
const AREA=Vector2i(512,600)
const STEPS=[["idle",.01,.0],["stride/walk",.26,-.57],["stride/sprint",.28,.52],["stride/crouch",.8,-.37],["stride/air",.45,2.81],["idle",.12,3.13]]
var peak=0
var coverage=0
var sample_count=0
var belt=0

func suit(fat:bool,lined:bool,style=0):
	for key in g.kit.home:
		if g.slots[key] in ["top","pack","head","hands"]:g.slots[key]="used"
	g.slots["cloth1" if lined else "shirt"]="top"
	ui.draft.merge({"height":195 if fat else 155,"chest":4 if fat else 0,"weight":4 if fat else 0,"outfit":style,"coat":0},true)
	ui.yaw=0.
	ui.refresh_person()
	ui.toggle_focus(true)

# The open V above the jacket button and the ribbed neck legitimately
# show skin. Accept that rim only while it connects to the neck. Any
# detached patch or any point below the base of the V is a fault.
func closed_area(frame):
	var n=AREA.x*AREA.y
	var space=PackedByteArray()
	space.resize(n)
	var red=0
	var blue=0
	var green=0
	var solid=0
	var margin=PackedInt32Array()
	var tip=PackedInt32Array()
	for y in range(5,AREA.y-5):
		for x in range(12,AREA.x-12):
			var p=frame.get_pixel(x,y)
			if p.a>.8:solid+=1
			var i=y*AREA.x+x
			if p.g>.51 and p.r<p.g*.51 and p.b<p.g*.54:green+=1
			elif p.r>.5 and p.g<p.r*.35:
				if p.b>p.r*.38:
					space[i]=1
					margin.append(i)
					if p.b<p.r*.899:tip.append(i)
				else:red+=1
			elif p.b>.43 and p.r<p.b*.67 and p.g<p.b*.46:
				space[i]=2
				blue+=1
	var w=AREA.x
	var around=[-w-1,-w,-w+1,-1,1,w-1,w,w+1]
	var todo=PackedInt32Array()
	for i in margin:
		for d in around:
			if space[i+d]!=2:continue
			todo.append(i)
			space[i]=2
			break
	var cursor=0
	while cursor<todo.size():
		var i=todo[cursor]
		cursor+=1
		for d in around:
			var s=i+d
			if space[s]!=1:continue
			todo.append(s)
			space[s]=2
	# The lower aperture must narrow to a single point. The lower
	# pair of bind corners are 41 mm apart across a 1.11 m view.
	# Limit each exposed row to 22 pixels including raster rounding.
	var bounds={}
	for i in tip:
		var y=i/AREA.x
		var x=i%AREA.x
		var pair=bounds.get(y,Vector2i(x,x))
		bounds[y]=Vector2i(mini(pair.x,x),maxi(pair.y,x))
	for row in bounds.values():
		if row.y-row.x+1>22:red+=row.y-row.x+1
	return [red+margin.size()-todo.size(),blue,green,solid,margin.size(),red]

func motion(label:String,panel):
	var mark=ShaderMaterial.new()
	mark.shader=Shader.new()
	mark.shader.code=MARK
	mark.set_shader_parameter("open_v",panel)
	mark.set_shader_parameter("placket",1.374 if g.female else 1.359)
	var node=visible_copy(g.skin)
	var face=Index.surface(node,"Face")
	# Eliminate the red piping and green dye from the ID pass while
	# preserving the shirt's actual depth and the rig's weights.
	var shirt=Index.surface(node,"Shirt")
	var pigment=node.get_surface_override_material(shirt)
	var mask=StandardMaterial3D.new()
	mask.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mask.cull_mode=BaseMaterial3D.CULL_DISABLED
	mask.albedo_color=Color(.43,.43,.43)
	node.set_surface_override_material(shirt,mask)
	var samples=ui.room.msaa_3d
	var antialias=ui.room.screen_space_aa
	ui.room.msaa_3d=Viewport.MSAA_DISABLED
	ui.room.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	t.check(node and face>=0 and g.kit.coat_worn()==panel,"real actor and garment "+label)
	node.set_surface_override_material(face,mark)
	var trousers=Index.surface(node,"Shorts")
	var waist=ShaderMaterial.new()
	waist.shader=Shader.new()
	waist.shader.code=WAIST
	node.set_surface_override_material(trousers,waist)
	var rig=ui.display.find_children("*","Skeleton3D",true,false)[0]
	for i in STEPS.size():
		var step=STEPS[i]
		if not ui.anim.has_animation(step[0]):
			t.check(false,"missing "+step[0])
			continue
		ui.anim.play(step[0],0.)
		ui.anim.seek(step[1]*ui.anim.get_animation(step[0]).length,true)
		ui.anim.pause()
		ui.stage.rotation.y=step[2]
		await t.wait_frames(2)
		var centre=rig.to_global(rig.get_bone_global_pose(rig.find_bone("neck_01")).origin)
		ui.camera.position=Vector3(centre.x,centre.y-.19,4.)
		ui.camera.size=1.11
		await t.wait_frames(2)
		await RenderingServer.frame_post_draw
		var frame=ui.room.get_texture().get_image()
		var stats=closed_area(frame)
		var red=stats[0]
		var blue=stats[1]
		var green=stats[2]
		var solid=stats[3]
		var code=label+"_"+str(i)
		peak=max(peak,red)
		coverage+=red
		belt+=green
		sample_count+=1
		if red>0 or green>0 or i==0 or (blue<395 and i<4):
			frame.save_png(proof_path("detect_"+code))
			print("PIXELS ",code," exposed ",red," upper ",blue," subject ",solid," waist ",green," rim ",stats[4]," low ",stats[5])
		t.check(solid>24000 and (i>=4 or blue>395),"subject in frame "+code)
		if not previous:
			t.check(red==0,"covered below collar "+code)
			t.check(green==0,"waistband inside hem "+code)
	ui.room.msaa_3d=samples
	ui.room.screen_space_aa=antialias
	node.set_surface_override_material(shirt,pigment)
	node.set_surface_override_material(face,null)
	node.set_surface_override_material(trousers,null)

func run():
	var flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not flags.has("--fitting"):quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(10)
	g.set_physics_process(false)
	ui=g.studio()
	previous=flags.has("--before")
	quick=flags.has("--quick")
	prefix="classic_" if previous else "thread_"
	for sex in 2:
		ui.select_person(sex)
		for origin in 2:
			ui.select_person(sex)
			ui.select_person(ui.selected,origin)
			await process_frame
			for cut in 2:
				var id=str(sex,origin,"_",cut)
				suit(false,cut==1)
				ui.room.size=RES
				await shot(id+"_front",-.11,{},.669,-.292)
				await shot(id+"_back",2.67,{},.658,-.276)
				if flags.has("--stills"):continue
				ui.room.size=AREA
				await motion(id+"_lean",cut==1)
				if not quick:
					suit(true,cut==1)
					await motion(id+"_full",cut==1)
	print("MASK ",sample_count," frames, ",coverage," exposed pixels, peak ",peak,", waist ",belt)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(int(t.errors!=0))
