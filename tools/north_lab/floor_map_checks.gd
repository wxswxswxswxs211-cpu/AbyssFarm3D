extends RefCounted
const NORTH=preload("res://housing_chart.gd")

func run(t):
	var g=t.g
	var here=g.pawn.position
	var sheet=g.ui.atlas
	var state=[sheet.northbound,sheet.browse,sheet.region_page,sheet.visible]
	t.check(NORTH.distance_along(NORTH.HUT_SITE)==187 and NORTH.distance_along(3)==232 and NORTH.distance_along(5)==420,"hut spur leaves bend and residential mileages unchanged")
	g.pawn.position=NORTH.Hut.DOOR+Vector3(2.,0.,0.)
	sheet.region_page=false
	sheet.show()
	sheet.page_input(KEY_HOME)
	await t.wait_frames(2)
	t.check(sheet.nearest()==NORTH.HUT_SITE and sheet.followed_level()==0 and NORTH.level_at(g.pawn.position)==0,"warming hut has a street-level paper map")
	var stove=g.life.stoves[10]
	t.check(NORTH.Hut.BOUNDS.has_point(Vector2(stove.p.x,stove.p.z)),"road hut stove retains its save index")
	var burning=stove.on
	stove.on=not burning
	t.check(sheet.plan.hut_stove.on==stove.on and is_same(sheet.plan.hut_stove,stove),"changing the hut flame refreshes paper data without moving")
	stove.on=burning
	t.check(sheet.plan.hut_stove.on==burning,"paper tracks restored stove state")
	sheet.page_input(KEY_LEFT)
	t.check(sheet.browse==2,"previous hut landmark is the pylon")
	sheet.page_input(KEY_RIGHT)
	t.check(sheet.browse==NORTH.HUT_SITE,"next after pylon previews west entrance")
	sheet.page_input(KEY_RIGHT)
	t.check(sheet.browse==3,"next after hut is the west bend")
	var door=Vector3(NORTH.DOOR.x,0.,NORTH.DOOR.y)
	t.check(NORTH.level_at(door+Vector3(0,3.2,.8))==0,"height beside building cannot open an indoor plan")
	t.check(NORTH.level_at(door+Vector3(-1.12,1.7,-5.7))==1,"jump near bottom step keeps entrance floor")
	t.check(NORTH.level_at(door+Vector3(-1.12,1.96,-8.1))==2,"stair plan changes at upper part of flight")
	t.check(NORTH.level_at(door+Vector3(-1.12,0,-9.9))==1,"ground underneath landing remains on first floor")
	g.pawn.position=door+Vector3(5.,0.,-8.9)
	sheet.region_page=false
	sheet.show()
	sheet.page_input(KEY_HOME)
	await t.wait_frames(2)
	t.check(NORTH.level_at(g.pawn.position)==1 and sheet.inset.visible and sheet.followed_level()==1,"street and paper agree on ground floor")
	var previous=sheet.here()
	g.pawn.position.y=3.2
	# Reopening the paper from a save can change Y alone, at identical X/Z.
	sheet.hide()
	sheet.show()
	await t.wait_frames(2)
	t.check(sheet.here()==previous and NORTH.level_at(g.pawn.position)==2 and sheet.followed_level()==2,"floor-only move refreshes paper")
	sheet.page_input(KEY_END)
	t.check(not sheet.northbound and sheet.browse==0 and sheet.followed_level()==0,"End can leave an indoor plan for the south line")
	sheet.page_input(KEY_END)
	sheet.page_input(KEY_LEFT)
	t.check(sheet.browse==5 and sheet.followed_level()==0,"landmark preview keeps full neighbourhood context")
	sheet.page_input(KEY_HOME)
	sheet.page_input(KEY_PAGEUP)
	t.check(sheet.region_page and sheet.followed_level()==0,"region insert supersedes the house detail")
	sheet.page_input(KEY_PAGEDOWN)
	t.check(sheet.browse==-1 and sheet.followed_level()==2 and g.pawn.position==door+Vector3(5.,3.2,-8.9),"return to second floor without moving")
	g.pawn.position=here
	sheet.visible=state[3]
	sheet.northbound=state[0]
	sheet.browse=state[1]
	sheet.region_page=state[2]
	sheet.inset.visible=not sheet.region_page
	sheet.queue_redraw()
