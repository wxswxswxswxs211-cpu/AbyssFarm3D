extends RefCounted

# One moving eye, one fixed aperture. The real pose remains in the main
# World3D, including the item on its actual bone and the moving magazine.
const HALL=1<<17
const BODY=1<<18
const WIDTH=5.76
const HEIGHT=2.88
var window:SubViewport
var eye:Camera3D
var panel:MeshInstance3D
var centre:Vector3
var ready=false

func build(g,parent,at):
	centre=parent.to_global(at)
	panel=MeshInstance3D.new()
	panel.name="SilveredGlass"
	panel.mesh=QuadMesh.new()
	panel.mesh.size=Vector2(WIDTH,HEIGHT)
	panel.position=at
	panel.rotation.y=PI
	panel.layers=1
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panel)
	window=SubViewport.new()
	window.name="ReflectedRoom"
	window.size=Vector2i(1536,768)
	window.gui_disable_input=true
	window.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	window.msaa_3d=Viewport.MSAA_2X
	g.add_child(window)
	eye=Camera3D.new()
	window.add_child(eye)
	eye.environment=g.cam.environment
	eye.cull_mask=HALL|BODY
	eye.keep_aspect=Camera3D.KEEP_HEIGHT
	eye.current=true
	var silver=ShaderMaterial.new()
	silver.shader=Shader.new()
	silver.shader.code="""shader_type spatial;
	render_mode unshaded, fog_disabled;
	uniform sampler2D reflected : source_color, filter_linear, repeat_disable;
	void fragment() {
		vec3 c=texture(reflected,vec2(1.-UV.x,UV.y)).rgb;
		vec2 edge=min(UV,vec2(1.)-UV)*vec2(2.,1.);
		float t=smoothstep(0.,.012,min(edge.x,edge.y));
		ALBEDO=c*vec3(.94,.982,.99)*(.64+.36*t)+vec3(.002,.004,.006);
	}"""
	if DisplayServer.get_name()!="headless":silver.set_shader_parameter("reflected",window.get_texture())
	panel.material_override=silver
	ready=true

func align_camera(cam):
	if not ready:return
	var observer=cam.global_position
	var d=centre.z-observer.z
	var toward=cam.is_position_in_frustum(centre) or cam.global_basis.z.z<.78
	# Looking downrange never costs another full render.
	panel.visible=d>.027 and toward
	if not panel.visible:return
	eye.global_position=Vector3(observer.x,observer.y,centre.z+d)
	var clip=maxf(.019,d-.015)
	var ratio=clip/d
	var offset=Vector2(centre.x-observer.x,centre.y-observer.y)*ratio
	eye.set_frustum(HEIGHT*ratio,offset,clip,d+54.)

func present(g,hidden,refresh):
	if refresh:
		for mesh in g.actor.find_children("*","GeometryInstance3D",true,false):
			mesh.layers=BODY
	g.cam.cull_mask=(g.cam.cull_mask&~BODY) if hidden else (g.cam.cull_mask|BODY)
	if hidden:g.actor.show()
	align_camera(g.cam)
