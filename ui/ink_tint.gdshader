// Recolours single-colour ink art (e.g. the hand-drawn digits) to `tint`, keeping its shape (alpha),
// with an optional outline around it so it reads on light and dark backgrounds alike.
shader_type canvas_item;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// In texture pixels (the digits are 320 px, so ~14 shows as ~3 px at HUD size). 0 = no outline.
uniform float outline_width = 0.0;

void fragment() {
	float ink = texture(TEXTURE, UV).a;
	float around = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 offset = vec2(cos(float(i) * TAU / 8.0), sin(float(i) * TAU / 8.0)) * outline_width * TEXTURE_PIXEL_SIZE;
		around = max(around, texture(TEXTURE, UV + offset).a);
	}
	// Faint pixels inside the hand-drawn stroke count as ink, or they'd speckle with outline colour.
	COLOR = vec4(mix(outline_color.rgb, tint.rgb, smoothstep(0.0, 0.4, ink)), max(ink, around * outline_color.a));
}
