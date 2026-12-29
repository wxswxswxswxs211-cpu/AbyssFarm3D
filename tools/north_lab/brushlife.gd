extends "res://field_guide.gd"
# All three bird types share shoulder and leg pivots; the cock has
# a longer neck, iridescent gorget, white collar and barred tail.
var plumage=preload("res://plumage.gd").new()
var flights:AnimationLibrary

func build(species):
	if species=="squirrel":preload("res://red_squirrel.gd").new().build(animal)
	elif species in ["beetle","fly"]:scavenger(species=="fly")
	else:plumage.build(animal,species)

func corvid():
	var bird=model("rook")
	if not flights:flights=preload("res://wingbeat.gd").clips(bird)
	var ap=AnimationPlayer.new()
	bird.add_child(ap)
	ap.name="Flight"
	ap.add_animation_library("",flights)
	return bird

func scavenger(fly):
	joint("Hull")
	if fly:
		oval(O,Vector3(.004,.0035,.0065),"212c2a")
		for s in [-1,1]:
			feather(O,Vector3(s*.008,.002,.01),Vector3(.003,.0,-s*.002),Y,"9faca9","737e7f")
	else:
		oval(Y*.004,Vector3(.009,.005,.021),"5f3521","261e16",6,4)
		oval(Y*.004-Z*.014,Vector3(.008,.005,.009),"402119")
		for s in [-1.,1.]:
			stem(Vector3(s*.004,.006,-.018),Vector3(s*.019,.008,-.039),.00095,0.,INK,4)
			for i in 3:stem(Vector3(s*.005,.004,.01*i-.011),Vector3(s*.016,.001,.016*i-.016),.002,0.,BLACK,4)
