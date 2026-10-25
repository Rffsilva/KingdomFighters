shader_type canvas_item;
// Recolors a Skill glyph (greys, art/icons/skills/) with a damage type's
// colors: the darkest grey becomes `dark`, the mid greys `glow`, white `core`.
uniform vec4 dark : source_color = vec4(0.1, 0.08, 0.1, 1.0);
uniform vec4 glow : source_color = vec4(0.9, 0.5, 0.2, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.95, 0.8, 1.0);

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float l = clamp(dot(t.rgb, vec3(0.299, 0.587, 0.114)) / 0.7, 0.0, 1.0);
	vec3 c = l < 0.5 ? mix(dark.rgb, glow.rgb, l / 0.5) : mix(glow.rgb, core.rgb, (l - 0.5) / 0.5);
	// COLOR holds the node's modulate (a locked Skill is dimmed with it).
	COLOR = vec4(c, t.a) * COLOR;
}
