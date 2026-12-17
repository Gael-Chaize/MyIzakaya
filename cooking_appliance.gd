extends Node2D

signal grill_pressed

const ATLAS_PATH := "res://Source/Sprites/Ustensiles/Appareils.png"
const SETTINGS_PATH := "user://cooking_appliance.cfg"
const DrawOrder := preload("res://world_draw_order.gd")
const DEVICE_NAMES := ["Grill", "Po\u00eale", "Nouilles", "Marmite"]

var strips: Array[Sprite2D] = []
var buttons: Array[Button] = []
var previews: Array[ColorRect] = []
var labels: Array[Label] = []
var steam_emitters: Array[CPUParticles2D] = []
var steam_ramps: Array[Tween] = []
var boundaries: Array[SpinBox] = []
var button_height: SpinBox
var on_region: Rect2
var off_region: Rect2
var pivot: Vector2
var service_view: Node2D
var grill_view: Node2D
var debug_enabled := false
var editing := false

func setup(world: Node2D, debug_content: VBoxContainer, default_position: Vector2, dedicated_view: Node2D, yakitori_view: Node2D) -> void:
	name = "CookingAppliance"
	z_index = DrawOrder.COOKING_APPLIANCES
	world.add_child(self)
	service_view = dedicated_view
	grill_view = yakitori_view
	grill_view.visibility_changed.connect(_refresh_controls)
	service_view.visibility_changed.connect(_refresh_controls)

	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	position = config.get_value("appliance", "position", default_position)
	var scale_percent := clampf(config.get_value("appliance", "scale_percent", 100.0), 1.0, 1000.0)
	scale = Vector2.ONE * scale_percent / 100.0
	_build_debug(debug_content, config, scale_percent)
	_build_strips()
	_update_layout()
	_refresh_controls()

func _build_strips() -> void:
	var art := ArtImport.load_art(ATLAS_PATH)
	if art.has("error"):
		push_warning(art.error)
		return
	var captures: Array = art.metadata.get("captures", [])
	if captures.size() < 2:
		push_warning("Deux sprites sont requis dans Appareils.json.")
		return
	on_region = _capture_rect(captures[0])
	off_region = _capture_rect(captures[1])
	pivot = Vector2(captures[1].pivot.x, captures[1].pivot.y)

	var steam_texture := make_steam_texture()
	# The final strip preserves any part of the OFF sprite beyond the last trigger.
	for index in DEVICE_NAMES.size() + 1:
		var strip := Sprite2D.new()
		strip.centered = false
		var crop := AtlasTexture.new()
		crop.atlas = art.texture
		crop.filter_clip = true
		strip.texture = crop
		add_child(strip)
		strips.append(strip)
		if index == DEVICE_NAMES.size():
			break
		var steam := make_steam_emitter(steam_texture)
		add_child(steam)
		steam_emitters.append(steam)
		steam_ramps.append(null)
		var button := Button.new()
		button.name = "Trigger" + str(index + 1)
		button.self_modulate.a = 0.0
		button.flat = true
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		add_child(button)
		buttons.append(button)

		var preview := ColorRect.new()
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(preview)
		preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		previews.append(preview)
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		labels.append(label)
		button.toggled.connect(_on_device_toggled.bind(index))
		if index == 0:
			button.pressed.connect(func() -> void: grill_pressed.emit())

func _build_debug(content: VBoxContainer, config: ConfigFile, scale_percent: float) -> void:
	var heading := Button.new()
	heading.text = "\u25b8 Appareils cuisson"
	heading.toggle_mode = true
	content.add_child(heading)
	var options := VBoxContainer.new()
	content.add_child(options)
	options.hide()
	heading.toggled.connect(func(open: bool) -> void:
		options.visible = open
		heading.text = ("\u25be" if open else "\u25b8") + " Appareils cuisson"
	)
	var placement := HBoxContainer.new()
	options.add_child(placement)
	_field(placement, "X", position.x, -4096, 4096).value_changed.connect(_change_position.bind(0))
	_field(placement, "Y", position.y, -4096, 4096).value_changed.connect(_change_position.bind(1))
	_field(placement, "\u00c9chelle %", scale_percent, 1, 1000).value_changed.connect(_change_scale)
	button_height = _field(placement, "Hauteur boutons px", config.get_value("appliance", "button_height", 120), 1, 1280)
	button_height.value_changed.connect(_change_height)

	var cuts := HBoxContainer.new()
	options.add_child(cuts)
	var saved: Array = config.get_value("appliance", "boundaries", [])
	var previous := 0.0
	for index in DEVICE_NAMES.size():
		var endpoint: float = saved[index] if index < saved.size() else (index + 1) * 25.0
		endpoint = clampf(endpoint, previous + 1.0, 100.0 - (DEVICE_NAMES.size() - index - 1))
		var field := _field(cuts, DEVICE_NAMES[index] + " fin %", endpoint, 1, 100)
		boundaries.append(field)
		previous = endpoint
		field.value_changed.connect(_change_boundary.bind(index))

func _field(row: HBoxContainer, caption: String, value: float, minimum: float, maximum: float) -> SpinBox:
	var column := VBoxContainer.new()
	row.add_child(column)
	var label := Label.new()
	label.text = caption
	column.add_child(label)
	var field := SpinBox.new()
	field.min_value = minimum
	field.max_value = maximum
	field.value = value
	column.add_child(field)
	return field

func _capture_rect(capture: Dictionary) -> Rect2:
	var bbox: Dictionary = capture.bbox
	return Rect2(bbox.x, bbox.y, bbox.width, bbox.height)

func _update_layout() -> void:
	for index in strips.size():
		_update_strip(index)

func _update_strip(index: int) -> void:
	var has_trigger := index < buttons.size()
	var start := 0.0 if index == 0 else boundaries[index - 1].value / 100.0
	var end := boundaries[index].value / 100.0 if has_trigger else 1.0
	var enabled := has_trigger and buttons[index].button_pressed
	var source := on_region if enabled else off_region

	var source_start := roundf(source.size.x * start)
	var source_end := roundf(source.size.x * end)
	var left := roundf(off_region.size.x * start)
	var right := roundf(off_region.size.x * end)
	var strip := strips[index]
	strip.visible = right > left and source_end > source_start
	if not strip.visible:
		return
	var crop := strip.texture as AtlasTexture
	crop.region = Rect2(source.position + Vector2(source_start, 0), Vector2(source_end - source_start, source.size.y))
	strip.position = Vector2(left, 0) - pivot
	strip.scale = Vector2((right - left) / crop.region.size.x, off_region.size.y / source.size.y)
	if has_trigger:
		var steam := steam_emitters[index]
		steam.position = Vector2((left + right) / 2.0, off_region.size.y * 0.30) - pivot
		steam.emission_rect_extents = Vector2((right - left) * 0.20, 2.0)
		var height := button_height.value / scale.y
		var button := buttons[index]
		button.position = Vector2(left - pivot.x, (off_region.size.y - height) / 2.0 - pivot.y)
		button.size = Vector2(right - left, height)
		previews[index].color = Color(0.25, 0.85, 0.42, 0.40) if enabled else Color(0.3, 0.65, 1.0, 0.32 if index % 2 == 0 else 0.48)
		labels[index].text = DEVICE_NAMES[index] + ("\nON" if enabled else "\nOFF")

func set_context(show_debug: bool, is_editing: bool) -> void:
	debug_enabled = show_debug
	editing = is_editing
	_refresh_controls()

func _refresh_controls() -> void:
	for index in buttons.size():
		buttons[index].visible = not editing and not service_view.visible and not grill_view.visible
		previews[index].visible = debug_enabled

func _on_device_toggled(enabled: bool, index: int) -> void:
	_update_strip(index)
	var steam := steam_emitters[index]
	if steam_ramps[index] != null:
		steam_ramps[index].kill()
		steam_ramps[index] = null
	steam.emitting = enabled
	if enabled:
		steam_ramps[index] = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		steam_ramps[index].tween_property(steam, "modulate:a", 0.75, 2.0)
	else:
		# Let the existing particles fade along their lifetime curve.
		var fade := create_tween()
		fade.tween_property(steam, "modulate:a", 0.0, steam.lifetime)
		steam_ramps[index] = fade

static func make_steam_texture() -> GradientTexture2D:
	var falloff := Gradient.new()
	falloff.set_color(0, Color.WHITE)
	falloff.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var mist := GradientTexture2D.new()
	mist.gradient = falloff
	mist.width = 64
	mist.height = 64
	mist.fill = GradientTexture2D.FILL_RADIAL
	mist.fill_from = Vector2(0.5, 0.5)
	mist.fill_to = Vector2(1.0, 0.5)
	return mist

static func make_steam_emitter(steam_texture: Texture2D) -> CPUParticles2D:
	var steam := CPUParticles2D.new()
	steam.texture = steam_texture
	steam.z_index = 1
	steam.emitting = false
	steam.amount = 18
	steam.lifetime = 2.5
	steam.local_coords = true
	steam.direction = Vector2.UP
	steam.spread = 20.0
	steam.initial_velocity_min = 20.0
	steam.initial_velocity_max = 38.0
	steam.gravity = Vector2(7.0, -6.0)
	steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	steam.scale_amount_min = 0.35
	steam.scale_amount_max = 0.7
	var growth := Curve.new()
	growth.add_point(Vector2(0, 0.5))
	growth.add_point(Vector2(1, 1.35))
	steam.scale_amount_curve = growth
	var opacity := Gradient.new()
	opacity.offsets = PackedFloat32Array([0.0, 0.24, 1.0])
	opacity.colors = PackedColorArray([Color(0.9, 0.94, 1.0, 0.0), Color(0.9, 0.94, 1.0, 0.34), Color(0.9, 0.94, 1.0, 0.0)])
	steam.color_ramp = opacity
	steam.modulate.a = 0.0
	return steam

func _change_position(value: float, axis: int) -> void:
	position[axis] = value
	_save_settings()

func _change_scale(value: float) -> void:
	scale = Vector2.ONE * value / 100.0
	_update_layout()
	_save_settings()

func _change_height(_value: float) -> void:
	_update_layout()
	_save_settings()

func _change_boundary(value: float, index: int) -> void:
	var lower := 1.0 if index == 0 else boundaries[index - 1].value + 1.0
	var upper := 100.0 if index == boundaries.size() - 1 else boundaries[index + 1].value - 1.0
	boundaries[index].set_value_no_signal(clampf(value, lower, upper))
	_update_layout()
	_save_settings()

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("appliance", "position", position)
	config.set_value("appliance", "scale_percent", scale.x * 100.0)
	config.set_value("appliance", "button_height", button_height.value)
	var cuts: Array[float] = []
	for field in boundaries:
		cuts.append(field.value)
	config.set_value("appliance", "boundaries", cuts)
	var temporary_path := SETTINGS_PATH + ".tmp"
	var error := config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, SETTINGS_PATH)
	if error != OK:
		push_warning("Impossible d\u2019enregistrer les appareils : %s" % error_string(error))
