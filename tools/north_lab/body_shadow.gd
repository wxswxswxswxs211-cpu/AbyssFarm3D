extends RefCounted
# Run after camera obstruction, pose reparenting and the gun/ADS visibility
# pass. Only the in-world instance changes. Actor duplicates used by the
# character screen and inventory keep each mesh's original cast_shadow.
var _actor_id=0
var _held_id=0
var _host_id=0
var _shadow_only=false
var _dirty=true

func invalidate():
	_dirty=true

func sync(g):
	var hide_body=not g.actor.visible
	# A headless physics test has no rendering instance to cast a shadow.
	if DisplayServer.get_name()=="headless" and not g.gallery:
		if hide_body:g.actor.show()
		return
	var held_id=g.held.get_instance_id() if is_instance_valid(g.held) else 0
	var host_id=g.held.get_parent().get_instance_id() if held_id and g.held.get_parent() else 0
	var changed=_dirty or _actor_id!=g.actor.get_instance_id() or _shadow_only!=hide_body or _held_id!=held_id or _host_id!=host_id
	if g.gallery:
		g.gallery.mirror.present(g,hide_body,changed)
		if DisplayServer.get_name()=="headless":return
	if changed:
		_dirty=false
		_actor_id=g.actor.get_instance_id()
		_shadow_only=hide_body
		_held_id=held_id
		_host_id=host_id
		# All attachments follow their existing skeleton, animation and
		# visibility. Never force a hidden hat, garment or base skin on.
		if not g.gallery:
			for part in g.actor.find_children("*","GeometryInstance3D",true,false):
				var mode=RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hide_body else part.cast_shadow
				RenderingServer.instance_geometry_set_cast_shadows_setting(part.get_instance(),mode)
		# Near-camera arms, weapons and transient props would otherwise
		# project a second, disconnected shadow onto nearby walls.
		_disable_shadows(g.hand_view)
		for view in g.guns.views:_disable_shadows(view)
	if hide_body:g.actor.show()

func _disable_shadows(root):
	if root is GeometryInstance3D:
		RenderingServer.instance_geometry_set_cast_shadows_setting(root.get_instance(),RenderingServer.SHADOW_CASTING_SETTING_OFF)
	for part in root.find_children("*","GeometryInstance3D",true,false):
		RenderingServer.instance_geometry_set_cast_shadows_setting(part.get_instance(),RenderingServer.SHADOW_CASTING_SETTING_OFF)
