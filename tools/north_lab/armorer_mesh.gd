extends "res://bench_rest.gd"

const Hush=preload("res://quiet_parts.gd")
const Imported=preload("res://refit_arms.gd")
func list_all():return Book.model_ids()+["eagle","pistol","awm","barrett","mag9","e_mag","a_mag","b_mag","e_box","a_box","b_box","ammo9","buck12","bird12","slug12"]
func build(z,selected=[],shaded=true):
	treat(z)
	var billet=preload("res://case_billet.gd").new()
	for id in (selected if selected else list_all()):
		if id in Hush.PARTS:
			Hush.new().build(z,[id],shaded)
			continue
		if id in Imported.IDS:
			Imported.new().from_rest(z,id,shaded)
			continue
		if shaded and billet.fetch(id,self):
			save(z,id)
			continue
		key=id
		polish_now=key in ["ns_gold","ns_silver","ns_engraved","ns_revolver"]
		node=Node3D.new()
		begin()
		if id=="eagle":desert(id)
		elif id in ["awm","barrett"]:precision(id=="barrett")
		elif id=="pistol":
			design=["K9","auto","walnut",214]
			family="auto"
			cut="duty"
			paint=PALETTES.walnut
			length_=214.
			material_index=GRAIN
			sidearm()
		elif id=="e_mag":eagle_clip()
		elif id in Book.GUNS:
			design=Book.GUNS[id]
			family=Book.action(id)
			cut=design[Book.DETAIL]
			paint=PALETTES[design[Book.FINISH]]
			length_=float(design[Book.SPAN])
			material_index=GRAIN if design[Book.FINISH] in ["walnut","cedar","amber","russet"] else HIDE
			if family=="eagle":desert(id)
			elif Book.hand(id):sidearm()
			elif key in ["ns_m249","ns_pkm"]:belt_family()
			elif family=="ar":ar_family()
			elif family=="battle":wide_family()
			elif family=="smg":small_action()
			elif family=="ak":east_family()
			elif family=="bull":closed_family()
			elif family=="marks":long_mark()
			elif family in ["bolt","field","lever"]:hunter()
			elif family in ["single","twin"]:breech()
			elif family in ["gas","pump"]:marsh()
			elif family=="bow":arbalest()
			else:push_error("no case for "+str(key))
		elif id=="carton_quarrel":quiver()
		elif id in LOTS:pack_lot(id)
		else:magazine(id,false)
		if geo:close_piece("Body")
		if shaded:preload("res://case_horizon.gd").apply(id,node)
		save(z,id)
