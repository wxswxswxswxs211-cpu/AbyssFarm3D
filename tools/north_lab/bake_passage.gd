extends SceneTree
const W=preload("res://west_layout.gd")
const C=preload("res://city_blocks.gd")
const Paths=preload("res://city_passage.gd")
func _initialize():
	W.setup()
	var audit=OS.get_cmdline_user_args().has("--verify")
	for v in [C.sea(),W.neighbourhood]:
		var mesh=preload("res://city_gutter.gd").new()
		mesh.layout(v)
		if not mesh.bake(v.index,audit):
			push_error("Rebuild pavement "+str(v.index));quit(1);return
		print("STREET ",v.index," cross ",mesh.cross.size()," layers ",mesh.counts," sectors ",mesh.trays.size())
		var work=Paths.new()
		var trees=[]
		if v.index==C.WEST:
			for row in W.trees:trees.append(row[0])
		var plot=work.paint(v,trees)
		var file=Paths.asset(v.index)
		print("PATINA ",v.index," paths ",work.count," corners ",work.junctions," bays ",Paths.bays(v).size()," ",plot.get_size())
		if audit:
			if plot.get_data()!=Image.load_from_file(file).get_data():push_error("Rebuild "+file);quit(1);return
		elif plot.save_png(file)!=OK:quit(1);return
	quit()
