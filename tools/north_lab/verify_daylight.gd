extends "res://verify_north_light.gd"
# Capture matching native-resolution views and GPU frame times.
# Never write into the player's window preferences or save directory.
func compare():
	var flags=OS.get_cmdline_user_args()
	stamp="prior_" if flags.has("--before") else "tone_"
	if flags.has("--hd"):
		stamp="wide_"+stamp
		root.size=Vector2i(1920,1080)
		await t.wait_frames(8)
		t.check(root.size==Vector2i(1920,1080),"native HD frame")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	await super.compare()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),false)

func picture(key):
	if DisplayServer.get_name()=="headless":return
	if key in ["d_palm","h_flats","f_lobby","i_car","n_orchard","k_west","b_studio"]:
		var gpu=[]
		var cpu=[]
		var tick=root.get_viewport_rid()
		for i in 28:
			await RenderingServer.frame_post_draw
			if i>=16:
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(tick))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(tick))
		cpu.sort();gpu.sort()
		print("COST ",key," cpu %.3f gpu %.3f draws %d prim %d"%[cpu[6],gpu[6],root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
	await super.picture(key)
