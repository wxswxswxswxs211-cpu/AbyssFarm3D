extends RefCounted

func fabric(body,part,piece):
	for i in body.mesh.get_surface_count():
		if body.mesh.surface_get_material(i).resource_name!=part:continue
		var mat=body.get_active_material(i)
		if not mat is ShaderMaterial:return false
		return mat.get_shader_parameter("winter_piece")==piece and mat.get_shader_parameter("uniform_skin")== (piece==0) and not mat.get_shader_parameter("mapped_skin")
	return false

func run(t):
	var g=t.g
	var who=g.identity
	var original=[who.style,who.fitted,g.female,g.slots,g.active,g.looks.profiles,g.kit.wet]
	g.looks.profiles=g.looks.profiles.duplicate(true)
	g.kit.wet=g.kit.wet.duplicate()
	g.active=""
	who.fitted=true
	for id in [0,1]:
		var style=who.choose(id)
		style.skin=4
		who.use_style(style)
		var label=who.display_name(id)
		g.slots=g.play.defaults.items.duplicate()
		g.slots.merge({"winter_pants":"p1","cloth1":"p2"},true)
		g.kit.wet.winter_pants=0.
		g.actor_change()
		var legs=g.skin.find_blend_shape_by_name("BareLegs")
		var top=g.skin.find_blend_shape_by_name("Summer")
		t.check(legs>=0 and fabric(g.skin,"Shin",0) and g.skin.get_blend_shape_value(legs)==1.,"bare calves in shorts "+label)
		t.check(g.move_item("winter_pants","legs") and fabric(g.skin,"Shin",1) and fabric(g.skin,"Shorts",1) and fabric(g.skin,"Forearm",0),"lined trousers without skin tint or long sleeves "+label)
		t.check(legs>=0 and g.skin.get_blend_shape_value(legs)==0. and g.skin.get_blend_shape_value(top)==1.,"calf silhouette independent of shirt "+label)
		g.toggle_bag()
		var path=g.actor.get_path_to(g.skin)
		var preview=g.ui.mannequin.get_node(path)
		t.check(fabric(preview,"Shin",1) and fabric(preview,"Shorts",1) and preview.mesh==g.skin.mesh,"bag shows matching cuffs and knees "+label)
		var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
		t.check(g.move_item("cloth1","top") and fabric(g.skin,"Forearm",2) and fabric(hands,"Forearm",2) and fabric(hands,"Gloves",0),"coat cuffs stop at the hands on both rigs "+label)
		t.check(g.move_item("trousers","legs") and fabric(g.ui.mannequin.get_node(path),"Shin",0) and fabric(g.skin,"Shin",0) and fabric(g.skin,"Forearm",2),"removing trousers restores shorts in bag and world "+label)
		t.check(legs>=0 and g.skin.get_blend_shape_value(legs)==1. and g.skin.get_blend_shape_value(top)==0.,"coat alone leaves bare calves "+label)
		g.toggle_bag()
	who.use_style(who.choose(10))
	g.actor_change()
	var covered=0
	g.move_item("winter_pants","legs")
	for body in who.bound:
		for side in ["Left","Right"]:
			for part in [" Calf"," Thigh"]:
				if fabric(body,"Rescue_"+side+part,1):covered+=1
	t.check(covered==4,"scout uses its four independent leg panels")
	who.style=original[0];who.fitted=original[1];g.female=original[2]
	g.slots=original[3];g.active=original[4];g.looks.profiles=original[5];g.kit.wet=original[6]
	g.actor_change()
