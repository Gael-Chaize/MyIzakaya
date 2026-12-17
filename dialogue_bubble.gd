extends Control

const NPC_DIALOGUE_PATH := "res://Source/Dialogues/NPC_01.txt"
const LINE_DURATION := 5.0
const MIN_LINE_INTERVAL := 10.0
const MAX_LINE_INTERVAL := 30.0

const SETTINGS_PATH := "user://dialogue.cfg"
const DEFAULT_FONT_SIZE := 28
const DEFAULT_BACKGROUND := Color(1.0, 0.975, 0.92)
const PADDING := Vector2(18, 12)
const LINE_SPACING := 4

var body_style: StyleBoxFlat
var dialogue: Label
var test_text: TextEdit
var font_size_field: SpinBox
var background_field: ColorPickerButton
var fields: Array[SpinBox] = []
var random_lines: PackedStringArray
var random_message := ""
var last_line := -1
var next_line_in := 0.0
var remaining_visible := 0.0

func setup(hud: Control, debug_content: VBoxContainer) -> void:
	name = "DialogueBubble"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(self)

	body_style = StyleBoxFlat.new()
	body_style.bg_color = DEFAULT_BACKGROUND
	body_style.border_color = Color.BLACK
	body_style.set_border_width_all(3)
	body_style.set_corner_radius_all(14)

	dialogue = Label.new()
	dialogue.position = PADDING
	dialogue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue.language = "fr"
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dialogue.clip_text = true
	dialogue.add_theme_color_override("font_color", Color.BLACK)
	dialogue.add_theme_font_size_override("font_size", DEFAULT_FONT_SIZE)
	dialogue.add_theme_constant_override("line_spacing", LINE_SPACING)
	add_child(dialogue)

	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	var heading := Button.new()
	heading.text = "\u25b8 Dialogues"
	heading.toggle_mode = true
	debug_content.add_child(heading)

	var options := VBoxContainer.new()
	debug_content.add_child(options)
	options.hide()
	heading.toggled.connect(func(open: bool) -> void:
		options.visible = open
		heading.text = ("\u25be" if open else "\u25b8") + " Dialogues"
	)
	var row := HBoxContainer.new()
	options.add_child(row)
	var keys := ["x", "bottom_y", "max_width", "max_height"]
	var captions := ["X", "Y du bas", "Largeur max", "Hauteur max"]
	var defaults := [330, 360, 350, 160]
	var minimums := [-4096, -4096, 90, 60]
	var has_legacy_y := config.has_section_key("dialogue", "y") and not config.has_section_key("dialogue", "bottom_y")
	for index in keys.size():
		var column := VBoxContainer.new()
		row.add_child(column)
		var caption := Label.new()
		caption.text = captions[index]
		column.add_child(caption)
		var field := SpinBox.new()
		field.min_value = minimums[index]
		field.max_value = 4096
		field.value = config.get_value("dialogue", keys[index], defaults[index])
		column.add_child(field)
		fields.append(field)
		field.value_changed.connect(func(_value: float) -> void: _change_settings())

	var appearance := HBoxContainer.new()
	options.add_child(appearance)
	var font_caption := Label.new()
	font_caption.text = "Taille du texte"
	appearance.add_child(font_caption)
	font_size_field = SpinBox.new()
	font_size_field.min_value = 10
	font_size_field.max_value = 80
	font_size_field.value = config.get_value("dialogue", "font_size", DEFAULT_FONT_SIZE)
	appearance.add_child(font_size_field)
	font_size_field.value_changed.connect(func(_value: float) -> void: _change_settings())
	var background_caption := Label.new()
	background_caption.text = "Couleur de fond"
	appearance.add_child(background_caption)
	background_field = ColorPickerButton.new()
	background_field.custom_minimum_size = Vector2(70, 32)
	background_field.edit_alpha = false
	background_field.color = config.get_value("dialogue", "background", DEFAULT_BACKGROUND)
	appearance.add_child(background_field)
	background_field.color_changed.connect(func(_color: Color) -> void: _change_settings())

	var caption := Label.new()
	caption.text = "Texte de test"
	options.add_child(caption)
	test_text = TextEdit.new()
	test_text.custom_minimum_size.y = 90
	test_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	test_text.text = config.get_value("dialogue", "test_text", "Une bi\u00e8re, s\u2019il vous pla\u00eet !")
	options.add_child(test_text)
	test_text.text_changed.connect(_change_settings)
	test_text.visibility_changed.connect(_update_bubble)
	random_lines = _read_random_lines(NPC_DIALOGUE_PATH)
	next_line_in = randf_range(MIN_LINE_INTERVAL, MAX_LINE_INTERVAL)
	_update_bubble()
	if has_legacy_y:
		fields[1].set_value_no_signal(config.get_value("dialogue", "y") + size.y)
		_update_bubble()

func _update_bubble() -> void:
	var font_size := int(font_size_field.value)
	dialogue.add_theme_font_size_override("font_size", font_size)
	body_style.bg_color = background_field.color
	var message := test_text.text.strip_edges() if test_text.is_visible_in_tree() else random_message
	dialogue.text = message
	visible = not message.is_empty()
	if not visible:
		return

	var font := dialogue.get_theme_font("font")
	var text_width := 0.0
	for line in message.split("\n"):
		text_width = maxf(text_width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var inner_width := minf(ceilf(text_width) + 1.0, fields[2].value - PADDING.x * 2.0)
	var line_height := ceilf(font.get_height(font_size))
	var max_lines := maxi(1, floori((fields[3].value - PADDING.y * 2.0 + LINE_SPACING) / (line_height + LINE_SPACING)))
	var text_height := font.get_multiline_string_size(
		message, HORIZONTAL_ALIGNMENT_LEFT, inner_width, font_size, max_lines,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	).y
	# Measure wrapping at the assigned width, then size the label to the visible lines.
	dialogue.size.x = inner_width
	dialogue.max_lines_visible = max_lines
	var line_count := mini(dialogue.get_line_count(), max_lines)
	var inner_height := minf(fields[3].value - PADDING.y * 2.0,
		maxf(ceilf(text_height), line_count * line_height + maxi(0, line_count - 1) * LINE_SPACING))
	dialogue.size.y = inner_height
	size = Vector2(inner_width, inner_height) + PADDING * 2.0
	position = Vector2(fields[0].value, fields[1].value - size.y)
	queue_redraw()

func _draw() -> void:
	if body_style == null:
		return
	draw_style_box(body_style, Rect2(Vector2.ZERO, size))
	var joint_x := minf(47.0, size.x * 0.45)
	var left := Vector2(joint_x - 12.0, size.y - 3.0)
	var right := Vector2(joint_x + 12.0, size.y - 3.0)
	var tip := Vector2(joint_x + 34.0, size.y + 26.0)
	draw_colored_polygon(PackedVector2Array([left, tip, right]), body_style.bg_color)
	draw_polyline(PackedVector2Array([left, tip, right]), Color.BLACK, 3.0, true)

func _change_settings() -> void:
	_update_bubble()
	var config := ConfigFile.new()
	config.set_value("dialogue", "x", fields[0].value)
	config.set_value("dialogue", "bottom_y", fields[1].value)
	config.set_value("dialogue", "max_width", fields[2].value)
	config.set_value("dialogue", "max_height", fields[3].value)
	config.set_value("dialogue", "test_text", test_text.text)
	config.set_value("dialogue", "font_size", font_size_field.value)
	config.set_value("dialogue", "background", background_field.color)
	var temporary_path := SETTINGS_PATH + ".tmp"
	var error := config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, SETTINGS_PATH)
	if error != OK:
		push_warning("Impossible d\u2019enregistrer le dialogue : %s" % error_string(error))

func _read_random_lines(path: String) -> PackedStringArray:
	var file := FileAccess.open(path, FileAccess.READ)
	var lines := PackedStringArray()
	if file == null:
		push_warning("Impossible de lire les dialogues : %s" % path)
		return lines

	var in_random_section := false
	while not file.eof_reached():
		var line := file.get_line().strip_edges().trim_prefix("\ufeff")
		if line.begins_with("--") and line.ends_with("--"):
			if in_random_section:
				break
			in_random_section = line.substr(2, line.length() - 4).strip_edges().nocasecmp_to("Random") == 0
		elif in_random_section and line.length() >= 2 and line.begins_with("\"") and line.ends_with("\""):
			var phrase := line.substr(1, line.length() - 2)
			if not phrase.strip_edges().is_empty():
				lines.append(phrase)
	return lines

func _process(delta: float) -> void:
	if random_lines.is_empty():
		return
	if remaining_visible > 0.0:
		remaining_visible -= delta
		if remaining_visible <= 0.0:
			random_message = ""
			_update_bubble()
	next_line_in -= delta
	if next_line_in <= 0.0:
		var index := randi_range(0, random_lines.size() - 1)
		if random_lines.size() > 1 and index == last_line:
			index = (index + randi_range(1, random_lines.size() - 1)) % random_lines.size()
		last_line = index
		random_message = random_lines[index]
		remaining_visible = LINE_DURATION
		next_line_in = randf_range(MIN_LINE_INTERVAL, MAX_LINE_INTERVAL)
		_update_bubble()
