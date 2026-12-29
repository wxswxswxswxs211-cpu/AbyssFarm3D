extends "res://verify_field_route.gd"

const Pref=preload("res://north_options.gd")
const FRAME=Rect2(0,0,1366,768)
const Band=preload("res://status_band.gd")

func capture(tag):
	if photos:await t.snap("field_"+tag)

func run():
	if not OS.get_cmdline_user_args().has("--armory") or FileAccess.file_exists(Pref.PATH) or album.is_empty():
		quit(2);return
	var old=Pref.factory()
	old.mouse=125
	for value in [1,0,null,"broken"]:
		old["radar"]=value
		var checked=Pref.validate({"version":1,"options":old})
		t.check(checked.size()==Pref.factory().size() and checked.mouse==125 and not checked.has("radar"),"obsolete option ignored "+str(value))
	old.radar=1
	var data=JSON.stringify({"version":1,"options":old})
	var f=FileAccess.open(Pref.PATH,FileAccess.WRITE)
	f.store_string(data)
	f.close()
	await start("armory","field")
	g.pawn.show();g.first=false
	g.frames=571
	g.note_time=0.
	var ui=g.ui
	var band=ui.condition
	t.check(g.pref.mouse==125 and not g.pref.has("radar") and FileAccess.get_file_as_string(Pref.PATH)==data,"old profile remains intact, map absent")
	t.check(Pref.PAGES[1].size()==6 and Pref.PAGES[1][-1][0]=="reticle","no map toggle on display tab")
	t.check(not ui.atlas.visible and ui.atlas.plan is RefCounted and not ui.atlas.plan is CanvasItem,"only an on-demand sheet can draw geography")
	t.check(band.is_inside_tree() and FRAME.encloses(band.get_rect()) and band.get_rect().position.y>680,"meters stay below scenery")
	t.check(Band.masks.size()==5 and Band.figures.size()==4,"cached five indicators and four poses")
	for row in Band.masks:
		for item in row:t.check(item.get_size()==Vector2(96,96),"stamp lives at 3x")
	t.head(g.START,0,-.108)
	for i in 4:
		g.run=i==1
		g.play.stance=maxi(i-1,0)
		ui.status()
		t.check(band.pose==i and not ui.atlas.visible,"stance has no navigation overlay "+str(i))
	g.run=false;g.play.stance=0
	g.prompts=g.action_hint("")
	ui.status()
	t.check(ui.prompt.text=="" and not ui.help.visible,"routine gun tutorial clears")
	await capture("street")
	g.prompts="F    打开木柜"
	g.hp=14;g.energy=9.8;g.food=19;g.hydration=5
	g.kit.temperature=34.5
	g.play.stance=1
	g.frames+=1
	ui.status()
	t.check(band.pose==2 and band.values==[14,9,5,19] and band.warmth==345 and band.changes==[-1,-1,-1,-1],"cold, hungry and tired")
	t.check(ui.prompt.text==g.prompts and ui.prompt.get_rect().end.y<ui.msg.position.y,"context target stays readable")
	await capture("alert")
	g.frames+=90
	ui.status()
	t.check(band.changes==[0,0,0,0],"short trend expires")
	g.hp=80;g.energy=70;g.food=56;g.hydration=86;g.kit.temperature=37.9
	g.play.stance=0
	ui.status()
	t.check(band.warmth==379 and band.changes==[1,1,1,1],"heat, recovery and rehydration")
	g.prompts="Tab 车内空间    F    打开后备箱    G 取出木箱    长按 F    拆卸车轮"
	ui.status()
	await capture("actions")
	g.prompts=""
	g.toggle_bag();ui.status()
	t.check(not band.is_visible_in_tree() and ui.summary_panel.values==band.values and ui.summary_panel.is_visible_in_tree(),"inventory only shows numeric version")
	t.check(not ui.buttons.light.visible and not ui.buttons.log.visible,"no unsolicited fuel controls")
	for i in 5:
		var plate=ui.plates[i]
		t.check(plate.get_rect()==ui.cells["q"+str(i)].get_rect() and not plate.get_rect().intersects(ui.summary_panel.get_rect()),"quick access stays put "+str(i))
	g.toggle_bag();ui.status()
	g.slots["paper"]="world"
	g.play.map_toggle()
	t.check(not ui.atlas.visible and ui.hud.visible,"no paper before pickup")
	g.slots.paper="p39"
	g.play.map_toggle()
	t.check(ui.atlas.visible and not ui.hud.visible and ui.atlas.plan.trees.size()>100,"paper shares original geometry")
	await capture("sheet")
	g.play.map_toggle()
	t.check(not ui.atlas.visible and ui.hud.visible and band.is_visible_in_tree(),"closed paper leaves the field clear")
	for state in [true,false]:
		g.portrait=state
		ui.status()
		t.check(band.visible!=state and not ui.atlas.visible,"portrait "+str(state))
	for state in [true,false]:
		g.frozen=state
		ui.status()
		t.check(ui.pause.visible==state and ui.hud.visible!=state and not ui.atlas.visible,"pause "+str(state))
	end()
