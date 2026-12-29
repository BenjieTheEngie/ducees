extends SubViewportContainer

## Isolated 3D portrait. Static thumbnail viewports redraw only on selection.
const BlasterArt = preload("res://store/props/blaster_art.gd")
const Closet = preload("res://game/wardrobe.gd")
var _blaster: MeshInstance3D
const Art = preload("res://store/props/shopper_art.gd")
const Hats = preload("res://store/props/hat_art.gd")
var viewport: SubViewport
var camera: Camera3D
var actor: Node3D
var pivot: Node3D
var _dragging := false
var interactive := false
var zoomed := false
var _stage := false


func _ready() -> void:
	stretch = true
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff7ef")
	env.ambient_light_energy = 0.58
	camera = Camera3D.new()
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(camera)
	_light(Vector3(-37, 148, 0), Color("fff3dc"), 1.17)
	_light(Vector3(-16, -112, 0), Color("c3dbff"), 0.43)
	_light(Vector3(-40, -22, 0), Color("ffefbe"), 1.22)
	pivot = Node3D.new()
	viewport.add_child(pivot)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_reframe)


func _light(angles: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = color
	light.light_energy = energy
	viewport.add_child(light)


func _aim(height: float, span: float) -> void:
	camera.size = span
	camera.position = Vector3(0, height + 1.23, -6)
	camera.look_at(Vector3(0, height, 0), Vector3.UP)


func _reframe() -> void:
	if not _stage:
		return
	if _blaster != null and _blaster.visible:
		_aim(0, 0.66 if zoomed else 0.90)
		return
	var aspect := size.x / maxf(size.y, 1.0)
	_aim(0.657 if zoomed else 0.174, maxf(1.75, 1.13 / maxf(aspect, 0.25)) if zoomed else maxf(2.68, 1.38 / maxf(aspect, 0.25)))


func present(look: Dictionary, can_drag := true) -> void:
	_stage = true
	interactive = can_drag
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	if actor == null:
		actor = Art.new()
		pivot.add_child(actor)
		pivot.rotation.y = -0.29
	if _blaster != null and _blaster.visible:
		_blaster.hide()
		pivot.rotation.y = -0.29
	actor.show()
	actor.call("dress", look)
	_reframe()


func show_blaster(id: String) -> void:
	if _blaster == null:
		_blaster = MeshInstance3D.new()
		pivot.add_child(_blaster)
		_blaster.hide()
	if not _blaster.visible:
		pivot.rotation.y = 1.12
	actor.hide()
	_blaster.mesh = BlasterArt.mesh_for(id)
	_blaster.show()
	_reframe()


func thumbnail(id: String, outfit: bool) -> void:
	for part in pivot.get_children():
		pivot.remove_child(part)
		part.queue_free()
	var instance := MeshInstance3D.new()
	if Closet.SKINS.has(id):
		instance.mesh = BlasterArt.mesh_for(id)
	elif outfit:
		instance.mesh = Art.uniform_mesh(id, false)
	elif id == "bare":
		instance.mesh = Art.face_mesh()
	else:
		instance.mesh = Hats.mesh_for(id)
	pivot.add_child(instance)
	if Closet.SKINS.has(id):
		pivot.rotation.y = 1.19
		_aim(0, 0.49)
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	pivot.rotation.y = -0.36
	var bounds := instance.mesh.get_aabb()
	var radius := maxf(bounds.size.y * 1.1 + 0.16 * bounds.size.z, bounds.size.x * 0.88)
	_aim(bounds.get_center().y, radius * 1.04)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func spin(radians: float) -> void:
	pivot.rotation.y += radians


func toggle_zoom() -> void:
	zoomed = not zoomed
	_reframe()


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		spin(event.relative.x * 0.014)
	elif event is InputEventScreenDrag:
		spin(event.relative.x * 0.014)
