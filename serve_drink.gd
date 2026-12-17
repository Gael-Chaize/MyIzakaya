extends Node

const ApplianceSteam := preload("res://cooking_appliance.gd")

const DrawOrder := preload("res://world_draw_order.gd")

const ServiceView := preload("res://drink_service_view.gd")

const SETTINGS_PATH := "user://serve_drink.cfg"

const FULL_FLOW_ANGLE := 65.0
const EMPTY_FLOW_ANGLE := 150.0
const MAX_DRAIN_PER_SECOND := 0.45
const FOAM_EXPANSION := 3.0
const PINT_CAPACITY := 1.25
const RESTING_FOAM_BEER := 0.015
const PINT_BASE := 0.754
const PINT_RIM := 0.195
const PINT_CENTER := 0.456

const PINT := "res://Source/Sprites/GPO/Verres/Pinte01_01.png"
const BOTTLE := "res://Source/Sprites/GPO/Bouteilles/Biere_01.png"


class ServedPint:
	var sprite: Sprite2D
	var slot: int
	var origin: Vector2
	var liquid: float
	var foam: float
	var rest: float
	var liquid_body: Polygon2D
	var liquid_surface: Polygon2D
	var foam_body: Polygon2D
	var foam_surface: Polygon2D

var served_pints: Array[ServedPint] = []
var npc_delay: SpinBox
var sip_percent: SpinBox
var sip_remaining := 0.0
var served_grab: ServedPint
var served_touch := -1
var served_offset := Vector2.ZERO

class StoredPreparation:
	var pint: Sprite2D
	var bottle: Sprite2D
	var has_pint: bool
	var has_bottle: bool
	var pint_on_counter: bool
	var pint_origin: Vector2
	var bottle_origin: Vector2
	var counter_pint_position: Vector2
	var remaining: float
	var fill: float
	var foam: float
	var rest: float
	var fill_nodes: Array[Polygon2D]
	var preview: Node2D
	var preview_pint: Sprite2D
	var preview_bottle: Sprite2D

class ServedTray:
	var platter: Node2D
	var slot: int
	var remaining: Array[Node]
	var next_bite_in: float

var stored_preparations: Dictionary[int, StoredPreparation] = {}
var stored_tray: Node2D
var stored_tray_slot := -1
var stored_tray_fields: Array[SpinBox]
var current_is_stored := false
var counter_zone: ColorRect
var pint_zone: ColorRect
var pint_zone_width: SpinBox
var pint_dragging := false
var pint_touch := -1
var pint_grab_offset := Vector2.ZERO
var pint_origin := Vector2.ZERO
var pint_on_counter := false
var counter_pint_position := Vector2.ZERO
var bottle_pointer := Vector2.ZERO
var bottle_grab_offset := Vector2.ZERO

var service_view: Node2D
var grill_view: Node2D
var grill_view_fields: Array[SpinBox]
var grill_knob_fields: Array[SpinBox]
var grill_knob_preview: Node2D
var grill_off_texture: Texture2D
var grill_on_texture: Texture2D
var grill_is_on := false
var grill_prop_fields: Dictionary[String, Array] = {}
var grill_props: Dictionary[String, Sprite2D] = {}
var skewer_fields: Array[SpinBox]
var skewer_positions: Array[Array] = []
var grill_skewer_fields: Array[SpinBox]
var grill_skewer_positions: Array[Array] = []
var tray_skewer_textures: Array[AtlasTexture] = [null, null, null, null]
var cooked_skewer_textures: Array[AtlasTexture] = [null, null, null, null]
var cooked_skewer_sprites: Array[Sprite2D] = [null, null, null, null]
var skewer_smoke: Array[CPUParticles2D] = [null, null, null, null]
var skewer_heat_seconds := [0.0, 0.0, 0.0, 0.0]
var cooking_fields: Array[SpinBox]
var tray_counter_fields: Array[SpinBox]
var tray_held := false
var tray_touch := -1
var tray_grab_offset := Vector2.ZERO
var served_trays: Array[ServedTray] = []
var bite_delay_fields: Array[SpinBox]
var empty_tray_grab: ServedTray
var empty_tray_touch := -1
var empty_tray_offset := Vector2.ZERO
var grill_skewer_textures: Array[AtlasTexture] = [null, null, null, null]
var tray_skewer_slots := [0, 1, 2, 3]
var grill_skewer_slots := [-1, -1, -1, -1]
var skewers: Array[Sprite2D] = [null, null, null, null]
const SALT_FULL_LIFT := 85.0
const SALT_SHAKE_DISTANCE := 10.0
const SALT_TILT := -135.0
const SALT_FOLLOW_RATE := 24.0

var brush_static: Sprite2D
var brush_mobile: Sprite2D
var brush_fields: Array[SpinBox]
var brush_held := false
var brush_touch := -1
var brush_grab_offset := Vector2.ZERO

var salt_held := false
var salt_touch := -1
var salt_offset := Vector2.ZERO
var salt_target_position := Vector2.ZERO
var salt_target_angle := 0.0
var salt_last_y := 0.0
var salt_shake_direction := 0
var salt_shake_travel := 0.0
var salt_burst_remaining := 0.0
var salt_return: Tween
var salt_particles: CPUParticles2D
var web_salt_touch_end: JavaScriptObject

var held_skewer := -1
var skewer_touch := -1
var skewer_grab_offset := Vector2.ZERO
var view_sprite_fields: Array[SpinBox]
var view_blur_fields: Array[SpinBox]
var view_radius_fields: Array[SpinBox]
var focus_controls: Array[SpinBox]

var trigger: Button
var pint: Sprite2D
var bottle: Sprite2D
var beer_stream: CPUParticles2D
var beer_remaining := 1.0
var pint_fill := 0.0
var foam_beer := 0.0
var foam_rest := 0.0
var overflow_time := 0.0
var overflow: CPUParticles2D
var foam_body: Polygon2D
var foam_surface: Polygon2D
var beer_body: Polygon2D
var beer_surface: Polygon2D
var trigger_fields: Array[SpinBox]
var pint_fields: Array[SpinBox]
var bottle_fields: Array[SpinBox]
var pour_fields: Array[SpinBox]
var foam_fields: Array[SpinBox]
var placement_scale_fields: Array[SpinBox]
var dragging := false
var grab_y := 0.0
var grab_touch := -1
var zone: ColorRect
var zone_width: SpinBox
var debug_enabled := false
var return_tween: Tween
var bottle_origin := Vector2.ZERO
var world_layer: Node2D
var editing_decor := false

func setup(world: Node2D, screen: Control, hud: Control, debug_content: VBoxContainer) -> void:
	world_layer = world
	service_view = ServiceView.new()
	service_view.setup(screen)
	grill_view = ServiceView.new()
	grill_view.setup(screen, "res://Source/Backgrounds/Grill_off.png", "YakitoriView", false)
	grill_off_texture = grill_view.worktop.texture
	grill_on_texture = load("res://Source/Backgrounds/Grill_on.png") as Texture2D
	grill_knob_preview = Node2D.new()
	grill_knob_preview.name = "GrillKnobPreview"
	grill_knob_preview.z_index = DrawOrder.DEBUG_ZONES
	grill_knob_preview.draw.connect(_draw_grill_knob)
	grill_view.add_child(grill_knob_preview)
	grill_knob_preview.hide()
	screen.resized.connect(_update_service_view)
	zone = ColorRect.new()
	zone.color = Color(0.25, 0.75, 1.0, 0.28)
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.z_index = DrawOrder.DEBUG_ZONES
	world.add_child(zone)
	zone.hide()
	pint = _make_prop(world, PINT)
	_build_pint_fill()
	pint_zone = ColorRect.new()
	pint_zone.color = Color(0.9, 0.65, 0.2, 0.25)
	pint_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pint_zone.z_index = DrawOrder.DEBUG_ZONES
	world.add_child(pint_zone)
	pint_zone.hide()
	_build_overflow(world)
	bottle = _make_prop(world, BOTTLE)
	bottle.z_index = DrawOrder.SERVICE_BOTTLE
	_build_beer_stream(world)

	trigger = Button.new()
	trigger.name = "ServeDrinkTrigger"
	trigger.text = "Servir à boire"
	trigger.tooltip_text = "Servir à boire"
	trigger.focus_mode = Control.FOCUS_NONE
	trigger.z_index = 8
	hud.add_child(trigger)
	trigger.pressed.connect(_show_props)

	var heading := Button.new()
	heading.text = "▸ Servir à boire"
	heading.toggle_mode = true
	debug_content.add_child(heading)

	var fields := VBoxContainer.new()
	debug_content.add_child(fields)
	fields.hide()
	heading.toggled.connect(func(open: bool) -> void:
		fields.visible = open
		heading.text = ("▾" if open else "▸") + " Servir à boire"
	)
	trigger_fields = _add_fields(fields, "Zone cliquable", ["X", "Y", "Largeur", "Hauteur"], [24, 1140, 170, 88], [-4096, -4096, 1, 1])
	pint_fields = _add_fields(fields, "Pinte", ["X", "Y", "Échelle %"], [335, 960, 24], [-4096, -4096, 1])
	bottle_fields = _add_fields(fields, "Bouteille", ["X", "Y", "Échelle %"], [440, 945, 10], [-4096, -4096, 1])
	pour_fields = _add_fields(fields, "Versage", ["Levée max %", "Départ %", "Angle max °", "Décalage px"], [200, 50, -180, 90], [1, 0, -360, 0])
	pour_fields[2].max_value = 0
	zone_width = _add_fields(fields, "Zone de versage", ["Largeur px"], [200], [1])[0]
	foam_fields = _add_fields(fields, "Mousse", ["Pause avant retombée (ms)", "Durée de retombée (ms)"], [650, 1500], [0, 1])
	for field in foam_fields:
		field.max_value = 30000
	pint_zone_width = _add_fields(fields, "Zone de saisie du verre", ["Largeur px"], [200], [1])[0]
	placement_scale_fields = _add_fields(fields, "Échelle selon l’emplacement", ["Scale stockage %", "Scale comptoir %"], [45, 90], [1, 1])
	for field in placement_scale_fields:
		field.max_value = 200
	var npc_heading := Button.new()
	npc_heading.text = "▸ NPC"
	npc_heading.toggle_mode = true
	debug_content.add_child(npc_heading)
	var npc_options := VBoxContainer.new()
	debug_content.add_child(npc_options)
	npc_options.hide()
	npc_heading.toggled.connect(func(open: bool) -> void:
		npc_options.visible = open
		npc_heading.text = ("▾" if open else "▸") + " NPC"
	)
	var npc_fields := _add_fields(npc_options, "", ["Délai entre gorgées (s)", "Quantité gorgée (%)"], [3, 22], [0.1, 1])
	npc_delay = npc_fields[0]
	sip_percent = npc_fields[1]
	npc_delay.step = 0.1
	npc_delay.max_value = 120
	sip_percent.max_value = 100
	bite_delay_fields = _add_fields(npc_options, "Délai entre brochettes (s)", ["Minimum", "Maximum"], [8, 16], [0.1, 0.1])
	for field in bite_delay_fields:
		field.step = 0.1
		field.max_value = 120
	var view_heading := Button.new()
	view_heading.text = "▸ Vue dédiée"
	view_heading.toggle_mode = true
	debug_content.add_child(view_heading)
	var view_options := VBoxContainer.new()
	debug_content.add_child(view_options)
	view_options.hide()
	view_heading.toggled.connect(func(open: bool) -> void:
		view_options.visible = open
		view_heading.text = ("▾" if open else "▸") + " Vue dédiée"
	)
	view_sprite_fields = _add_fields(view_options, "Plan de travail", ["Hauteur depuis le bas (px)", "Échelle %"], [110, 35], [-4096, 1])
	var focus_options := _focus_section(debug_content, "Focus view")
	focus_controls = _add_fields(focus_options, "", ["Zone de sortie depuis le haut (px)", "Fondu des bords (px)"], [640, 48], [0, 0])
	view_blur_fields = _add_fields(focus_options, "Flou et assombrissement", ["Largeur px", "Hauteur px", "Dégradé %", "Multiply %"], [720, 980, 60, 57], [1, 1, 0, 0])
	view_blur_fields[2].max_value = 100
	view_blur_fields[3].max_value = 100
	view_radius_fields = _add_fields(focus_options, "", ["Flou min (px)", "Flou max (px)"], [0, 8], [0, 0])
	for field in view_radius_fields:
		field.max_value = 128
	var grill_options := _focus_section(debug_content, "Yakitori")
	grill_view_fields = _add_fields(grill_options, "", ["Hauteur depuis le bas (px)", "Échelle %"], [80, 47], [-4096, 1])
	grill_knob_fields = _add_fields(grill_options, "Bouton rotatif", ["X dans l’image", "Y dans l’image", "Rayon dans l’image"], [1025, 470, 72], [-4096, -4096, 1])
	_setup_grill_props(grill_options)
	if OS.has_feature("web") and salt_particles != null:
		web_salt_touch_end = JavaScriptBridge.create_callback(_on_web_salt_touch_end)
		var browser := JavaScriptBridge.get_interface("window")
		browser.addEventListener("touchend", web_salt_touch_end, true)
		browser.addEventListener("touchcancel", web_salt_touch_end, true)
	_load_settings()
	_apply_settings(0)
	set_context(false, false)

func set_context(debug: bool, editing: bool) -> void:
	_return_empty_tray()
	editing_decor = editing
	debug_enabled = debug
	grill_knob_preview.visible = debug
	if pint_dragging:
		_cancel_pint_grab()
	if served_grab != null:
		_finish_served_grab(false)
	_update_pint_zone()
	zone.visible = debug and bottle.visible
	_reset_bottle()
	trigger.visible = not editing and not grill_view.visible
	trigger.text = "Servir à boire" if debug else ""
	trigger.modulate.a = 1.0 if debug else 0.0

func _make_prop(world: Node2D, image_path: String) -> Sprite2D:
	var prop := Sprite2D.new()
	world.add_child(prop)
	prop.hide()
	var art := ArtImport.load_art(image_path)
	if art.has("error"):
		push_warning(art.error)
		return prop
	prop.texture = art.texture
	var captures: Array = art.metadata.get("captures", [])
	if not captures.is_empty():
		var capture: Dictionary = captures[0]
		var bbox: Dictionary = capture.bbox
		var cropped := AtlasTexture.new()
		cropped.atlas = art.texture
		cropped.region = Rect2(bbox.x, bbox.y, bbox.width, bbox.height)
		prop.texture = cropped
		prop.centered = false
		prop.offset = -Vector2(capture.pivot.x, capture.pivot.y)
	return prop

func _add_fields(parent: VBoxContainer, title: String, labels: Array, defaults: Array, minimums: Array) -> Array[SpinBox]:
	if not title.is_empty():
		var heading := Label.new()
		heading.text = title
		parent.add_child(heading)
	var row := HBoxContainer.new()
	parent.add_child(row)
	var result: Array[SpinBox] = []
	for index in labels.size():
		var column := VBoxContainer.new()
		row.add_child(column)
		var label := Label.new()
		label.text = labels[index]
		column.add_child(label)
		var field := SpinBox.new()
		field.min_value = minimums[index]
		field.max_value = 4096 if labels[index] != "Échelle %" else 1000
		field.step = 1
		field.value = defaults[index]
		field.get_line_edit().custom_minimum_size.x = 82
		column.add_child(field)
		field.value_changed.connect(_on_setting_changed)
		result.append(field)
	return result

func _apply_settings(_value: float) -> void:
	trigger.position = Vector2(trigger_fields[0].value, trigger_fields[1].value)
	trigger.size = Vector2(trigger_fields[2].value, trigger_fields[3].value)
	_update_service_view()
	_layout_counter_pints()
	if current_is_stored:
		return
	pint_origin = Vector2(pint_fields[0].value, pint_fields[1].value)
	if not pint_on_counter:
		_place_prop(pint, pint_fields)
	_cancel_pint_grab()
	_place_prop(bottle, bottle_fields)
	bottle_origin = bottle.position
	_reset_bottle()
	_update_zone()

func _place_prop(prop: Sprite2D, fields: Array[SpinBox]) -> void:
	prop.position = Vector2(fields[0].value, fields[1].value)
	prop.scale = Vector2.ONE * fields[2].value / 100.0


func _show_props() -> void:
	if grill_view.visible or not _table_is_free():
		return
	_release_current_references()
	current_is_stored = false
	pint_on_counter = false
	beer_remaining = 1.0
	pint_fill = 0.0
	foam_beer = 0.0
	foam_rest = 0.0
	overflow_time = 0.0
	overflow.restart()
	overflow.emitting = false
	pint = _make_prop(world_layer, PINT)
	_place_prop(pint, pint_fields)
	pint_origin = pint.position
	_build_pint_fill()
	bottle = _make_prop(world_layer, BOTTLE)
	bottle.z_index = DrawOrder.SERVICE_BOTTLE
	_place_prop(bottle, bottle_fields)
	bottle_origin = bottle.position
	_reset_bottle()
	_update_zone()
	beer_stream.restart()
	beer_stream.emitting = false
	_cancel_pint_grab()
	pint.z_index = DrawOrder.SERVICE_PROPS
	pint.show()
	bottle.show()
	_update_pint_zone()
	zone.visible = debug_enabled
	_update_trigger()

func _max_lift() -> float:
	return pint.get_rect().size.y * pint.scale.y * pour_fields[0].value / 100.0

func _update_zone() -> void:
	var bounds := bottle.get_rect()
	zone.position = (bottle.position if beer_remaining <= 0.0 else bottle_origin) + Vector2(-zone_width.value / 2.0, bounds.position.y * bottle.scale.y)
	zone.size = Vector2(zone_width.value, bounds.size.y * bottle.scale.y)

func _input(event: InputEvent) -> void:
	if empty_tray_grab != null and _handle_empty_tray_drag(event):
		get_viewport().set_input_as_handled()
		return
	if tray_held and _handle_tray_drag(event):
		get_viewport().set_input_as_handled()
		return
	if brush_held and _handle_brush_drag(event):
		get_viewport().set_input_as_handled()
		return
	if salt_held and _handle_salt_drag(event):
		get_viewport().set_input_as_handled()
		return
	if held_skewer >= 0 and _handle_skewer_drag(event):
		get_viewport().set_input_as_handled()
		return
	if served_grab != null and _handle_served_input(event):
		get_viewport().set_input_as_handled()
		return
	if pint_dragging and _handle_pint_input(event):
		get_viewport().set_input_as_handled()
		return
	if not dragging:
		return
	if event is InputEventScreenTouch and event.index == grab_touch and (not event.pressed or event.canceled):
		if event.canceled:
			_blend_back()
		else:
			_release_bottle()
	elif event is InputEventScreenDrag and event.index == grab_touch:
		_move_bottle(_world_point(event.position))
	elif grab_touch == -1 and event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_release_bottle()
	elif grab_touch == -1 and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_move_bottle(_world_point(event.position))
		else:
			_blend_back()
	else:
		return
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if editing_decor:
		return
	if grill_view.visible:
		_handle_grill_input(event)
		return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		if not _handle_view_press(event.position):
			_try_grab(event.position, event.index)
	elif event is InputEventScreenDrag:
		_try_grab(event.position, event.index)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not _handle_view_press(event.position):
				_try_grab(event.position, -1)
		elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_try_grab(event.position, -1)

func _try_grab(viewport_point: Vector2, touch_index: int) -> void:
	var point := _world_point(viewport_point)
	if _try_grab_empty_tray(point, touch_index):
		get_viewport().set_input_as_handled()
		return
	if _try_grab_empty_pint(point, touch_index):
		get_viewport().set_input_as_handled()
		return
	# A new grab in both zones belongs to the pint.
	if not pint_on_counter and pint.visible and beer_remaining <= 0.0 and not pint_dragging and (not dragging or touch_index != grab_touch) and pint_zone.get_rect().has_point(point):
		pint_dragging = true
		pint_touch = touch_index
		pint_grab_offset = pint.position - point
		pint.z_index = DrawOrder.SERVICE_PROPS
		_update_trigger()
		get_viewport().set_input_as_handled()
		return
	if dragging or not bottle.visible or bottle.texture == null or not zone.get_rect().has_point(point):
		return
	dragging = true
	grab_touch = touch_index
	_stop_return()
	bottle_pointer = point
	bottle_grab_offset = bottle.position - point
	grab_y = point.y + bottle.position.y - bottle_origin.y
	get_viewport().set_input_as_handled()

func _world_point(viewport_point: Vector2) -> Vector2:
	return world_layer.get_global_transform_with_canvas().affine_inverse() * viewport_point

func _apply_pour(point: Vector2) -> void:
	var max_lift := _max_lift()
	var start := pint.get_rect().size.y * pint.scale.y * pour_fields[1].value / 100.0
	var lift := clampf(grab_y - point.y, 0.0, max_lift)
	var progress := 0.0
	if max_lift > start:
		progress = clampf((lift - start) / (max_lift - start), 0.0, 1.0)
	bottle.position = bottle_origin + Vector2(-pour_fields[3].value * progress, -lift)
	bottle.rotation_degrees = pour_fields[2].value * progress

func _stop_return() -> void:
	if return_tween != null:
		return_tween.kill()
		return_tween = null

func _blend_back() -> void:
	dragging = false
	_stop_return()
	return_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return_tween.tween_property(bottle, "position", bottle_origin, 0.25)
	return_tween.tween_property(bottle, "rotation", 0.0, 0.25)
	if beer_remaining <= 0.0:
		return_tween.tween_method(_refresh_bottle_zone, 0.0, 1.0, 0.25)

func _refresh_bottle_zone(_progress: float) -> void:
	_update_zone()

func _reset_bottle() -> void:
	dragging = false
	_stop_return()
	bottle.position = bottle_origin
	bottle.rotation = 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_salt()
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_return_empty_tray()
		_return_tray()
		_release_brush()
		_release_salt()
		_release_skewer()
		if dragging:
			_blend_back()
		if pint_dragging:
			_cancel_pint_grab()
		if served_grab != null:
			_finish_served_grab(false)

func _exit_tree() -> void:
	if web_salt_touch_end != null:
		var browser := JavaScriptBridge.get_interface("window")
		browser.removeEventListener("touchend", web_salt_touch_end, true)
		browser.removeEventListener("touchcancel", web_salt_touch_end, true)

func _settings_fields() -> Dictionary:
	var groups := {
		"trigger": trigger_fields,
		"pint": pint_fields,
		"bottle": bottle_fields,
		"pour": pour_fields,
		"zone": [zone_width],
		"foam": foam_fields,
		"placement_scale": placement_scale_fields,
		"pint_grab": [pint_zone_width],
		"npc": [npc_delay, sip_percent],
		"npc_bite_delay": bite_delay_fields,
		"view_sprite": view_sprite_fields,
		"view_blur": view_blur_fields,
		"view_radius": view_radius_fields,
		"focus_controls": focus_controls,
		"grill_view": grill_view_fields,
		"grill_knob": grill_knob_fields,
	}
	for capture_name in grill_prop_fields:
		groups["grill_prop_" + capture_name.to_lower()] = grill_prop_fields[capture_name]
	groups["brush_static"] = brush_fields
	groups["skewer_scale"] = skewer_fields
	groups["grill_skewer_scale"] = grill_skewer_fields
	groups["skewer_cooking"] = cooking_fields
	groups["tray_counter_scale"] = tray_counter_fields
	groups["stored_tray_scale"] = stored_tray_fields
	for index in skewer_positions.size():
		groups["skewer_position_" + str(index + 1)] = skewer_positions[index]
		groups["grill_skewer_position_" + str(index + 1)] = grill_skewer_positions[index]
	return groups

func _on_setting_changed(value: float) -> void:
	_apply_settings(value)
	var config := ConfigFile.new()
	var groups := _settings_fields()
	for group in groups:
		var values: Array[float] = []
		for field in groups[group]:
			values.append(field.value)
		config.set_value("serve_drink", group, values)
	var temporary_path := SETTINGS_PATH + ".tmp"
	var error := config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, SETTINGS_PATH)
	if error != OK:
		push_warning("Impossible d’enregistrer les réglages du service : %s" % error_string(error))

func _load_settings() -> void:
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)
	if error != OK:
		if error != ERR_FILE_NOT_FOUND:
			push_warning("Impossible de charger les réglages du service : %s" % error_string(error))
		return
	var groups := _settings_fields()
	for group in groups:
		var values: Variant = config.get_value("serve_drink", group, [])
		if not values is Array:
			continue
		var fields: Array = groups[group]
		for index in mini(values.size(), fields.size()):
			var value: Variant = values[index]
			if (value is float or value is int) and is_finite(value):
				fields[index].set_value_no_signal(value)

	if not config.has_section_key("serve_drink", "focus_controls"):
		var old_framing: Variant = config.get_value("serve_drink", "view_sprite", [])
		if old_framing is Array and old_framing.size() > 2:
			var old_fade: Variant = old_framing[2]
			if (old_fade is int or old_fade is float) and is_finite(old_fade):
				focus_controls[1].set_value_no_signal(old_fade)

func _build_beer_stream(world: Node2D) -> void:
	beer_stream = CPUParticles2D.new()
	beer_stream.name = "BeerStream"
	beer_stream.emitting = false
	beer_stream.amount = 90
	beer_stream.lifetime = 0.55
	beer_stream.local_coords = false
	beer_stream.z_index = DrawOrder.SERVICE_PARTICLES
	beer_stream.direction = Vector2.DOWN
	beer_stream.spread = 4.0
	beer_stream.initial_velocity_min = 80.0
	beer_stream.initial_velocity_max = 110.0
	beer_stream.gravity = Vector2(0, 1000)
	beer_stream.scale_amount_min = 3.0
	beer_stream.scale_amount_max = 5.0
	beer_stream.color = Color(1.0, 0.65, 0.18)
	world.add_child(beer_stream)

func _process(delta: float) -> void:
	_update_served_trays(delta)
	_smooth_salt_motion(delta)
	_update_salt_particles(delta)
	_update_skewer_cooking(delta)
	if beer_stream == null or bottle.texture == null:
		return
	_update_npc(delta)
	_update_stored_foam(delta)
	if current_is_stored:
		return
	_update_foam(delta)
	var angle := absf(bottle.rotation_degrees)
	var threshold := lerpf(EMPTY_FLOW_ANGLE, FULL_FLOW_ANGLE, beer_remaining)
	var flow := smoothstep(threshold, threshold + 30.0, angle)
	var pouring := dragging and bottle.visible and beer_remaining > 0.0 and flow > 0.0
	beer_stream.emitting = pouring
	if not pouring:
		return

	var bounds := bottle.get_rect()
	var mouth := bounds.position + bounds.size * Vector2(0.52, 0.025)
	var source := world_layer.to_local(bottle.to_global(mouth))
	beer_stream.position = source
	beer_stream.scale_amount_min = lerpf(1.5, 3.0, flow)
	beer_stream.scale_amount_max = lerpf(2.5, 5.0, flow)
	var poured := minf(beer_remaining, flow * MAX_DRAIN_PER_SECOND * delta)
	beer_remaining -= poured
	if beer_remaining <= 0.0:
		beer_stream.emitting = false
		_update_pint_zone()
		bottle.rotation = 0.0
		bottle_grab_offset = bottle.position - bottle_pointer
		_update_zone()

	# Shorten the visible stream when the mouth is over the pint.
	var pint_bounds := pint.get_rect()
	var rim := world_layer.to_local(pint.to_global(pint_bounds.position + pint_bounds.size * Vector2(0.456, 0.17)))
	var half_opening := pint_bounds.size.x * pint.scale.x * 0.21
	var drop := rim.y - source.y
	var over_pint := absf(source.x - rim.x) < half_opening and drop > 0.0
	beer_stream.lifetime = clampf((sqrt(95.0 * 95.0 + 2000.0 * drop) - 95.0) / 1000.0, 0.08, 0.55) if over_pint else 0.55

	if over_pint:
		_receive_beer(poured, flow)

func _receive_beer(amount: float, flow: float) -> void:
	var foam_fraction := lerpf(0.06, 0.65, flow * flow)
	foam_beer += amount * foam_fraction
	pint_fill += amount * (1.0 - foam_fraction)
	foam_rest = foam_fields[0].value / 1000.0
	var excess := pint_fill + foam_beer * FOAM_EXPANSION - PINT_CAPACITY
	if excess > 0.0:
		var lost_foam := minf(foam_beer, excess / FOAM_EXPANSION)
		foam_beer -= lost_foam
		pint_fill = maxf(0.0, pint_fill - maxf(0.0, excess - lost_foam * FOAM_EXPANSION))
		var bounds := pint.get_rect()
		overflow.position = world_layer.to_local(pint.to_global(bounds.position + bounds.size * Vector2(0.65, PINT_RIM)))
		overflow_time = 0.16
		overflow.emitting = true
	_update_pint_fill()

func _update_foam(delta: float) -> void:
	overflow_time = maxf(0.0, overflow_time - delta)
	overflow.emitting = overflow_time > 0.0
	foam_rest = maxf(0.0, foam_rest - delta)
	if pint_on_counter or foam_rest > 0.0 or foam_beer <= 0.0:
		return
	var resting_foam := minf(RESTING_FOAM_BEER, pint_fill + foam_beer)
	var settle_duration := foam_fields[1].value / 1000.0
	var settled := minf(maxf(0.0, foam_beer - resting_foam), (PINT_CAPACITY / FOAM_EXPANSION) * delta / settle_duration)
	if settled <= 0.0:
		return
	foam_beer -= settled
	pint_fill += settled
	_update_pint_fill()

func _build_overflow(world: Node2D) -> void:
	overflow = CPUParticles2D.new()
	overflow.name = "FoamOverflow"
	overflow.emitting = false
	overflow.z_index = DrawOrder.SERVICE_PARTICLES
	overflow.amount = 22
	overflow.lifetime = 0.45
	overflow.direction = Vector2(1.0, 0.15)
	overflow.spread = 24.0
	overflow.initial_velocity_min = 36.0
	overflow.initial_velocity_max = 72.0
	overflow.gravity = Vector2(0.0, 390.0)
	overflow.scale_amount_min = 2.0
	overflow.scale_amount_max = 5.0
	overflow.color = Color(1.0, 0.91, 0.71)
	world.add_child(overflow)

func _build_pint_fill() -> void:
	beer_body = _add_fill_polygon(Color(0.94, 0.49, 0.07, 0.92))
	beer_surface = _add_fill_polygon(Color(1.0, 0.7, 0.22, 0.95))
	foam_body = _add_fill_polygon(Color(1.0, 0.87, 0.60))
	foam_surface = _add_fill_polygon(Color(1.0, 0.96, 0.83))
	_update_pint_fill()

func _add_fill_polygon(color: Color) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.color = color
	polygon.show_behind_parent = true
	pint.add_child(polygon)
	return polygon

func _update_pint_fill() -> void:
	_render_fill(pint_fill, foam_beer, pint.get_rect(), beer_body, beer_surface, foam_body, foam_surface)

func _render_fill(liquid: float, head: float, bounds: Rect2, liquid_body: Polygon2D, liquid_surface: Polygon2D, head_body: Polygon2D, head_surface: Polygon2D) -> void:
	var beer_level := liquid / PINT_CAPACITY
	var foam_level := minf(1.0, (liquid + head * FOAM_EXPANSION) / PINT_CAPACITY)
	_set_fill_band(liquid_body, liquid_surface, bounds, 0.0, beer_level)
	_set_fill_band(head_body, head_surface, bounds, beer_level, foam_level)
	liquid_surface.visible = liquid_body.visible and not head_body.visible

func _set_fill_band(body: Polygon2D, surface: Polygon2D, bounds: Rect2, low: float, high: float) -> void:
	body.visible = high - low > 0.001
	surface.visible = body.visible
	if not body.visible:
		return

	var top := lerpf(PINT_BASE, PINT_RIM, high)
	var bottom := lerpf(PINT_BASE, PINT_RIM, low)
	var top_width := lerpf(0.168, 0.209, high)
	var bottom_width := lerpf(0.168, 0.209, low)
	var depth := 0.041
	var outline := PackedVector2Array([
		bounds.position + bounds.size * Vector2(PINT_CENTER - top_width, top),
		bounds.position + bounds.size * Vector2(PINT_CENTER + top_width, top),
	])
	for index in range(13):
		var angle := PI * index / 12.0
		var point := Vector2(PINT_CENTER + cos(angle) * bottom_width, bottom + sin(angle) * depth)
		outline.append(bounds.position + bounds.size * point)
	body.polygon = outline

	var ellipse := PackedVector2Array()
	for index in range(24):
		var angle := TAU * index / 24.0
		var point := Vector2(PINT_CENTER + cos(angle) * top_width, top + sin(angle) * depth)
		ellipse.append(bounds.position + bounds.size * point)
	surface.polygon = ellipse

func _update_pint_zone() -> void:
	var bounds := _pint_grab_bounds(pint, _counter_scale() if pint_on_counter else 1.0)
	pint_zone.position = bounds.position
	pint_zone.size = bounds.size
	pint_zone.visible = debug_enabled and pint.visible and not pint_on_counter and beer_remaining <= 0.0

func _handle_pint_input(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.index == pint_touch and (not event.pressed or event.canceled):
		if event.canceled:
			_cancel_pint_grab()
		else:
			_drop_pint()
	elif event is InputEventScreenDrag and event.index == pint_touch:
		_move_pint(event.position)
	elif pint_touch == -1 and event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_drop_pint()
	elif pint_touch == -1 and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_move_pint(event.position)
		else:
			_cancel_pint_grab()
	else:
		return false
	return true

func _move_pint(viewport_point: Vector2) -> void:
	pint.position = _world_point(viewport_point) + pint_grab_offset
	_update_pint_zone()

func _drop_pint() -> void:
	pint_dragging = false
	pint.z_index = DrawOrder.COUNTER_ITEMS
	var center := pint.get_global_transform_with_canvas() * pint.get_rect().get_center()
	if counter_zone.discard_zone.get_global_rect().has_point(center):
		counter_zone.release_slot(pint)
		pint.hide()
		pint_on_counter = false
		overflow_time = 0.0
		overflow.emitting = false
	else:
		var grab_bounds := pint_zone.get_global_rect()
		var slot: int = counter_zone.claim_slot(pint, grab_bounds)
		if slot >= 0:
			pint.scale *= _counter_scale()
			pint_on_counter = true
			_update_pint_zone()
			grab_bounds = pint_zone.get_global_rect()
			var anchor: Vector2 = counter_zone.slot_anchor(slot)
			var grab_bottom := Vector2(grab_bounds.get_center().x, grab_bounds.end.y)
			pint.position += _world_point(anchor) - _world_point(grab_bottom)
			counter_pint_position = pint.position
			_register_served_pint(slot)
		elif pint_on_counter:
			pint.position = counter_pint_position
		else:
			pint.position = pint_origin

	if pint.visible and not pint_on_counter:
		pint.z_index = DrawOrder.SERVICE_PROPS
	_update_pint_zone()
	_update_trigger()

func _cancel_pint_grab() -> void:
	pint_dragging = false
	pint.z_index = DrawOrder.COUNTER_ITEMS if pint_on_counter else DrawOrder.SERVICE_PROPS
	pint.position = counter_pint_position if pint_on_counter else pint_origin
	_update_pint_zone()
	_update_trigger()

func _move_bottle(point: Vector2) -> void:
	bottle_pointer = point
	if beer_remaining > 0.0:
		_apply_pour(point)
	else:
		bottle.position = point + bottle_grab_offset
		bottle.rotation = 0.0
		_update_zone()

func _release_bottle() -> void:
	if beer_remaining <= 0.0:
		var center := bottle.get_global_transform_with_canvas() * bottle.get_rect().get_center()
		if counter_zone.discard_zone.get_global_rect().has_point(center):
			_reset_bottle()
			bottle.hide()
			zone.hide()
			_update_trigger()
			return
	_blend_back()

func _table_is_free() -> bool:
	return current_is_stored or (not bottle.visible and not pint_dragging and (not pint.visible or pint_on_counter))

func _update_trigger() -> void:
	var table_free := _table_is_free()
	trigger.disabled = not table_free
	service_view.visible = not table_free


func _register_served_pint(slot: int) -> void:
	var served := ServedPint.new()
	served.sprite = pint
	served.slot = slot
	served.origin = pint.position
	served.liquid = pint_fill
	served.foam = foam_beer
	served.rest = foam_rest
	served.liquid_body = beer_body
	served.liquid_surface = beer_surface
	served.foam_body = foam_body
	served.foam_surface = foam_surface
	served_pints.append(served)

func _update_npc(delta: float) -> void:
	var next_drink: ServedPint
	var settle_rate := (PINT_CAPACITY / FOAM_EXPANSION) / (foam_fields[1].value / 1000.0)
	for served in served_pints:
		served.rest = maxf(0.0, served.rest - delta)
		if served.rest <= 0.0 and served.foam > RESTING_FOAM_BEER:
			var settled := minf(served.foam - RESTING_FOAM_BEER, settle_rate * delta)
			served.foam -= settled
			served.liquid += settled
			_render_served(served)
		if next_drink == null and counter_zone.is_left_slot(served.slot) and served.liquid + served.foam > 0.0:
			next_drink = served
	if next_drink == null:
		sip_remaining = 0.0
		return
	if sip_remaining <= 0.0:
		sip_remaining = npc_delay.value * randf_range(0.75, 1.25)
	sip_remaining -= delta
	if sip_remaining <= 0.0:
		var total := next_drink.liquid + next_drink.foam
		var sip := PINT_CAPACITY * sip_percent.value / 100.0 * randf_range(0.75, 1.25)
		var fraction_left := maxf(0.0, total - sip) / total
		next_drink.liquid *= fraction_left
		next_drink.foam *= fraction_left
		_render_served(next_drink)

func _render_served(served: ServedPint) -> void:
	_render_fill(served.liquid, served.foam, served.sprite.get_rect(), served.liquid_body, served.liquid_surface, served.foam_body, served.foam_surface)

func _try_grab_empty_pint(point: Vector2, touch_index: int) -> bool:
	if served_grab != null or (dragging and touch_index == grab_touch) or (pint_dragging and touch_index == pint_touch):
		return false
	for index in range(served_pints.size() - 1, -1, -1):
		var served := served_pints[index]
		if served.liquid + served.foam > 0.0:
			continue
		var grab_bounds := _pint_grab_bounds(served.sprite, _counter_scale())
		if grab_bounds.has_point(point):
			served_grab = served
			served_touch = touch_index
			served_offset = served.sprite.position - point
			served.sprite.z_index = DrawOrder.SERVICE_PROPS
			return true
	return false

func _handle_served_input(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.index == served_touch and (not event.pressed or event.canceled):
		_finish_served_grab(not event.canceled)
	elif event is InputEventScreenDrag and event.index == served_touch:
		served_grab.sprite.position = _world_point(event.position) + served_offset
	elif served_touch == -1 and event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_finish_served_grab(true)
	elif served_touch == -1 and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			served_grab.sprite.position = _world_point(event.position) + served_offset
		else:
			_finish_served_grab(false)
	else:
		return false
	return true

func _finish_served_grab(allow_discard: bool) -> void:
	var served := served_grab
	served_grab = null
	var glass := served.sprite
	glass.z_index = DrawOrder.COUNTER_ITEMS
	var center := glass.get_global_transform_with_canvas() * glass.get_rect().get_center()
	if allow_discard and counter_zone.discard_zone.get_global_rect().has_point(center):
		counter_zone.release_slot(glass)
		served_pints.erase(served)
		glass.hide()
		if glass != pint and not _is_stored_pint(glass):
			glass.queue_free()
	else:
		glass.position = served.origin

func _pint_grab_bounds(glass: Sprite2D, width_factor: float) -> Rect2:
	var bounds := glass.get_rect()
	var width := pint_zone_width.value * width_factor
	return Rect2(
		glass.position + Vector2(-width / 2.0, bounds.position.y * glass.scale.y),
		Vector2(width, bounds.size.y * glass.scale.y)
	)


func _update_service_view() -> void:
	if view_sprite_fields.size() != 2 or view_blur_fields.size() != 4 or view_radius_fields.size() != 2 or focus_controls.size() != 2:
		return
	_layout_storage_previews()
	_layout_focus_view(service_view, view_sprite_fields)
	_layout_focus_view(grill_view, grill_view_fields)
	_layout_grill_knob()
	for capture_name in grill_props:
		var fields := grill_prop_fields[capture_name]
		var prop := grill_props[capture_name]
		if capture_name == "Plateau" and tray_held:
			continue
		if capture_name != "Sel" or (not salt_held and (salt_return == null or not salt_return.is_running())):
			prop.position = Vector2(fields[0].value, fields[1].value)
		prop.scale = Vector2.ONE * fields[2].value / 100.0
	_layout_brush()
	_layout_skewers()
	_layout_served_trays()

func _layout_focus_view(view: Node2D, framing: Array[SpinBox]) -> void:
	if framing.size() < 2:
		return
	view.layout_view(framing[0].value, framing[1].value,
		view_blur_fields[0].value, view_blur_fields[1].value, view_blur_fields[2].value, view_blur_fields[3].value / 100.0,
		view_radius_fields[0].value, view_radius_fields[1].value, focus_controls[1].value)

func _focus_section(parent: VBoxContainer, title: String) -> VBoxContainer:
	var heading := Button.new()
	heading.text = "\u25b8 " + title
	heading.toggle_mode = true
	parent.add_child(heading)
	var options := VBoxContainer.new()
	parent.add_child(options)
	options.hide()
	heading.toggled.connect(func(open: bool) -> void:
		options.visible = open
		heading.text = ("\u25be " if open else "\u25b8 ") + title
	)
	return options

func open_grill_view() -> void:
	if service_view.visible or editing_decor or served_grab != null or empty_tray_grab != null or dragging or pint_dragging:
		return
	if stored_tray != null:
		stored_tray.hide()
		stored_tray.queue_free()
		stored_tray = null
		stored_tray_slot = -1
	grill_view.show()
	trigger.hide()

func _is_focus_exit(point: Vector2) -> bool:
	return point.y >= 0.0 and point.y < focus_controls[0].value

func _close_grill_from_press(point: Vector2) -> void:
	if not _is_focus_exit(point):
		return
	get_viewport().set_input_as_handled()
	var slot := _free_storage_slot()
	if slot < 0 or not grill_props.has("Plateau"):
		return
	_return_tray()
	_release_brush()
	_release_salt()
	_release_skewer()
	stored_tray_slot = slot
	stored_tray = _copy_counter_tray(false)
	stored_tray.name = "StoredYakitoriTray"
	_layout_storage_previews()
	grill_view.hide()
	_update_skewer_cooking(0.0)
	trigger.visible = not editing_decor


func bind_counter(counter: ColorRect) -> void:
	counter_zone = counter
	counter_zone.storage_zone.item_rect_changed.connect(_layout_storage_previews)
	counter_zone.item_rect_changed.connect(_layout_counter_pints)
	counter_zone.item_rect_changed.connect(_layout_served_trays)

func _handle_view_press(viewport_point: Vector2) -> bool:
	if dragging or pint_dragging or served_grab != null or empty_tray_grab != null:
		return false
	if service_view.visible:
		if not _is_focus_exit(viewport_point):
			return false
		_store_current_preparation()
	elif stored_tray != null and _stored_tray_contains(viewport_point):
		open_grill_view()
	else:
		var picked_slot := -1
		for slot in stored_preparations:
			if counter_zone.storage_slot_rect(slot).has_point(viewport_point):
				picked_slot = slot
				break
		if picked_slot < 0:
			return false
		_resume_preparation(picked_slot)
	get_viewport().set_input_as_handled()
	return true

func _free_storage_slot() -> int:
	for index in counter_zone.STORAGE_SLOT_COUNT:
		if index != stored_tray_slot and not stored_preparations.has(index):
			return index
	return -1

func _store_current_preparation() -> void:
	var slot := _free_storage_slot()
	if slot < 0:
		return

	_reset_bottle()
	var stored := StoredPreparation.new()
	stored.pint = pint
	stored.bottle = bottle
	stored.has_pint = pint.visible and not pint_on_counter
	stored.has_bottle = bottle.visible
	stored.pint_on_counter = pint_on_counter
	stored.pint_origin = pint_origin
	stored.bottle_origin = bottle_origin
	stored.counter_pint_position = counter_pint_position
	stored.remaining = beer_remaining
	stored.fill = pint_fill
	stored.foam = foam_beer
	stored.rest = foam_rest
	stored.fill_nodes = [beer_body, beer_surface, foam_body, foam_surface]
	_build_storage_preview(stored)
	stored_preparations[slot] = stored
	current_is_stored = true
	if stored.has_pint:
		pint.hide()
	bottle.hide()
	zone.hide()
	pint_zone.hide()
	beer_stream.emitting = false
	overflow_time = 0.0
	overflow.emitting = false
	_layout_storage_previews()
	_update_trigger()

func _build_storage_preview(stored: StoredPreparation) -> void:
	stored.preview = Node2D.new()
	world_layer.add_child(stored.preview)
	if stored.has_bottle:
		stored.preview_bottle = stored.bottle.duplicate() as Sprite2D
		stored.preview_bottle.z_index = DrawOrder.STORAGE_BACK
		stored.preview.add_child(stored.preview_bottle)
	if stored.has_pint:
		stored.preview_pint = stored.pint.duplicate() as Sprite2D
		stored.preview_pint.z_index = DrawOrder.STORAGE_FRONT
		stored.preview.add_child(stored.preview_pint)

func _layout_storage_previews() -> void:
	for slot in stored_preparations:
		var stored := stored_preparations[slot]
		if stored.has_bottle:
			_position_storage_prop(stored.preview_bottle, bottle_fields[2].value, counter_zone.storage_subslot_anchor(slot, false))
		if stored.has_pint:
			_position_storage_prop(stored.preview_pint, pint_fields[2].value, counter_zone.storage_subslot_anchor(slot, true))
	if stored_tray != null:
		_layout_counter_tray(stored_tray, stored_tray_fields[0].value, counter_zone.storage_subslot_anchor(stored_tray_slot, true))

func _stored_tray_contains(point: Vector2) -> bool:
	for child in stored_tray.get_children():
		var sprite := child as Sprite2D
		var bounds := sprite.get_global_transform_with_canvas() * sprite.get_rect()
		if bounds.grow(6.0).has_point(point):
			return true
	return false

func _position_storage_prop(prop: Sprite2D, dedicated_scale: float, anchor: Vector2) -> void:
	prop.scale = Vector2.ONE * dedicated_scale / 100.0 * placement_scale_fields[0].value / 100.0
	var bounds := prop.get_rect()
	var bottom_center := Vector2(bounds.get_center().x, bounds.end.y)
	prop.position = _world_point(anchor) - bottom_center * prop.scale

func _update_stored_foam(delta: float) -> void:
	var settle_rate := (PINT_CAPACITY / FOAM_EXPANSION) / (foam_fields[1].value / 1000.0)
	for stored in stored_preparations.values():
		if not stored.has_pint:
			continue
		stored.rest = maxf(0.0, stored.rest - delta)
		var settled := minf(maxf(0.0, stored.foam - RESTING_FOAM_BEER), settle_rate * delta)
		if stored.rest > 0.0 or settled <= 0.0:
			continue
		stored.foam -= settled
		stored.fill += settled
		var nodes: Array[Polygon2D] = stored.fill_nodes
		_render_fill(stored.fill, stored.foam, stored.pint.get_rect(), nodes[0], nodes[1], nodes[2], nodes[3])
		for index in nodes.size():
			var miniature_polygon := stored.preview_pint.get_child(index) as Polygon2D
			miniature_polygon.polygon = nodes[index].polygon
			miniature_polygon.visible = nodes[index].visible

func _resume_preparation(slot: int) -> void:
	var stored := stored_preparations[slot]
	_release_current_references()
	stored_preparations.erase(slot)
	stored.preview.queue_free()
	current_is_stored = false
	pint = stored.pint
	bottle = stored.bottle
	pint_on_counter = stored.pint_on_counter
	pint_origin = stored.pint_origin
	bottle_origin = stored.bottle_origin
	counter_pint_position = stored.counter_pint_position
	beer_remaining = stored.remaining
	pint_fill = stored.fill
	foam_beer = stored.foam
	foam_rest = stored.rest
	beer_body = stored.fill_nodes[0]
	beer_surface = stored.fill_nodes[1]
	foam_body = stored.fill_nodes[2]
	foam_surface = stored.fill_nodes[3]
	if stored.has_pint:
		pint.scale = Vector2.ONE * pint_fields[2].value / 100.0
		pint.show()
		pint.z_index = DrawOrder.SERVICE_PROPS
	bottle.scale = Vector2.ONE * bottle_fields[2].value / 100.0
	bottle.visible = stored.has_bottle
	zone.visible = debug_enabled and bottle.visible
	_update_zone()
	_update_pint_zone()
	_update_trigger()

func _release_current_references() -> void:
	if current_is_stored:
		return
	if not pint.visible or not pint_on_counter:
		pint.queue_free()
	bottle.queue_free()

func _is_stored_pint(glass: Sprite2D) -> bool:
	for stored in stored_preparations.values():
		if stored.pint == glass:
			return true
	return false

func _counter_scale() -> float:
	return placement_scale_fields[1].value / 100.0

func _layout_counter_pints() -> void:
	for served in served_pints:
		var glass := served.sprite
		glass.scale = Vector2.ONE * pint_fields[2].value / 100.0 * _counter_scale()
		var bounds := glass.get_rect()
		var anchor := _world_point(counter_zone.slot_anchor(served.slot))
		served.origin = anchor - Vector2(0.0, bounds.end.y * glass.scale.y)
		if served_grab != served:
			glass.position = served.origin
		if glass == pint:
			counter_pint_position = served.origin

func _setup_grill_props(debug_options: VBoxContainer) -> void:
	var layout := {
		"Sel": {"label": "Sel", "initial": [132, 1080, 29]},
		"Plateau": {"label": "Plateau", "initial": [355, 1090, 36]},
		"Bol": {"label": "Pot", "initial": [575, 1080, 31]},
	}
	for capture_name in layout:
		var item: Dictionary = layout[capture_name]
		grill_prop_fields[capture_name] = _add_fields(debug_options, item.label, ["X", "Y", "Échelle %"], item.initial, [-4096, -4096, 1])

	brush_fields = _add_fields(debug_options, "Pinceau dans le bol", ["X dans le bol", "Y dans le bol", "Échelle %"], [19, -36, 24], [-4096, -4096, 1])
	skewer_fields = _add_fields(debug_options, "Brochettes du plateau", ["Échelle %"], [17], [1])
	for index in skewers.size():
		var offset_x := -89 + index * 54
		skewer_positions.append(_add_fields(debug_options, "Brochette " + str(index + 1), ["X sur le plateau", "Y sur le plateau"], [offset_x, 0], [-4096, -4096]))

	grill_skewer_fields = _add_fields(debug_options, "Brochettes sur le grill", ["Échelle %"], [30], [1])
	for index in skewers.size():
		var offset_x := -108 + index * 72
		grill_skewer_positions.append(_add_fields(debug_options, "Slot grill " + str(index + 1), ["X sur le grill", "Y sur le grill"], [offset_x, 0], [-4096, -4096]))

	tray_counter_fields = _add_fields(debug_options, "Plateau servi", ["Scale comptoir %"], [28], [1])
	stored_tray_fields = _add_fields(debug_options, "Plateau en attente", ["Échelle plan de travail %"], [28], [1])
	cooking_fields = _add_fields(debug_options, "Cuisson", ["Transition cru-cuit (s)", "Pause avant fumée (s)"], [4, 4], [0, 0])
	for field in cooking_fields:
		field.step = 0.1
		field.max_value = 120
	var smoke_texture := ApplianceSteam.make_steam_texture()

	var art := ArtImport.load_art("res://Source/Yakitori/Grill_Elements_authored.png")
	if art.has("error"):
		push_warning(art.error)
		return
	for capture in art.metadata.get("captures", []):
		var capture_name: String = capture.name
		var skewer_index := -1
		var is_grill_skewer := capture_name.begins_with("Brochette_Grille_Crue_")
		var is_cooked_skewer := capture_name.begins_with("Brochette_Grille_Cuite_")
		if is_grill_skewer or is_cooked_skewer or capture_name.begins_with("Brochette_Plateau_Crue_"):
			skewer_index = capture_name.get_slice("_", 3).to_int() - 1
		var is_brush := capture_name == "Pinceau" or capture_name == "Pinceau_Static"
		if not is_brush and not layout.has(capture_name) and (skewer_index < 0 or skewer_index >= skewers.size()):
			continue
		var bounds: Dictionary = capture.bbox
		var region := AtlasTexture.new()
		region.atlas = art.texture
		region.region = Rect2(bounds.x, bounds.y, bounds.width, bounds.height)
		region.filter_clip = true
		if is_cooked_skewer:
			cooked_skewer_textures[skewer_index] = region
			continue
		if is_grill_skewer:
			grill_skewer_textures[skewer_index] = region
			continue
		var prop := Sprite2D.new()
		prop.name = capture_name if is_brush or skewer_index >= 0 else layout[capture_name].label
		prop.texture = region
		prop.centered = false
		prop.offset = -Vector2(capture.pivot.x, capture.pivot.y)
		prop.z_index = DrawOrder.SERVICE_PROPS
		grill_view.add_child(prop)
		if is_brush:
			prop.z_index += 1
			if capture_name == "Pinceau_Static":
				brush_static = prop
			else:
				brush_mobile = prop
				brush_mobile.rotation_degrees = -45.0
				brush_mobile.z_index = DrawOrder.SERVICE_PARTICLES
				brush_mobile.hide()
		elif skewer_index >= 0:
			prop.z_index += 1
			skewers[skewer_index] = prop
			tray_skewer_textures[skewer_index] = region
			var cooked := Sprite2D.new()
			cooked.hide()
			prop.add_child(cooked)
			cooked_skewer_sprites[skewer_index] = cooked
			var smoke := ApplianceSteam.make_steam_emitter(smoke_texture)
			smoke.modulate.a = 0.7
			smoke.amount = 12
			smoke.local_coords = false
			smoke.emission_rect_extents = Vector2(8, 3)
			smoke.z_index = DrawOrder.SERVICE_PARTICLES
			grill_view.add_child(smoke)
			skewer_smoke[skewer_index] = smoke
		else:
			grill_props[capture_name] = prop
	if grill_props.has("Sel"):
		_build_salt_particles()

func _layout_skewers() -> void:
	if not grill_props.has("Plateau"):
		return
	for index in skewers.size():
		var skewer := skewers[index]
		if skewer == null or index == held_skewer:
			continue
		var grill_slot := grill_skewer_slots.find(index)
		var on_grill := grill_slot >= 0
		var slot := grill_slot if on_grill else tray_skewer_slots.find(index)
		skewer.texture = grill_skewer_textures[slot] if on_grill else tray_skewer_textures[slot]
		skewer.offset = -skewer.texture.get_size() / 2.0
		skewer.scale = Vector2.ONE * (grill_skewer_fields[0].value if on_grill else skewer_fields[0].value) / 100.0
		skewer.position = _skewer_slot_position(slot, on_grill)
		var cooked := cooked_skewer_sprites[index]
		cooked.texture = cooked_skewer_textures[slot] if on_grill else null
	_update_skewer_cooking(0.0)

func _skewer_slot_position(slot: int, on_grill: bool) -> Vector2:
	var fields: Array = grill_skewer_positions[slot] if on_grill else skewer_positions[slot]
	var anchor: Vector2
	if on_grill:
		var worktop: Sprite2D = grill_view.worktop
		var rect := worktop.get_rect()
		anchor = worktop.position + (rect.position + rect.size * Vector2(0.5, 0.25)) * worktop.scale
	else:
		anchor = grill_props["Plateau"].position
	return anchor + Vector2(fields[0].value, fields[1].value)

func _skewer_drop_bounds(on_grill: bool) -> Rect2:
	if not on_grill:
		var tray: Sprite2D = grill_props["Plateau"]
		var rect := tray.get_rect()
		return Rect2(tray.position + rect.position * tray.scale, rect.size * tray.scale).grow(12.0)

	var bounds := Rect2(_skewer_slot_position(0, true), Vector2.ZERO)
	for slot in grill_skewer_slots.size():
		var center := _skewer_slot_position(slot, true)
		var texture := grill_skewer_textures[slot]
		var size := texture.get_size() * grill_skewer_fields[0].value / 100.0 if texture != null else Vector2.ZERO
		bounds = bounds.merge(Rect2(center - size / 2.0, size))
	return bounds.grow(24.0)

func _drop_skewer(viewport_point: Vector2) -> void:
	var point := grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point
	var center := point + skewer_grab_offset
	var from_grill := grill_skewer_slots.has(held_skewer)
	var tray_bounds := _skewer_drop_bounds(false)
	var to_grill := not from_grill or not (tray_bounds.has_point(center) or tray_bounds.has_point(point))
	var drop_bounds := _skewer_drop_bounds(to_grill)
	if drop_bounds.has_point(center) or drop_bounds.has_point(point):
		var drop_point := center if drop_bounds.has_point(center) else point
		var slots := grill_skewer_slots if to_grill else tray_skewer_slots
		var textures := grill_skewer_textures if to_grill else tray_skewer_textures
		var closest_slot := -1
		var closest_distance := INF
		for slot in slots.size():
			if textures[slot] == null or (slots[slot] >= 0 and slots[slot] != held_skewer):
				continue
			var distance := drop_point.distance_squared_to(_skewer_slot_position(slot, to_grill))
			if distance < closest_distance:
				closest_slot = slot
				closest_distance = distance
		if closest_slot >= 0:
			var source_slots := grill_skewer_slots if from_grill else tray_skewer_slots
			source_slots[source_slots.find(held_skewer)] = -1
			slots[closest_slot] = held_skewer
	_release_skewer()

func _handle_grill_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		_handle_grill_press(event.position, event.index)
	elif event is InputEventScreenDrag:
		_try_grab_grill_prop(event.position, event.index)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_handle_grill_press(event.position, -1)
		elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_try_grab_grill_prop(event.position, -1)

func _try_grab_skewer(viewport_point: Vector2, touch_index: int) -> void:
	if held_skewer >= 0 or _tray_ready():
		return
	var point := grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point
	var closest := -1
	var closest_distance := INF
	var margin := 18.0 if touch_index >= 0 else 6.0
	for index in range(skewers.size() - 1, -1, -1):
		var skewer := skewers[index]
		if skewer == null:
			continue
		var bounds := (skewer.transform * skewer.get_rect()).grow(margin)
		var distance := point.distance_squared_to(skewer.position)
		if bounds.has_point(point) and distance < closest_distance:
			closest = index
			closest_distance = distance
	if closest < 0:
		return
	held_skewer = closest
	skewer_touch = touch_index
	skewer_grab_offset = skewers[closest].position - point
	skewers[closest].z_index = DrawOrder.SERVICE_PROPS + 2
	get_viewport().set_input_as_handled()

func _handle_skewer_drag(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.index == skewer_touch and (not event.pressed or event.canceled):
		if event.canceled:
			_release_skewer()
		else:
			_drop_skewer(event.position)
	elif event is InputEventScreenDrag and event.index == skewer_touch:
		_move_skewer(event.position)
	elif skewer_touch == -1 and event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_drop_skewer(event.position)
	elif skewer_touch == -1 and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_move_skewer(event.position)
		else:
			_release_skewer()
	else:
		return false
	return true

func _move_skewer(viewport_point: Vector2) -> void:
	skewers[held_skewer].position = grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point + skewer_grab_offset

func _release_skewer() -> void:
	if held_skewer < 0:
		return
	skewers[held_skewer].z_index = DrawOrder.SERVICE_PROPS + 1
	held_skewer = -1
	_layout_skewers()

func _handle_grill_press(viewport_point: Vector2, touch_index: int) -> void:
	if held_skewer >= 0 or salt_held or brush_held or tray_held:
		return
	var point := grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point
	if point.distance_squared_to(grill_knob_preview.position) <= pow(_grill_knob_radius(), 2):
		if grill_off_texture != null and grill_on_texture != null:
			grill_is_on = not grill_is_on
			grill_view.worktop.texture = grill_on_texture if grill_is_on else grill_off_texture
			_layout_grill_knob()
			_update_skewer_cooking(0.0)
		get_viewport().set_input_as_handled()
	elif _is_focus_exit(viewport_point):
		_close_grill_from_press(viewport_point)
	else:
		_try_grab_grill_prop(viewport_point, touch_index)

func _layout_grill_knob() -> void:
	if grill_knob_fields.size() != 3:
		return
	var worktop: Sprite2D = grill_view.worktop
	var image_point := Vector2(grill_knob_fields[0].value, grill_knob_fields[1].value)
	grill_knob_preview.position = worktop.position + (worktop.get_rect().position + image_point) * worktop.scale
	grill_knob_preview.queue_redraw()

func _grill_knob_radius() -> float:
	return grill_knob_fields[2].value * grill_view.worktop.scale.x

func _draw_grill_knob() -> void:
	if grill_knob_fields.size() != 3:
		return
	var radius := _grill_knob_radius()
	var color := Color(0.35, 1.0, 0.6) if grill_is_on else Color(0.35, 0.75, 1.0)
	grill_knob_preview.draw_circle(Vector2.ZERO, radius, Color(color, 0.28), true, -1.0, true)
	grill_knob_preview.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, color, 2.0, true)

func _update_skewer_cooking(delta: float) -> void:
	if cooking_fields.size() != 2:
		return
	var blend_duration := cooking_fields[0].value
	var smoke_start := blend_duration + cooking_fields[1].value
	for index in skewers.size():
		var skewer := skewers[index]
		if skewer == null:
			continue
		var on_grill := grill_skewer_slots.has(index)
		var heating := grill_view.visible and grill_is_on and on_grill and held_skewer != index
		if heating:
			skewer_heat_seconds[index] += delta
		var heat: float = skewer_heat_seconds[index]
		var progress := 0.0
		if on_grill and heat > 0.0:
			progress = 1.0 if blend_duration == 0.0 else clampf(heat / blend_duration, 0.0, 1.0)
		var cooked := cooked_skewer_sprites[index]
		if cooked.texture == null:
			progress = 0.0
		skewer.self_modulate.a = 1.0 - progress
		cooked.visible = progress > 0.0
		cooked.self_modulate.a = progress
		var smoke := skewer_smoke[index]
		smoke.position = skewer.position + Vector2(0, skewer.get_rect().position.y * skewer.scale.y * 0.55)
		var should_smoke := grill_view.visible and (heating or (not on_grill and held_skewer != index)) and heat > 0.0 and heat >= smoke_start
		if smoke.emitting != should_smoke:
			smoke.emitting = should_smoke

func _try_grab_grill_prop(viewport_point: Vector2, touch_index: int) -> void:
	if salt_held or held_skewer >= 0 or brush_held or tray_held:
		return
	if _tray_ready():
		var tray: Sprite2D = grill_props["Plateau"]
		var point := grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point
		if _tray_grab_bounds().has_point(point):
			tray_held = true
			tray_touch = touch_index
			tray_grab_offset = tray.position - point
			get_viewport().set_input_as_handled()
			return
	if _try_grab_brush(viewport_point, touch_index):
		get_viewport().set_input_as_handled()
		return
	var shaker := grill_props.get("Sel") as Sprite2D
	if shaker != null:
		var local_point := shaker.get_global_transform_with_canvas().affine_inverse() * viewport_point
		if shaker.get_rect().grow(10.0 / shaker.scale.x).has_point(local_point):
			var point := grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point
			if salt_return != null:
				salt_return.kill()
				salt_return = null
			salt_held = true
			salt_touch = touch_index
			salt_offset = shaker.position - point
			salt_target_position = shaker.position
			salt_target_angle = shaker.rotation_degrees
			salt_last_y = point.y
			salt_shake_direction = 0
			salt_shake_travel = 0.0
			shaker.z_index = DrawOrder.SERVICE_PARTICLES
			get_viewport().set_input_as_handled()
			return
	if not _tray_ready():
		_try_grab_skewer(viewport_point, touch_index)

func _handle_salt_drag(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.index == salt_touch and (not event.pressed or event.canceled):
		_release_salt()
	elif event is InputEventScreenDrag and event.index == salt_touch:
		_move_salt(event.position)
	elif salt_touch == -1 and event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_release_salt()
	elif salt_touch == -1 and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_move_salt(event.position)
		# A missing motion mask alone does not end a grab.
	else:
		return false
	return true

func _on_web_salt_touch_end(args: Array) -> void:
	if not salt_held or salt_touch < 0:
		return
	# Capture the browser event even if the canvas does not receive the release.
	var event: Variant = args[0]
	if int(event.touches.length) == 0:
		_release_salt()
		return
	var changed: Variant = event.changedTouches
	for index in int(changed.length):
		if int(changed[index].identifier) == salt_touch:
			_release_salt()
			return

func _salt_origin() -> Vector2:
	var fields := grill_prop_fields["Sel"]
	return Vector2(fields[0].value, fields[1].value)

func _move_salt(viewport_point: Vector2) -> void:
	var point := grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point
	salt_target_position = point + salt_offset
	var lift := _salt_origin().y - salt_target_position.y
	var tilt := clampf(lift / SALT_FULL_LIFT, 0.0, 1.0)
	salt_target_angle = SALT_TILT * tilt

	var dy := point.y - salt_last_y
	salt_last_y = point.y
	if absf(dy) < 0.75:
		return
	var direction := 1 if dy > 0 else -1
	if direction != salt_shake_direction:
		if salt_shake_travel >= SALT_SHAKE_DISTANCE and tilt >= 0.75:
			salt_burst_remaining = 0.14
		salt_shake_direction = direction
		salt_shake_travel = 0.0
	salt_shake_travel += absf(dy)

func _smooth_salt_motion(delta: float) -> void:
	if not salt_held:
		return
	var shaker: Sprite2D = grill_props["Sel"]
	var weight := 1.0 - exp(-SALT_FOLLOW_RATE * delta)
	shaker.position = shaker.position.lerp(salt_target_position, weight)
	shaker.rotation_degrees = lerpf(shaker.rotation_degrees, salt_target_angle, weight)

func _release_salt() -> void:
	if not salt_held:
		return
	salt_held = false
	salt_touch = -1
	salt_burst_remaining = 0.0
	salt_particles.emitting = false
	var shaker: Sprite2D = grill_props["Sel"]
	salt_return = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	salt_return.tween_property(shaker, "position", _salt_origin(), 0.28)
	salt_return.tween_property(shaker, "rotation", 0.0, 0.28)
	salt_return.finished.connect(func() -> void: shaker.z_index = DrawOrder.SERVICE_PROPS)

func _build_salt_particles() -> void:
	salt_particles = CPUParticles2D.new()
	salt_particles.name = "SaltGrains"
	salt_particles.emitting = false
	salt_particles.amount = 24
	salt_particles.fixed_fps = 30
	salt_particles.lifetime = 0.48
	salt_particles.local_coords = false
	salt_particles.z_index = DrawOrder.SERVICE_PARTICLES + 1
	salt_particles.direction = Vector2(-0.25, 1.0).normalized()
	salt_particles.spread = 25.0
	salt_particles.gravity = Vector2(0, 680)
	salt_particles.initial_velocity_min = 22.0
	salt_particles.initial_velocity_max = 65.0
	salt_particles.scale_amount_min = 1.0
	salt_particles.scale_amount_max = 2.4
	salt_particles.color = Color(1.0, 0.96, 0.85)
	var opacity := Gradient.new()
	opacity.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	opacity.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	salt_particles.color_ramp = opacity
	grill_view.add_child(salt_particles)

func _update_salt_particles(delta: float) -> void:
	if salt_particles == null:
		return
	salt_burst_remaining = maxf(0.0, salt_burst_remaining - delta)
	var emitting := salt_held and salt_burst_remaining > 0.0
	if salt_particles.emitting != emitting:
		salt_particles.emitting = emitting
	if emitting:
		var shaker: Sprite2D = grill_props["Sel"]
		var rect := shaker.get_rect()
		var lid := rect.position + rect.size * Vector2(0.5, 0.11)
		salt_particles.position = grill_view.to_local(shaker.to_global(lid))

func _layout_brush() -> void:
	var bowl := grill_props.get("Bol") as Sprite2D
	if brush_static == null or brush_mobile == null or bowl == null:
		return
	brush_static.position = bowl.position + Vector2(brush_fields[0].value, brush_fields[1].value)
	var factor := brush_fields[2].value / 100.0
	brush_static.scale = Vector2.ONE * factor
	brush_mobile.scale = Vector2.ONE * factor

func _try_grab_brush(viewport_point: Vector2, touch_index: int) -> bool:
	if brush_static == null or brush_mobile == null:
		return false
	var local_point := brush_static.get_global_transform_with_canvas().affine_inverse() * viewport_point
	if not brush_static.get_rect().grow(8.0 / brush_static.scale.x).has_point(local_point):
		return false
	brush_held = true
	brush_touch = touch_index
	brush_mobile.position = brush_static.position
	brush_grab_offset = brush_mobile.position - grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point
	brush_static.hide()
	brush_mobile.show()
	return true

func _handle_brush_drag(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.index == brush_touch and (not event.pressed or event.canceled):
		_release_brush()
	elif event is InputEventScreenDrag and event.index == brush_touch:
		_move_brush(event.position)
	elif brush_touch == -1 and event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_release_brush()
	elif brush_touch == -1 and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_move_brush(event.position)
	else:
		return false
	return true

func _move_brush(viewport_point: Vector2) -> void:
	brush_mobile.position = grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point + brush_grab_offset

func _release_brush() -> void:
	if not brush_held:
		return
	brush_held = false
	brush_mobile.hide()
	brush_static.show()

func _tray_ready() -> bool:
	if not grill_props.has("Plateau"):
		return false
	var smoke_start := cooking_fields[0].value + cooking_fields[1].value
	for index in tray_skewer_slots:
		if index < 0 or skewers[index] == null or skewer_heat_seconds[index] <= 0.0 or skewer_heat_seconds[index] < smoke_start:
			return false
	return true

func _tray_grab_bounds() -> Rect2:
	var tray: Sprite2D = grill_props["Plateau"]
	var rect := tray.get_rect()
	var bounds := Rect2(tray.position + rect.position * tray.scale, rect.size * tray.scale)
	for skewer in skewers:
		var skewer_rect := skewer.get_rect()
		bounds = bounds.merge(Rect2(skewer.position + skewer_rect.position * skewer.scale, skewer_rect.size * skewer.scale))
	return bounds.grow(8.0)

func _handle_tray_drag(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.index == tray_touch and (not event.pressed or event.canceled):
		if event.canceled:
			_return_tray()
		else:
			_drop_tray(event.position)
	elif event is InputEventScreenDrag and event.index == tray_touch:
		_move_tray(event.position)
	elif tray_touch == -1 and event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_drop_tray(event.position)
	elif tray_touch == -1 and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_move_tray(event.position)
	else:
		return false
	return true

func _move_tray(viewport_point: Vector2) -> void:
	var point := grill_view.get_global_transform_with_canvas().affine_inverse() * viewport_point
	grill_props["Plateau"].position = point + tray_grab_offset
	_layout_skewers()

func _return_tray() -> void:
	if not tray_held:
		return
	tray_held = false
	var fields := grill_prop_fields["Plateau"]
	grill_props["Plateau"].position = Vector2(fields[0].value, fields[1].value)
	_layout_skewers()

func _drop_tray(viewport_point: Vector2) -> void:
	_move_tray(viewport_point)
	var grab_bounds := grill_view.get_global_transform_with_canvas() * _tray_grab_bounds()
	var served := ServedTray.new()
	served.platter = _copy_counter_tray(true)
	served.slot = counter_zone.claim_slot(served.platter, grab_bounds)
	if served.slot < 0:
		served.platter.free()
		_return_tray()
		return

	tray_held = false
	served.platter.name = "ServedYakitoriTray"
	served.remaining = served.platter.get_children().slice(1)
	served.next_bite_in = _random_bite_delay()
	served_trays.append(served)
	grill_view.hide()
	_reset_yakitori_session()
	trigger.visible = not editing_decor

func _copy_counter_tray(serving: bool) -> Node2D:
	var platter := Node2D.new()
	platter.z_index = DrawOrder.COUNTER_ITEMS if serving else DrawOrder.STORAGE_FRONT
	world_layer.add_child(platter)
	var tray: Sprite2D = grill_props["Plateau"]
	var plate := tray.duplicate() as Sprite2D
	plate.position = Vector2.ZERO
	plate.z_index = 0
	platter.add_child(plate)
	for index in tray_skewer_slots:
		if index < 0 or skewers[index] == null:
			continue
		var skewer := skewers[index].duplicate() as Sprite2D
		skewer.position -= tray.position
		skewer.z_index = 1
		platter.add_child(skewer)
		if serving and skewer_smoke[index].emitting:
			var smoke := skewer_smoke[index].duplicate() as CPUParticles2D
			smoke.transform = skewers[index].transform.affine_inverse() * skewer_smoke[index].transform
			smoke.z_index = 1
			skewer.add_child(smoke)
	return platter

func _reset_yakitori_session() -> void:
	grill_is_on = false
	grill_view.worktop.texture = grill_off_texture
	grill_skewer_slots.fill(-1)
	skewer_heat_seconds.fill(0.0)
	for index in tray_skewer_slots.size():
		tray_skewer_slots[index] = index
		if skewer_smoke[index] != null:
			skewer_smoke[index].restart()
	_update_service_view()

func _layout_counter_tray(platter: Node2D, scale_percent: float, anchor: Vector2) -> void:
	var plate := platter.get_child(0) as Sprite2D
	var rect := plate.get_rect()
	var bottom := plate.transform * Vector2(rect.get_center().x, rect.end.y)
	platter.scale = Vector2.ONE * scale_percent / 100.0
	platter.position = _world_point(anchor) - bottom * platter.scale

func _layout_served_trays() -> void:
	for served in served_trays:
		if served == empty_tray_grab:
			served.platter.scale = Vector2.ONE * tray_counter_fields[0].value / 100.0
		else:
			_layout_counter_tray(served.platter, tray_counter_fields[0].value, counter_zone.slot_anchor(served.slot))

func _random_bite_delay() -> float:
	var a := bite_delay_fields[0].value
	var b := bite_delay_fields[1].value
	return randf_range(minf(a, b), maxf(a, b))

func _update_served_trays(delta: float) -> void:
	for served in served_trays:
		if served.remaining.is_empty() or not counter_zone.is_left_slot(served.slot):
			continue
		served.next_bite_in -= delta
		if served.next_bite_in <= 0.0:
			var eaten := served.remaining.pop_front() as Sprite2D
			eaten.hide()
			eaten.queue_free()
			served.next_bite_in = _random_bite_delay()

func _try_grab_empty_tray(point: Vector2, touch_index: int) -> bool:
	if service_view.visible or grill_view.visible or empty_tray_grab != null:
		return false
	if (dragging and grab_touch == touch_index) or (pint_dragging and pint_touch == touch_index) or (served_grab != null and served_touch == touch_index):
		return false
	for index in range(served_trays.size() - 1, -1, -1):
		var served := served_trays[index]
		var plate := served.platter.get_child(0) as Sprite2D
		var bounds := served.platter.transform * (plate.transform * plate.get_rect())
		if served.remaining.is_empty() and bounds.grow(10.0).has_point(point):
			empty_tray_grab = served
			empty_tray_touch = touch_index
			empty_tray_offset = served.platter.position - point
			served.platter.z_index = DrawOrder.SERVICE_PROPS
			return true
	return false

func _handle_empty_tray_drag(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.index == empty_tray_touch and (not event.pressed or event.canceled):
		if event.canceled:
			_return_empty_tray()
		else:
			_drop_empty_tray(event.position)
	elif event is InputEventScreenDrag and event.index == empty_tray_touch:
		empty_tray_grab.platter.position = _world_point(event.position) + empty_tray_offset
	elif empty_tray_touch == -1 and event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_drop_empty_tray(event.position)
	elif empty_tray_touch == -1 and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			empty_tray_grab.platter.position = _world_point(event.position) + empty_tray_offset
	else:
		return false
	return true

func _return_empty_tray() -> void:
	if empty_tray_grab == null:
		return
	empty_tray_grab.platter.z_index = DrawOrder.COUNTER_ITEMS
	empty_tray_grab = null
	_layout_served_trays()

func _drop_empty_tray(viewport_point: Vector2) -> void:
	var platter := empty_tray_grab.platter
	platter.position = _world_point(viewport_point) + empty_tray_offset
	var plate := platter.get_child(0) as Sprite2D
	var center := plate.get_global_transform_with_canvas() * plate.get_rect().get_center()
	if not counter_zone.discard_zone.get_global_rect().has_point(center):
		_return_empty_tray()
		return

	counter_zone.release_slot(platter)
	served_trays.erase(empty_tray_grab)
	empty_tray_grab = null
	platter.queue_free()
