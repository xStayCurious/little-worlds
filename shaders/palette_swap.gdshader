shader_type canvas_item;
// Shared by every character part. The part's palette colour arrives through self_modulate (COLOR here).
// GREY texels are re-mapped onto a ramp around that colour: 0.5 = the colour, darker = shade, lighter = highlight,
// pure white stays white. COLOURED texels (cocoa outlines, shorts, shoes, mouth) pass through unchanged.
// One material for all parts keeps the batching decision down to the texture alone.

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float chroma = max(max(t.r, t.g), t.b) - min(min(t.r, t.g), t.b);
	// In this Godot version COLOR already arrives multiplied by the texture, so divide it back out to get
	// the self_modulate tint (the texel channels are >= 0.02 wherever it matters).
	vec3 base = clamp(COLOR.rgb / max(t.rgb, vec3(0.02)), 0.0, 1.0);
	vec3 shade = base * 0.7;
	vec3 light = mix(base, vec3(1.0), 0.42);
	float g = t.r;
	vec3 ramp = g < 0.5 ? mix(shade, base, g * 2.0) : mix(base, light, (g - 0.5) * 2.0);
	vec3 grey = g > 0.99 ? vec3(1.0) : ramp;
	COLOR = vec4(chroma > 0.06 ? t.rgb : grey, COLOR.a);  // COLOR.a already includes the texel alpha
}
