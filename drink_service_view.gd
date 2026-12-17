extends Node2D

const DrawOrder := preload("res://world_draw_order.gd")

const WORKTOP := "res://Source/Backgrounds/PlanDeTravail_Defaut.png"
const EDGE_FADE_SHADER := preload("res://worktop_edge_fade.gdshader")
const BLUR_SHADER := preload("res://service_backdrop.gdshader")

var blur: ColorRect
var worktop: Sprite2D
var screen: Control

func setup(ui: Control, background_path: String = WORKTOP, view_name: String = "DrinkServiceView", use_metadata: bool = true) -> void:
	screen = ui
	name = view_name
	screen.add_child(self)
	hide()

	blur = ColorRect.new()
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blur.z_index = DrawOrder.SERVICE_BLUR
	var material := ShaderMaterial.new()
	material.shader = BLUR_SHADER
	blur.material = material
	add_child(blur)

	worktop = Sprite2D.new()
	worktop.z_index = DrawOrder.SERVICE_WORKTOP
	var worktop_material := ShaderMaterial.new()
	worktop_material.shader = EDGE_FADE_SHADER
	worktop.material = worktop_material
	add_child(worktop)
	if not use_metadata:
		worktop.texture = ResourceLoader.load(background_path, "Texture2D") as Texture2D
		return

	var art := ArtImport.load_art(background_path)
	if art.has("error"):
		push_warning(art.error)
		return
	worktop.texture = art.texture
	var captures: Array = art.metadata.get("captures", [])
	if not captures.is_empty():
		var bounds: Dictionary = captures[0].bbox
		var crop := AtlasTexture.new()
		crop.atlas = worktop.texture
		crop.region = Rect2(bounds.x, bounds.y, bounds.width, bounds.height)
		worktop.texture = crop

func layout_view(lift: float, scale_percent: float, blur_width: float, blur_height: float, gradient_percent: float, darkest_multiplier: float, min_blur: float, max_blur: float, edge_fade: float) -> void:
	var worktop_material := worktop.material as ShaderMaterial
	worktop_material.set_shader_parameter("edge_fade_ratio", clampf(edge_fade / maxf(screen.size.x, 1.0), 0.0, 0.5))
	worktop.scale = Vector2.ONE * scale_percent / 100.0
	var worktop_height := worktop.get_rect().size.y * worktop.scale.y
	worktop.position = Vector2(screen.size.x / 2.0, screen.size.y - lift - worktop_height / 2.0)
	blur.size = screen.size
	var safe_size := screen.size.max(Vector2.ONE)
	var zone_size := Vector2(minf(blur_width, screen.size.x), minf(blur_height, screen.size.y)) / safe_size
	var zone_position := Vector2((1.0 - zone_size.x) / 2.0, 1.0 - zone_size.y)
	var material := blur.material as ShaderMaterial
	material.set_shader_parameter("gradient_ratio", gradient_percent / 100.0)
	material.set_shader_parameter("darkest_multiplier", darkest_multiplier)
	material.set_shader_parameter("blur_zone", Vector4(zone_position.x, zone_position.y, zone_size.x, zone_size.y))
	material.set_shader_parameter("min_blur_px", min_blur)
	material.set_shader_parameter("max_blur_px", max_blur)
