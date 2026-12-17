extends Control

const DrawOrder := preload("res://world_draw_order.gd")

const DialogueBubble := preload("res://dialogue_bubble.gd")
const CookingAppliance := preload("res://cooking_appliance.gd")
const GameClock := preload("res://game_clock.gd")
const CounterZone := preload("res://counter_zone.gd")
const ServeDrink := preload("res://serve_drink.gd")

const LAYOUT_PATH := "user://decor_layout.cfg"
const DEFAULT_LAYOUT_PATH := "res://default_decor_layout.cfg"
const MOBILE_DEBUG_IMPORT_PATH := "user://mobile_debug_import.cfg"
const DEBUG_SETTINGS_PATHS := [
	CookingAppliance.SETTINGS_PATH,
	CounterZone.SETTINGS_PATH,
	DialogueBubble.SETTINGS_PATH,
	GameClock.SETTINGS_PATH,
	ServeDrink.SETTINGS_PATH,
]

@onready var hud: Control = $HUD/Controls
@onready var debug_overlay: ColorRect = $HUD/Controls/DebugOverlay
@onready var debug_button: Button = $HUD/Controls/DebugButton
@onready var debug_content: VBoxContainer = $HUD/Controls/DebugOverlay/Panel/Scroll/Content

enum EditMode { NONE, DECOR, NPC }

var mode := EditMode.NONE
var dragging := false
var drag_offset := Vector2.ZERO
var decor: Node2D
var serve_drink: Node
var cooking_appliance: Node2D
var counter_zone: ColorRect
var selected: Sprite2D
var catalog: Array[Dictionary] = []
var placed: Array[Sprite2D] = []
var editor_button: Button
var npc_button: Button
var editor_panel: PanelContainer
var sprite_picker: OptionButton
var remove_button: Button
var scale_field: SpinBox
var selection_box: ReferenceRect

func _ready() -> void:
	if OS.has_feature("web_android"):
		_import_mobile_debug_settings()
	$Backdrop.z_index = DrawOrder.BACKDROP
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	decor = Node2D.new()
	decor.name = "Decor"
	decor.y_sort_enabled = true
	add_child(decor)
	move_child(decor, 1)
	debug_overlay.z_index = 7
	debug_button.z_index = 8
	selection_box = ReferenceRect.new()
	selection_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selection_box.border_color = Color(1.0, 0.75, 0.15)
	selection_box.border_width = 2.0
	selection_box.z_index = DrawOrder.DECOR_SELECTION
	selection_box.editor_only = false
	selection_box.visible = false
	decor.add_child(selection_box)
	serve_drink = ServeDrink.new()
	add_child(serve_drink)
	serve_drink.setup(decor, self, hud, debug_content)
	counter_zone = CounterZone.new()
	counter_zone.setup(self, debug_content)
	serve_drink.bind_counter(counter_zone)
	var game_clock := GameClock.new()
	game_clock.setup(hud, debug_content)
	cooking_appliance = CookingAppliance.new()
	cooking_appliance.setup(decor, debug_content, (size / 2.0).round(), serve_drink.service_view, serve_drink.grill_view)
	cooking_appliance.grill_pressed.connect(serve_drink.open_grill_view)
	var dialogue_bubble := DialogueBubble.new()
	dialogue_bubble.setup(hud, debug_content)
	_build_editor()
	_scan_sprites("res://Source/Sprites")
	_load_layout()
	_select(null)
	debug_button.pressed.connect(_toggle_debug)
	var animation_timer := Timer.new()
	add_child(animation_timer)
	animation_timer.timeout.connect(_animate_clients)
	animation_timer.start(1.0)

func _import_mobile_debug_settings() -> void:
	var progress := ConfigFile.new()
	progress.load(MOBILE_DEBUG_IMPORT_PATH)
	for path: String in DEBUG_SETTINGS_PATHS:
		var filename := path.get_file()
		if progress.get_value("imported", filename, false):
			continue
		var snapshot := ConfigFile.new()
		var error := snapshot.load("res://mobile_debug/" + filename)
		if error != OK:
			push_warning("Impossible de lire la copie des réglages %s : %s" % [filename, error_string(error)])
			continue
		var settings := ConfigFile.new()
		settings.load(path)
		for section in snapshot.get_sections():
			for key in snapshot.get_section_keys(section):
				settings.set_value(section, key, snapshot.get_value(section, key))
		error = _save_import_config(settings, path)
		if error == OK:
			progress.set_value("imported", filename, true)
			error = _save_import_config(progress, MOBILE_DEBUG_IMPORT_PATH)
		if error != OK:
			push_warning("Impossible de terminer l’import des réglages %s : %s" % [filename, error_string(error)])

func _save_import_config(config: ConfigFile, path: String) -> Error:
	var temporary_path := path + ".tmp"
	var error := config.save(temporary_path)
	return DirAccess.rename_absolute(temporary_path, path) if error == OK else error

func _build_editor() -> void:
	editor_button = Button.new()
	editor_button.text = "Éditer décor"
	editor_button.z_index = 1
	hud.add_child(editor_button)
	editor_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	editor_button.offset_left = -216
	editor_button.offset_right = -24
	editor_button.offset_top = 124
	editor_button.offset_bottom = 188
	editor_button.add_theme_font_size_override("font_size", 24)
	editor_button.pressed.connect(_toggle_editor.bind(EditMode.DECOR))
	npc_button = Button.new()
	npc_button.text = "Éditer NPC"
	npc_button.z_index = 1
	hud.add_child(npc_button)
	npc_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	npc_button.offset_left = -216
	npc_button.offset_right = -24
	npc_button.offset_top = 200
	npc_button.offset_bottom = 264
	npc_button.add_theme_font_size_override("font_size", 24)
	npc_button.pressed.connect(_toggle_editor.bind(EditMode.NPC))
	editor_panel = PanelContainer.new()
	editor_panel.z_index = 1
	hud.add_child(editor_panel)
	editor_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	editor_panel.offset_left = -304
	editor_panel.offset_right = -24
	editor_panel.offset_top = 276
	editor_panel.offset_bottom = 276
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	editor_panel.add_child(column)
	sprite_picker = OptionButton.new()
	sprite_picker.custom_minimum_size = Vector2(280, 52)
	sprite_picker.fit_to_longest_item = false
	column.add_child(sprite_picker)
	var add_button := Button.new()
	add_button.text = "Add"
	add_button.custom_minimum_size.y = 52
	column.add_child(add_button)
	add_button.pressed.connect(_add_sprite)
	remove_button = Button.new()
	remove_button.text = "Remove"
	remove_button.custom_minimum_size.y = 52
	column.add_child(remove_button)
	remove_button.pressed.connect(_remove_sprite)
	var label := Label.new()
	label.text = "Scale (%)"
	column.add_child(label)
	scale_field = SpinBox.new()
	scale_field.min_value = 1
	scale_field.max_value = 1000
	scale_field.step = 1
	scale_field.value = 100
	scale_field.suffix = "%"
	scale_field.custom_minimum_size.y = 52
	column.add_child(scale_field)
	scale_field.value_changed.connect(_change_scale)
	var hint := Label.new()
	hint.text = "Glisser : déplacer\nFlèches : 1 pixel"
	column.add_child(hint)
	editor_panel.hide()

func _scan_sprites(path: String) -> void:
	var entries := ResourceLoader.list_directory(path)
	entries.sort()
	for folder in entries:
		if folder.ends_with("/") and (path != "res://Source/Sprites" or folder != "GPO/"):
			_scan_sprites(path.path_join(folder.trim_suffix("/")))
	for file in entries:
		if file.get_extension().to_lower() != "png" or path.path_join(file) == CookingAppliance.ATLAS_PATH:
			continue
		var art := ArtImport.load_art(path.path_join(file))
		if art.has("error"):
			push_warning(art.error)
			continue
		var texture: Texture2D = art.texture
		var captures: Array = art.metadata.get("captures", [])
		if captures.is_empty():
			catalog.append({"id": path.path_join(file), "label": file.get_basename(), "texture": texture, "pivot": texture.get_size() / 2.0})
		var frames: Array[Dictionary] = []
		var is_client := path.begins_with("res://Source/Sprites/Clients")
		for capture in captures:
			var bbox: Dictionary = capture.bbox
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(bbox.x, bbox.y, bbox.width, bbox.height)
			var pivot: Dictionary = capture.get("pivot", {"x": bbox.width / 2.0, "y": bbox.height / 2.0})
			var frame := {"texture": atlas, "pivot": Vector2(pivot.x, pivot.y)}
			if is_client:
				frames.append(frame)
			else:
				frame.merge({"id": path.path_join(file) + "#" + str(capture.name), "label": capture.name})
				catalog.append(frame)
		if not frames.is_empty():
			var client := frames[0].duplicate()
			client.merge({"id": path.path_join(file), "label": file.get_basename(), "frames": frames})
			catalog.append(client)

func _toggle_debug() -> void:
	debug_overlay.visible = not debug_overlay.visible
	counter_zone.set_debug_visible(debug_overlay.visible)
	debug_button.text = "Fermer" if debug_overlay.visible else "Debug"
	dragging = false
	if debug_overlay.visible:
		_set_editor_mode(EditMode.NONE)
	editor_button.visible = not debug_overlay.visible
	npc_button.visible = not debug_overlay.visible
	serve_drink.set_context(debug_overlay.visible, mode != EditMode.NONE)
	cooking_appliance.set_context(debug_overlay.visible, mode != EditMode.NONE)

func _toggle_editor(requested: EditMode) -> void:
	_set_editor_mode(EditMode.NONE if mode == requested else requested)

func _set_editor_mode(next_mode: EditMode) -> void:
	_select(null)
	mode = next_mode
	serve_drink.set_context(debug_overlay.visible, mode != EditMode.NONE)
	cooking_appliance.set_context(debug_overlay.visible, mode != EditMode.NONE)
	editor_panel.visible = mode != EditMode.NONE
	editor_button.text = "Fin édition" if mode == EditMode.DECOR else "Éditer décor"
	npc_button.text = "Fin édition" if mode == EditMode.NPC else "Éditer NPC"
	sprite_picker.clear()
	for index in catalog.size():
		var entry := catalog[index]
		if entry.has("frames") == (mode == EditMode.NPC):
			sprite_picker.add_item(entry.label, index)
	if sprite_picker.item_count > 0:
		sprite_picker.select(0)
	sprite_picker.disabled = sprite_picker.item_count == 0

func _add_sprite() -> void:
	if sprite_picker.selected < 0:
		return
	var entry := catalog[sprite_picker.get_selected_id()]
	_select(_create_sprite(entry, (size / 2.0).round(), 1.0))
	_save_layout()

func _create_sprite(entry: Dictionary, position_in_decor: Vector2, sprite_scale: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = entry.texture
	sprite.centered = false
	sprite.offset = -entry.pivot
	sprite.position = position_in_decor
	sprite.scale = Vector2.ONE * sprite_scale
	sprite.set_meta("catalog_id", entry.id)
	if str(entry.id).begins_with("res://Source/Sprites/Chaises/"):
		sprite.z_index = DrawOrder.CHAIRS
	if entry.has("frames"):
		sprite.set_meta("frames", entry.frames)
	decor.add_child(sprite)
	placed.append(sprite)
	return sprite

func _remove_sprite() -> void:
	if selected == null:
		return
	var sprite := selected
	_select(null)
	placed.erase(sprite)
	sprite.queue_free()
	_save_layout()

func _select(sprite: Sprite2D) -> void:
	get_viewport().gui_release_focus()
	selected = sprite
	dragging = false
	remove_button.disabled = selected == null
	scale_field.editable = selected != null
	scale_field.set_value_no_signal(selected.scale.x * 100.0 if selected != null else 100.0)
	_update_selection()

func _change_scale(value: float) -> void:
	if selected != null:
		selected.scale = Vector2.ONE * value / 100.0
		_update_selection()
		_save_layout()

func _update_selection() -> void:
	selection_box.visible = mode != EditMode.NONE and selected != null
	if not selection_box.visible:
		return
	var rect := selected.get_rect()
	selection_box.position = selected.position + rect.position * selected.scale
	selection_box.size = rect.size * selected.scale
	selection_box.move_to_front()

func _unhandled_input(event: InputEvent) -> void:
	if mode == EditMode.NONE or debug_overlay.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var point := decor.get_local_mouse_position()
			var hit: Sprite2D = null
			for index in range(placed.size() - 1, -1, -1):
				var sprite := placed[index]
				if sprite.has_meta("frames") != (mode == EditMode.NPC):
					continue
				if hit != null and (sprite.z_index < hit.z_index or (sprite.z_index == hit.z_index and sprite.position.y <= hit.position.y)):
					continue
				if sprite.get_rect().has_point(sprite.to_local(decor.to_global(point))):
					hit = sprite
			_select(hit)
			if selected != null:
				drag_offset = selected.position - point
				dragging = true

func _input(event: InputEvent) -> void:
	if mode == EditMode.NONE or debug_overlay.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if dragging:
			_save_layout()
		dragging = false
	elif event is InputEventMouseMotion and dragging and selected != null:
		selected.position = (decor.get_local_mouse_position() + drag_offset).round()
		_update_selection()
	elif event is InputEventKey and event.pressed and selected != null:
		if scale_field.get_line_edit().has_focus() or sprite_picker.get_popup().visible:
			return
		var delta := Vector2.ZERO
		match event.keycode:
			KEY_LEFT: delta.x = -1
			KEY_RIGHT: delta.x = 1
			KEY_UP: delta.y = -1
			KEY_DOWN: delta.y = 1
		if delta != Vector2.ZERO:
			selected.position += delta
			_update_selection()
			_save_layout()
			get_viewport().set_input_as_handled()


func _save_layout() -> void:
	var objects: Array[Dictionary] = []
	for sprite in placed:
		objects.append({
			"id": sprite.get_meta("catalog_id"),
			"position": sprite.position,
			"scale": sprite.scale.x,
		})
	var config := ConfigFile.new()
	config.set_value("decor", "objects", objects)
	var temporary_path := LAYOUT_PATH + ".tmp"
	var error := config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, LAYOUT_PATH)
	if error != OK:
		push_warning("Impossible d’enregistrer le décor : %s" % error_string(error))

func _load_layout() -> void:
	var config := ConfigFile.new()
	var path := LAYOUT_PATH if FileAccess.file_exists(LAYOUT_PATH) else DEFAULT_LAYOUT_PATH
	var error := config.load(path)
	if error != OK:
		push_warning("Impossible de charger le décor : %s" % error_string(error))
		return
	var objects: Variant = config.get_value("decor", "objects", [])
	if not objects is Array:
		return
	var entries := {}
	for entry in catalog:
		entries[entry.id] = entry
	for object in objects:
		if not object is Dictionary:
			continue
		var id: Variant = object.get("id")
		var point: Variant = object.get("position")
		var factor: Variant = object.get("scale")
		if entries.has(id) and point is Vector2 and (factor is float or factor is int):
			_create_sprite(entries[id], point, clampf(factor, 0.01, 10.0))


func _animate_clients() -> void:
	for sprite in placed:
		if sprite.has_meta("frames"):
			var frames: Array = sprite.get_meta("frames")
			var frame: Dictionary = frames.pick_random()
			sprite.texture = frame.texture
			sprite.offset = -frame.pivot
	_update_selection()
