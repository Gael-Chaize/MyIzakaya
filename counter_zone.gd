extends ColorRect

const DrawOrder := preload("res://world_draw_order.gd")

const SLOTS_PER_SIDE := 4
const SLOT_COUNT := SLOTS_PER_SIDE * 2
const STORAGE_SLOT_COUNT := 6

const SETTINGS_PATH := "user://counter_zone.cfg"

var occupants: Dictionary[int, Node2D] = {}
var fields: Array[SpinBox] = []
var game_view: Control
var debug_enabled := false
var display_toggles: Dictionary[String, CheckBox] = {}
var discard_zone: ColorRect
var discard_fields: Array[SpinBox] = []
var storage_zone: ColorRect
var storage_fields: Array[SpinBox] = []
const FIELD_LABELS := ["Y", "Largeur px", "Hauteur px"]

func setup(view: Control, debug_content: VBoxContainer) -> void:
	game_view = view
	name = "CounterZone"
	color = Color(0.35, 0.85, 0.52, 0.28)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = DrawOrder.DEBUG_ZONES
	hide()
	game_view.add_child(self)
	discard_zone = ColorRect.new()
	discard_zone.name = "DiscardZone"
	discard_zone.color = Color(1.0, 0.35, 0.27, 0.30)
	discard_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	discard_zone.z_index = z_index
	game_view.add_child(discard_zone)
	discard_zone.hide()
	storage_zone = ColorRect.new()
	storage_zone.name = "StorageZone"
	storage_zone.color = Color(0.35, 0.55, 1.0, 0.28)
	storage_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	storage_zone.z_index = z_index
	game_view.add_child(storage_zone)
	storage_zone.hide()
	storage_zone.draw.connect(_draw_storage_slots)
	game_view.resized.connect(_update_zone)

	var heading := Button.new()
	heading.text = "▸ Comptoir"
	heading.toggle_mode = true
	debug_content.add_child(heading)

	var options := VBoxContainer.new()
	debug_content.add_child(options)
	options.hide()
	heading.toggled.connect(func(open: bool) -> void:
		options.visible = open
		heading.text = ("▾" if open else "▸") + " Comptoir"
	)

	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	_add_fields(options, fields, config, "counter", [680, 620, 54])
	var discard_label := Label.new()
	discard_label.text = "Discard zone"
	options.add_child(discard_label)
	_add_fields(options, discard_fields, config, "discard", [1200, 720, 80])
	var storage_label := Label.new()
	storage_label.text = "Zone de Stockage"
	options.add_child(storage_label)
	_add_fields(options, storage_fields, config, "storage", [1050, 500, 70])
	_update_zone()
	set_debug_visible(false)

func _add_fields(parent: VBoxContainer, group: Array[SpinBox], config: ConfigFile, section: String, defaults: Array) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	for index in FIELD_LABELS.size():
		var column := VBoxContainer.new()
		row.add_child(column)
		var label := Label.new()
		label.text = FIELD_LABELS[index]
		column.add_child(label)
		var field := SpinBox.new()
		field.min_value = -4096 if index == 0 else 1
		field.max_value = 4096
		field.value = config.get_value(section, FIELD_LABELS[index], defaults[index])
		field.get_line_edit().custom_minimum_size.x = 82
		column.add_child(field)
		group.append(field)
		field.value_changed.connect(_on_zone_size_changed)
	var display := CheckBox.new()
	display.text = "Display ingame"
	display.button_pressed = config.get_value(section, "display_ingame", false) == true
	parent.add_child(display)
	display_toggles[section] = display
	display.toggled.connect(_on_display_toggled)

func _update_zone() -> void:
	if fields.size() != 3:
		return
	size = Vector2(fields[1].value, fields[2].value)
	position = Vector2((game_view.size.x - size.x) / 2.0, fields[0].value)
	_layout_subzone(discard_zone, discard_fields)
	_layout_subzone(storage_zone, storage_fields)
	queue_redraw()

func _layout_subzone(zone: ColorRect, settings: Array[SpinBox]) -> void:
	zone.size = Vector2(settings[1].value, settings[2].value)
	var screen_position := Vector2((game_view.size.x - zone.size.x) / 2.0, settings[0].value)
	zone.position = screen_position

func set_debug_visible(enabled: bool) -> void:
	debug_enabled = enabled
	visible = enabled or display_toggles["counter"].button_pressed
	discard_zone.visible = enabled or display_toggles["discard"].button_pressed
	storage_zone.visible = enabled or display_toggles["storage"].button_pressed

func _on_zone_size_changed(_value: float) -> void:
	_update_zone()
	_save_settings()

func _on_display_toggled(_enabled: bool) -> void:
	set_debug_visible(debug_enabled)
	_save_settings()

func _save_settings() -> void:
	var config := ConfigFile.new()
	for index in FIELD_LABELS.size():
		config.set_value("counter", FIELD_LABELS[index], fields[index].value)
		config.set_value("discard", FIELD_LABELS[index], discard_fields[index].value)
		config.set_value("storage", FIELD_LABELS[index], storage_fields[index].value)
	for section in display_toggles:
		config.set_value(section, "display_ingame", display_toggles[section].button_pressed)
	var temporary_path := SETTINGS_PATH + ".tmp"
	var error := config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, SETTINGS_PATH)
	if error != OK:
		push_warning("Impossible d’enregistrer la zone du comptoir : %s" % error_string(error))

func claim_slot(item: Node2D, grab_bounds: Rect2) -> int:
	var bounds := get_global_rect()
	if not bounds.intersects(grab_bounds):
		return -1
	var drop_x := grab_bounds.get_center().x
	var first := 0 if drop_x < bounds.get_center().x else SLOTS_PER_SIDE
	var nearest := -1
	var nearest_distance := INF
	for slot in range(first, first + SLOTS_PER_SIDE):
		var occupant := occupants.get(slot) as Node2D
		if is_instance_valid(occupant) and occupant != item:
			continue
		var distance := absf(slot_anchor(slot).x - drop_x)
		if distance < nearest_distance:
			nearest = slot
			nearest_distance = distance
	if nearest >= 0:
		release_slot(item)
		occupants[nearest] = item
		queue_redraw()
	return nearest

func release_slot(item: Node2D) -> void:
	for slot in occupants.keys():
		if occupants[slot] == item:
			occupants.erase(slot)
			queue_redraw()
			return

func slot_anchor(slot: int) -> Vector2:
	var bounds := get_global_rect()
	return Vector2(bounds.position.x + bounds.size.x * (slot + 0.5) / SLOT_COUNT, bounds.end.y)

func _draw() -> void:
	var slot_width := size.x / SLOT_COUNT
	for slot in SLOT_COUNT:
		var tint := Color(0.25, 0.9, 0.85, 0.19) if slot < SLOTS_PER_SIDE else Color(0.9, 0.8, 0.25, 0.19)
		if is_instance_valid(occupants.get(slot)):
			tint.a = 0.45
		draw_rect(Rect2(slot * slot_width, 0.0, slot_width, size.y), tint)
		if slot > 0:
			var x := slot * slot_width
			draw_line(Vector2(x, 0.0), Vector2(x, size.y), Color(1, 1, 1, 0.65), 3.0 if slot == SLOTS_PER_SIDE else 1.0)

func is_left_slot(slot: int) -> bool:
	return slot >= 0 and slot < SLOTS_PER_SIDE

func storage_slot_rect(index: int) -> Rect2:
	var bounds := storage_zone.get_global_rect()
	var width := bounds.size.x / STORAGE_SLOT_COUNT
	return Rect2(bounds.position + Vector2(width * index, 0), Vector2(width, bounds.size.y))

func storage_subslot_anchor(index: int, front: bool) -> Vector2:
	var bounds := storage_slot_rect(index)
	return Vector2(bounds.get_center().x, bounds.end.y if front else bounds.get_center().y)

func _draw_storage_slots() -> void:
	var half_height := storage_zone.size.y * 0.5
	storage_zone.draw_line(Vector2(0, half_height), Vector2(storage_zone.size.x, half_height), Color(1, 1, 1, 0.65))
	var width := storage_zone.size.x / STORAGE_SLOT_COUNT
	for index in range(1, STORAGE_SLOT_COUNT):
		var x := width * index
		storage_zone.draw_line(Vector2(x, 0), Vector2(x, storage_zone.size.y), Color(1, 1, 1, 0.65))
