extends Label

const SETTINGS_PATH := "user://game_clock.cfg"
const START_MINUTES := 22 * 60
const MINUTES_PER_DAY := 24 * 60

var elapsed_minutes := 0.0
var seconds_per_minute := 5.0
var started_at_ms := 0

func setup(ui: Control, debug_content: VBoxContainer) -> void:
	name = "GameClock"
	position = Vector2(24, 40)
	size = Vector2(164, 64)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1

	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "monospace"])
	add_theme_font_override("font", font)
	add_theme_font_size_override("font_size", 39)
	add_theme_color_override("font_color", Color(1.0, 0.2, 0.18))
	var background := StyleBoxFlat.new()
	background.bg_color = Color.BLACK
	add_theme_stylebox_override("normal", background)
	ui.add_child(self)

	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		var stored: Variant = config.get_value("clock", "seconds_per_minute", seconds_per_minute)
		if (stored is float or stored is int) and is_finite(stored):
			seconds_per_minute = clampf(stored, 0.1, 3600.0)

	var heading := Button.new()
	heading.text = "▸ Horloge"
	heading.toggle_mode = true
	debug_content.add_child(heading)
	var row := HBoxContainer.new()
	debug_content.add_child(row)
	row.hide()
	heading.toggled.connect(func(open: bool) -> void:
		row.visible = open
		heading.text = ("▾" if open else "▸") + " Horloge"
	)
	var caption := Label.new()
	caption.text = "Une minute (jeu) ="
	row.add_child(caption)
	var speed := SpinBox.new()
	speed.min_value = 0.1
	speed.max_value = 3600.0
	speed.step = 0.1
	speed.suffix = "s"
	speed.value = seconds_per_minute
	row.add_child(speed)
	speed.value_changed.connect(_change_speed)

	started_at_ms = Time.get_ticks_msec()
	text = _clock_text(true)

func _process(delta: float) -> void:
	elapsed_minutes = fposmod(elapsed_minutes + delta / seconds_per_minute, MINUTES_PER_DAY)
	var show_colon := (Time.get_ticks_msec() - started_at_ms) % 2000 < 1000
	text = _clock_text(show_colon)

func _clock_text(show_colon: bool) -> String:
	var minutes := (START_MINUTES + floori(elapsed_minutes)) % MINUTES_PER_DAY
	@warning_ignore("integer_division")
	var hours := minutes / 60
	return "%02d%s%02d" % [hours, ":" if show_colon else " ", minutes % 60]

func _change_speed(value: float) -> void:
	seconds_per_minute = value
	var config := ConfigFile.new()
	config.set_value("clock", "seconds_per_minute", value)
	var temporary_path := SETTINGS_PATH + ".tmp"
	var error := config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, SETTINGS_PATH)
	if error != OK:
		push_warning("Impossible d’enregistrer la vitesse de l’horloge : %s" % error_string(error))
