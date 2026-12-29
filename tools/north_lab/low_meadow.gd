extends RefCounted
# A small radius of visible herb layers. No collision, no attachment to
# inventory shrubs and no extra AI or weather RNG. Each 20 m patch is
# generated from its address and evicted with both vegetation layers.
const Turf=preload("res://field_herbs.gd")
const Survey=preload("res://herb_survey.gd")
const GRID=Survey.GRID
const RANGE=4
const PIPELINE=2
const MARKER=Vector2i(80000,80000)
var plant:ShaderMaterial
var mesh:ArrayMesh
var basecoat:ShaderMaterial
var short_clumps:ArrayMesh
var courts=PackedByteArray()
var turf={}
var root:Node3D
var shade=FastNoiseLite.new()
var samples={}
var queue=[]
var pending={}
var wanted={}
var patch_cell=MARKER
var last_frame=-1
var last_phase=-1.
var current_weather=Vector4(-1.,0.,0.,0.)

func setup(g):
	root=Node3D.new()
	root.name="LowMeadows"
	g.zone.add_child(root)
	plant=Turf.dress(g.zone.materials,Turf.Site.COUNTRY)
	shade.seed=29097
	shade.frequency=.127
	shade.fractal_octaves=3
	mesh=g.zone.woods.sward
	short_clumps=Turf.lawn()
	basecoat=ShaderMaterial.new()
	basecoat.shader=Shader.new()
	basecoat.shader.code=FileAccess.get_file_as_string("res://short_grass.gdshader")

func close():
	for task in pending.values():task.finish()
	pending.clear()
	wanted.clear()
	queue.clear()
	patch_cell=MARKER

func grow(key:Vector2i,field:PackedFloat32Array,low=false):
	if field.is_empty():
		if not low:samples[key]=null
		return
	var draw=MultiMeshInstance3D.new()
	var multi=MultiMesh.new()
	multi.mesh=short_clumps if low else mesh
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_custom_data=true
	multi.instance_count=field.size()/16
	multi.buffer=field
	draw.multimesh=multi
	draw.name=("Ground_%d_%d" if low else "Meadow_%d_%d")%[key.x,key.y]
	draw.position=Vector3(key.x,0.,key.y)*GRID
	draw.material_override=basecoat if low else plant
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.visibility_range_end=61. if low else 84.
	draw.extra_cull_margin=.32
	root.add_child(draw)
	if low:turf[key]=draw
	else:samples[key]=draw

func request(g):
	var a=Vector2(g.pawn.position.x,g.pawn.position.z)
	var next=Vector2i((a/GRID).floor())
	if next==patch_cell:return
	patch_cell=next
	wanted.clear()
	queue.clear()
	for key in samples.keys():
		if (key-next).length_squared()<=25.:continue
		if samples[key]:samples[key].free()
		if turf.has(key):
			turf[key].free()
			turf.erase(key)
		samples.erase(key)
	for i in range(-RANGE,RANGE+1):
		for j in range(-RANGE,RANGE+1):
			var key=next+Vector2i(i,j)
			if samples.has(key) or i*i+j*j>18:continue
			var distance=a.distance_squared_to((Vector2(key)+Vector2(.5,.5))*GRID)
			wanted[key]=true
			queue.append([distance,key])
	queue.sort_custom(func(a0,b):return a0[0]>b[0])

func step(g):
	request(g)
	if queue.is_empty() and pending.is_empty():return
	var frame=Engine.get_process_frames()
	if frame==last_frame:return
	last_frame=frame
	for key in pending.keys():
		if not wanted.has(key) and pending[key].done():
			pending[key].finish()
			pending.erase(key)
	if queue.is_empty():return
	# Moving by 20 m reorders the work queue. A finished, still wanted
	# patch may no longer be first. Drain any such job before scheduling
	# more to avoid leaving all worker slots occupied indefinitely.
	for i in range(queue.size()-1,-1,-1):
		var key=queue[i][1]
		if not pending.has(key) or not pending[key].done():continue
		var plants=pending[key].finish()
		var low=pending[key].low
		pending.erase(key)
		queue.remove_at(i)
		wanted.erase(key)
		grow(key,plants)
		grow(key,low,true)
		break
	for i in range(queue.size()-1,-1,-1):
		if pending.size()>=PIPELINE:break
		var key=queue[i][1]
		if pending.has(key):continue
		var task=Survey.new(g.region,key,shade)
		pending[key]=task
		task.start()

func weather(g):
	var sky=g.zone.shift
	var setting=Vector4(sky.season,sky.snow_depth,sky.wetness,sky.overcast)
	var phase=g.zone.woods.growth(sky)
	if setting==current_weather and last_phase==phase:return
	last_phase=phase
	plant.set_shader_parameter("growth",phase)
	basecoat.set_shader_parameter("growth",phase)
	basecoat.set_shader_parameter("climate",setting)
	current_weather=setting
	plant.set_shader_parameter("climate",setting)
	root.visible=sky.snow_depth<.326
