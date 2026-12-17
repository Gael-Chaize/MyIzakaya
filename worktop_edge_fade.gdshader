shader_type canvas_item;

uniform float edge_fade_ratio = 0.0;

void fragment() {
	if (edge_fade_ratio > 0.0) {
		float distance_from_edge = min(SCREEN_UV.x, 1.0 - SCREEN_UV.x);
		COLOR.a *= smoothstep(0.0, edge_fade_ratio, distance_from_edge);
	}
}
