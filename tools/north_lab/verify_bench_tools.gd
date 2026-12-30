extends "res://verify_mending.gd"

# Exercises real mouse press / hover / release in both drag directions.
func send_button(slot,down:bool,twice=false):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.double_click=twice
	e.position=g.ui.cells[slot].get_global_rect().get_center()
	g.ui._input(e)

func cancel_drag():
	var e=InputEventKey.new()
	e.keycode=KEY_ESCAPE;e.pressed=true
	g.ui._input(e)

func photo(label):
	if not photos:return
	await t.wait_frames(4)
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	t.check(pic.save_jpg(album+"/"+filter+label+".jpg",.98)==OK,"visible "+label)

func strings_fit(label):
	var ui=g.ui
	var face=ui.tips.get_theme_font("font")
	var size_=ui.tips.get_theme_font_size("font_size")
	var words=ui.tips.text.split("\n")
	var widest=0.
	for line in words:widest=maxf(widest,face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size_).x)
	print("CARE ",label,"  ",widest," / ",ui.tips.size.x,"  ",ui.tips.text.replace("\n","   "))
	t.check(widest<=ui.tips.size.x and words.size()<=2,"stable two lines "+label)

func costs():
	var term=w.bench
	var count=term.count
	var a=g.slots[STITCH]
	var b=g.slots[BRUSH]
	var r=g.slots[TARGET]
	var upper=kit.equipped("top")
	var prior=w.record()
	g.toggle_bag()
	g.ui.status()
	poke(a)
	t.check("双击修补" in g.ui.tips.text and "60%" in g.ui.tips.text,"explicit double-click target")
	var keep_tip=g.ui.tips.text
	send_button(a,true)
	poke("top")
	t.check("60%" in g.ui.tips.text and "剩 3 次" in g.ui.tips.text and "27%" in g.ui.tips.text,"estimate for jacket")
	strings_fit("shirt")
	var rail=g.ui.condition_strips["top"]
	t.check(g.ui.repair_bed.visible and g.ui.repair_fill.visible and "60%" in g.ui.ghost.text,"repair near cursor")
	t.check(is_equal_approx(rail[1].size.x+g.ui.repair_fill.size.x,roundf(rail[0].size.x*.60)),"predict level without mutating source bar")
	await photo("estimate")
	poke(r)
	t.check(not g.ui.repair_fill.visible and not g.ui.repair_bed.visible,"no advance for invalid kit")
	t.check("枪械修理包" in g.ui.tips.text and "不会消耗" in g.ui.tips.text,"textile cannot repair a weapon")
	poke(a)
	t.check(g.ui.tips.text==keep_tip,"leave prediction")
	poke("top")
	cancel_drag()
	t.check(not g.ui.repair_fill.visible and not g.ui.repair_bed.visible,"cancel clears forecast")
	t.check(not g.ui.dragging and w.record()==prior and term.count==count,"no charge or foley on cancel")
	t.drag(a,r)
	t.check("枪械修理包" in g.ui.tips.text and w.record()==prior and term.count==count,"invalid drop silent")
	t.drag(a,"top")
	t.check(w.value(upper)==60. and tools.charges[STITCH]==3 and term.current=="tailor0","sewing confirmed")
	strings_fit("after repair")
	await photo("restored")
	if photos:
		t.check(is_instance_valid(term.emitter) and term.emitter.bus==g.Pref.AUDIO.steps and term.emitter.stream==term.sample("tailor0"),"dedicated player and shared volume")
	send_button(a,true,true)
	t.check(w.value(upper)==100. and tools.charges[STITCH]==2 and term.current=="tailor1","double-click predicts same garment")
	var played=term.count
	t.drag(a,"top")
	t.check(played==term.count and tools.charges[STITCH]==2,"new cloth silent")
	send_button(r,true)
	poke(b)
	t.check("枪械修理包剩 2 次" in g.ui.tips.text and "60%" in g.ui.tips.text,"reverse order")
	strings_fit("reverse gun")
	t.check(g.ui.repair_fill.visible and "12%" in g.ui.ghost.text,"reads firearm when hovering a tool")
	var bounds=g.ui.bag.get_global_rect()
	for corner in [bounds.position+Vector2(1,2),bounds.end-Vector2(1,2)]:
		g.ui.predicted_drop(corner,b)
		t.check(bounds.encloses(g.ui.ghost.get_global_rect()) and bounds.encloses(g.ui.repair_bed.get_global_rect()),"fit cursor at "+str(corner))
	poke(b)
	await photo("weapon")
	send_button(b,false)
	t.check(w.value(TARGET)==60. and tools.charges[BRUSH]==2 and term.current=="brushkit0","weapon confirmed")
	g.lock="pickup"
	t.check("结束" in w.preview(BRUSH,TARGET) and not w.pair(BRUSH,TARGET),"in-progress action unavailable")
	g.lock=""
	t.drag(b,r)
	t.check(w.value(TARGET)==100. and term.current=="brushkit1","second brush")
	w.damage(TARGET,29.);g.ui.redraw_bag()
	send_button(b,true)
	poke(r)
	t.check("用完" in g.ui.tips.text and "100%" in g.ui.tips.text,"last charge forecast")
	strings_fit("last use")
	send_button(r,false)
	t.check(w.value(TARGET)==100. and g.slots[BRUSH]=="used" and term.current=="brushkit2","last metal use")
	w.damage(upper,88.)
	t.drag("top",a)
	t.check(term.current=="tailor2" and w.value(upper)==60. and tools.charges[STITCH]==1,"reverse shirt")
	t.drag(a,"top")
	t.check(term.current=="tailor0" and w.value(upper)==100. and g.slots[STITCH]=="used","tool exhausted")
	t.check(term.count==count+7,"one sound per repair")
	g.toggle_bag()
	w.restore({"upkeep":prior})
	t.check(not term.current and (not is_instance_valid(term.emitter) or not term.emitter.playing),"no repair after restore")

func run():
	await start("armory","service")
	g.running_tests=true;g.field_test=false
	f=g.guns;w=g.upkeep;kit=g.kit;tools=w.kits
	await calendar(6,704.)
	air.set_weather(g,0,true);g.zone.paint_sky()
	clean=g.slots.duplicate();keep=g.quick.duplicate()
	original=w.record();sole_copy=kit.soles.duplicate()
	for kind in ["tailor","brushkit"]:
		for i in 3:
			var key=kind+str(i)
			var stream=w.bench.sample(key)
			t.check(stream!=null and stream.get_length()>.85 and stream.get_length()<1.625 and not stream.loop and w.bench.sample(key)==stream,"cached solo cue "+key)
	fresh()
	give(STITCH);give(BRUSH);give(TARGET)
	w.damage(kit.equipped("top"),73.)
	w.damage(TARGET,88.)
	await costs()
	end()
