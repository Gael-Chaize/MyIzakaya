shader_type canvas_item;
render_mode unshaded;

uniform sampler2D background : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 blur_zone = vec4(0.0, 0.235, 1.0, 0.765);
uniform float gradient_ratio = 0.6;
uniform float darkest_multiplier = 0.57;
uniform float min_blur_px = 0.0;
uniform float max_blur_px = 8.0;

void fragment() {
	vec2 zone_uv = (UV - blur_zone.xy) / max(blur_zone.zw, vec2(0.0001));
	float fade = 0.0;
	if (zone_uv.x >= 0.0 && zone_uv.x <= 1.0 && zone_uv.y >= 0.0 && zone_uv.y <= 1.0) {
		fade = gradient_ratio > 0.0 ? smoothstep(0.0, gradient_ratio, zone_uv.y) : 1.0;
		if (blur_zone.z < 1.0 && gradient_ratio > 0.0) {
			fade *= smoothstep(0.0, gradient_ratio * 0.5, min(zone_uv.x, 1.0 - zone_uv.x));
		}
	}
	float radius = mix(min_blur_px, max(min_blur_px, max_blur_px), fade);
	vec3 blurred = textureLod(background, SCREEN_UV, log2(1.0 + radius)).rgb;
	float brightness = mix(1.0, darkest_multiplier, fade);
	COLOR = vec4(blurred * brightness, 1.0);
}
